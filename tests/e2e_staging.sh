#!/usr/bin/env bash
# End-to-end check of the whole strategist flow against Pickle staging:
# install, new, test, register --tunnel, serve --tunnel, status, sandbox.
#
#   tests/e2e_staging.sh --email you@example.com [--invite CODE] [--installer PATH]
#
# It installs (or upgrades) the tools for real in your HOME, creates a throwaway
# project under a temp folder with a strategist named e2e-<random>, registers it
# on staging and leaves that registration there (Pickle expires an unapproved
# one after 7 days). It needs Claude Code and cloudflared on PATH, and stops at
# the first step that fails, saying which. Without --invite the registration
# waits for an operator, so the sandbox step is skipped.
set -euo pipefail

email="" invite="" installer=""
while (($#)); do
  case "$1" in
    --email) email="${2:?--email needs a value}"; shift 2 ;;
    --invite) invite="${2:?--invite needs a value}"; shift 2 ;;
    --installer) installer="${2:?--installer needs a path}"; shift 2 ;;
    -h|--help) sed -n '2,13p' "$0"; exit 0 ;;
    *) echo "unknown option: $1" >&2; exit 2 ;;
  esac
done
[[ -n "$email" ]] || { echo "usage: $0 --email you@example.com [--invite CODE]" >&2; exit 2; }

step=0
say() { step=$((step + 1)); printf '\n== %d. %s\n' "$step" "$*"; }
fail() { printf '\nFAILED at step %d: %s\n' "$step" "$*" >&2; exit 1; }
json() { python3 -c "import json,sys; d=json.load(sys.stdin); print($1)"; }

say "Prerequisites"
command -v claude >/dev/null || fail "Claude Code (claude) is not on PATH"
command -v cloudflared >/dev/null || fail "cloudflared is not on PATH (brew install cloudflared)"

say "Install the strategist tools for staging"
if [[ -n "$installer" ]]; then
  bash "$installer" --staging || fail "the installer failed"
else
  curl -fsSL https://raw.githubusercontent.com/PickleTech/pickle-strategist/main/install.sh \
    | bash -s -- --staging || fail "the installer failed"
fi
export PATH="$HOME/.local/bin:$PATH"
pickle-strategist --version
[[ "$(pickle-strategist environment)" == *staging* ]] || fail "the environment is not staging"

say "Create a project"
work="$(mktemp -d)"
name="e2e-$RANDOM$RANDOM"
cd "$work"
pickle-strategist new "$name" || fail "pickle-strategist new failed"
cd "$name"
echo "project: $work/$name"

say "Test the starter strategy"
uv run pickle-strategist test || fail "pickle-strategist test failed"
uv run pytest -q || fail "the project's own tests failed"

say "Register with a tunnel"
args=(register --tunnel --email "$email")
[[ -n "$invite" ]] && args+=(--invite "$invite")
pickle-strategist "${args[@]}" || fail "register failed (its message says why)"

say "Serve through the tunnel"
log="$work/serve.log"
uv run pickle-strategist serve --pickle-signature --tunnel >"$log" 2>&1 &
server=$!
trap 'kill "$server" 2>/dev/null || true' EXIT
sleep 15
kill -0 "$server" 2>/dev/null || { cat "$log"; fail "serve exited"; }
echo "serving (log: $log)"

say "Wait for Pickle's checks (every 5 minutes; up to 12)"
status=pending
for _ in $(seq 1 72); do
  answer="$(pickle-strategist status)" || fail "status failed"
  status="$(json "d['status']" <<<"$answer")"
  checked="$(json "d.get('checked_at') or ''" <<<"$answer")"
  if [[ "$status" != pending || -n "$checked" ]]; then break; fi
  sleep 10
done
echo "$answer"
[[ -n "$checked" || "$status" != pending ]] || fail "Pickle did not check the registration within 12 minutes"

if [[ "$status" == approved ]]; then
  say "Sandbox run"
  pickle-strategist sandbox || fail "the sandbox run failed"
  say "Deployments"
  pickle-strategist deployments || fail "deployments failed"
else
  say "Sandbox skipped: the registration is $status (approval needs an invite or an operator)"
fi

printf '\nPASSED: %s on staging (status %s). Project left in %s\n' "$name" "$status" "$work/$name"
