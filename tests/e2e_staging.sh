#!/usr/bin/env bash
# End-to-end check of the whole strategist flow against Pickle staging:
# install, new, test, register --tunnel, serve --tunnel, status, sandbox.
#
#   tests/e2e_staging.sh --email you@example.com [--invite CODE] [--installer PATH]
#                        [--cleanup --ssh TARGET]
#   tests/e2e_staging.sh --cleanup-only e2e-NNNN --ssh TARGET
#
# It installs (or upgrades) the tools for real in your HOME, creates a throwaway
# project under a temp folder with a strategist named e2e-<random> and registers
# it on staging. It needs Claude Code and cloudflared on PATH, and stops at the
# first step that fails, saying which. Without --invite the registration waits
# for an operator, so the sandbox step is skipped.
#
# --cleanup removes what the run made when it ends, passed or failed: the temp
# project, the strategist's key in ~/.config/pickle, and, over ssh to
# --ssh TARGET (an operator's root login on the staging server; or set
# PICKLE_STAGING_SSH), everything staging holds for the name (`pickle-admin
# strategist remove`: registration, strategist, deployments, tunnel, runs).
# Without it all of that stays (Pickle expires an unapproved registration after
# 7 days). --cleanup-only does the same for an earlier run's name, and nothing else.
set -euo pipefail

email="" invite="" installer="" cleanup="" cleanup_only=""
ssh_host="${PICKLE_STAGING_SSH:-}"
while (($#)); do
  case "$1" in
    --email) email="${2:?--email needs a value}"; shift 2 ;;
    --invite) invite="${2:?--invite needs a value}"; shift 2 ;;
    --installer) installer="${2:?--installer needs a path}"; shift 2 ;;
    --cleanup) cleanup=1; shift ;;
    --cleanup-only) cleanup_only="${2:?--cleanup-only needs a strategist name}"; shift 2 ;;
    --ssh) ssh_host="${2:?--ssh needs a host}"; shift 2 ;;
    -h|--help) sed -n '2,20p' "$0"; exit 0 ;;
    *) echo "unknown option: $1" >&2; exit 2 ;;
  esac
done

if [[ (-n "$cleanup" || -n "$cleanup_only") && -z "$ssh_host" ]]; then
  echo "--cleanup removes the strategist from staging over ssh: pass --ssh TARGET (or set PICKLE_STAGING_SSH)" >&2
  exit 2
fi

key_home="${PICKLE_STRATEGIST_HOME:-${XDG_CONFIG_HOME:-$HOME/.config}/pickle}"

# Remove what staging holds for a name, as an operator over ssh, and the local key.
remove_strategist() {
  local target="$1"
  [[ "$target" =~ ^e2e-[0-9]+$ ]] || { echo "not an e2e strategist name: $target" >&2; return 1; }
  rm -f "$key_home/$target.key"
  if [[ -z "$ssh_host" ]]; then
    echo "removed the key of $target; to remove it from staging, pass --ssh TARGET or ask an operator to run" >&2
    echo "  pickle-admin strategist remove --name $target --operator NAME" >&2
    return 1
  fi
  # shellcheck disable=SC2029 # the name is checked above and expands here on purpose
  if ssh -o BatchMode=yes "$ssh_host" "pickle-admin strategist remove --name $target --operator e2e-script"; then
    echo "removed $target from staging and its key from $key_home"
  else
    echo "could not remove $target from staging over ssh to $ssh_host; an operator can run" >&2
    echo "  pickle-admin strategist remove --name $target --operator NAME" >&2
    return 1
  fi
}

if [[ -n "$cleanup_only" ]]; then
  remove_strategist "$cleanup_only"
  exit
fi
[[ -n "$email" ]] || { echo "usage: $0 --email you@example.com [--invite CODE] [--cleanup]" >&2; exit 2; }

step=0
say() { step=$((step + 1)); printf '\n== %d. %s\n' "$step" "$*"; }
fail() { printf '\nFAILED at step %d: %s\n' "$step" "$*" >&2; exit 1; }
json() { python3 -c "import json,sys; d=json.load(sys.stdin); print($1)"; }

say "Prerequisites"
command -v claude >/dev/null || fail "Claude Code (claude) is not on PATH"
command -v cloudflared >/dev/null || fail "cloudflared is not on PATH (brew install cloudflared)"

say "Install the strategist tools for staging"
if [[ -n "$installer" ]]; then
  PICKLE_SKIP_PROJECT=1 bash "$installer" --staging || fail "the installer failed"
else
  curl -fsSL https://raw.githubusercontent.com/PickleTech/pickle-strategist/main/install.sh \
    | PICKLE_SKIP_PROJECT=1 bash -s -- --staging || fail "the installer failed"
fi
export PATH="$HOME/.local/bin:$PATH"
pickle --version
[[ "$(pickle environment)" == *staging* ]] || fail "the environment is not staging"

say "Create a project"
work="$(mktemp -d)"
name="e2e-$RANDOM$RANDOM"
server="" registered=""
finish() {
  local rc=$?
  if [[ -n "$server" ]]; then kill "$server" 2>/dev/null || true; fi
  if [[ -n "$cleanup" ]]; then
    printf '\n== Cleanup\n'
    cd /
    rm -rf "$work"
    if [[ -n "$registered" ]]; then
      remove_strategist "$name" || rc=1
    else
      rm -f "$key_home/$name.key"
      echo "removed the project and $name's key (it never registered)"
    fi
  fi
  exit "$rc"
}
trap finish EXIT
cd "$work"
pickle new "$name" --no-launch || fail "pickle new failed"
cd "$name"
echo "project: $work/$name"

say "Test the starter strategy"
pickle test || fail "pickle test failed"
uv run pytest -q || fail "the project's own tests failed"

say "Register with a tunnel"
args=(register --tunnel --email "$email")
[[ -n "$invite" ]] && args+=(--invite "$invite")
# Set before the attempt: a register that fails late may still have made the registration.
registered=1
pickle "${args[@]}" || fail "register failed (its message says why)"

say "Serve through the tunnel"
log="$work/serve.log"
pickle serve --pickle-signature --tunnel >"$log" 2>&1 &
server=$!
sleep 15
kill -0 "$server" 2>/dev/null || { cat "$log"; fail "serve exited"; }
echo "serving (log: $log)"

say "Wait for Pickle's checks (every 5 minutes; up to 12)"
status=pending
for _ in $(seq 1 72); do
  answer="$(pickle status --json)" || fail "status failed"
  status="$(json "d['status']" <<<"$answer")"
  checked="$(json "d.get('checked_at') or ''" <<<"$answer")"
  if [[ "$status" != pending || -n "$checked" ]]; then break; fi
  sleep 10
done
echo "$answer"
[[ -n "$checked" || "$status" != pending ]] || fail "Pickle did not check the registration within 12 minutes"

if [[ "$status" == approved ]]; then
  say "Sandbox run"
  pickle sandbox || fail "the sandbox run failed"
  say "Deployments"
  pickle deployments || fail "deployments failed"
else
  say "Sandbox skipped: the registration is $status (approval needs an invite or an operator)"
fi

if [[ -n "$cleanup" ]]; then
  printf '\nPASSED: %s on staging (status %s)\n' "$name" "$status"
else
  printf '\nPASSED: %s on staging (status %s). Project left in %s\n' "$name" "$status" "$work/$name"
  printf 'Remove it all later with: tests/e2e_staging.sh --cleanup-only %s --ssh TARGET\n' "$name"
fi
