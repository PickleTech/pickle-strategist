#!/usr/bin/env bash
# Install Pickle's strategist tools:
#
#   curl -fsSL https://pickle-tech.com/install.sh | bash -s -- --staging
#
# --staging or --prod is required: it chooses which Pickle the tools talk to
# (`pickle environment`). Production is not open yet. --invite CODE is the
# six-digit code an emailed invite's page puts in the command; the new project
# keeps it, so registering needs no code.
#
# 1. Installs uv (https://docs.astral.sh/uv/) if it is missing.
# 2. Installs the pickle command (PyPI: pickle-strategy-sdk) as a uv tool,
#    then checks for cloudflared and git, offers `brew install cloudflared` on
#    a Mac with Homebrew, and says how to install whatever is still missing.
# 3. In a terminal, asks for a strategist name and runs `pickle new` with it,
#    which makes the project in the current folder, with Pickle's Claude skill
#    inside it (and the invite code, with --invite). Enter skips it; without
#    a terminal (CI) it is skipped.
# 4. Then runs `pickle claude`, which asks where to open the project: the
#    Claude desktop app (macOS), `claude` in this terminal, or not now.
#
# It needs no Claude to run, and starts one only if you pick one.
#
# Running it again upgrades the pickle command. Run inside a project, it
# makes no new one: it ends with `pickle upgrade --project`, which brings
# that project's skill and SDK to the new command. Once installed,
# `pickle upgrade` in a project does both, with no installer. It never asks
# for a password and never writes outside your home directory and the
# project folder you name.
#
# Settings, for testing or pinning (all optional):
#   PICKLE_SDK_SPEC        what `uv tool install` installs (default: pickle-strategy-sdk)
#   PICKLE_SKIP_PROJECT=1  don't offer to create a project

# Everything is inside main, which runs only once the whole script has
# downloaded: a cut-off download cannot run half an installer.
main() {
  set -euo pipefail

  local sdk_spec="${PICKLE_SDK_SPEC:-pickle-strategy-sdk}"
  local environment=""
  INVITE_CODE=""

  while [ "$#" -gt 0 ]; do
    case "$1" in
      --staging) environment="staging" ;;
      --prod | --production) environment="prod" ;;
      --invite)
        [ "$#" -ge 2 ] || fail "--invite needs the code from your invite page"
        INVITE_CODE="$2"
        shift
        ;;
      -h | --help)
        usage
        return 0
        ;;
      *) fail "unknown option: $1
$(usage)" ;;
    esac
    shift
  done
  case "${INVITE_CODE}" in
    *[!A-Za-z0-9_-]*) fail "that invite code looks wrong; copy the command from your invite page again" ;;
  esac
  if [ -z "${environment}" ]; then
    fail "choose which Pickle to use: --staging or --prod.
$(usage)"
  fi
  if [ "${environment}" = "prod" ]; then
    fail "Pickle production is not open yet. Use --staging:

    curl -fsSL https://pickle-tech.com/install.sh | bash -s -- --staging"
  fi

  say "Installing Pickle's strategist tools for Pickle ${environment}."

  case "$(uname -s)" in
    Darwin | Linux) ;;
    *) fail "This installer supports macOS and Linux. On Windows, run it in WSL." ;;
  esac

  # 1. uv.
  if ! command -v uv >/dev/null 2>&1; then
    say "Installing uv..."
    need curl
    curl -LsSf https://astral.sh/uv/install.sh | sh
    export PATH="${HOME}/.local/bin:${HOME}/.cargo/bin:${PATH}"
    command -v uv >/dev/null 2>&1 || fail "uv was installed but is not on PATH; open a new terminal and run this again."
  fi
  say "Found uv: $(uv --version)"

  # 2. The pickle command. uv fetches a Python 3.13 if there is none.
  say "Installing the pickle command (${sdk_spec})..."
  uv tool install --upgrade --refresh-package pickle-strategy-sdk --python '>=3.13' "${sdk_spec}"
  local tool_bin
  tool_bin="$(uv tool dir --bin)"
  export PATH="${tool_bin}:${PATH}"
  command -v pickle >/dev/null 2>&1 || fail "pickle did not install into ${tool_bin}."
  uv tool update-shell >/dev/null 2>&1 || true
  pickle environment "${environment}"

  cat <<TEXT

Pickle's strategist tools are installed.

  $(pickle --version 2>/dev/null || true)

You work with Pickle through Claude Code: the Claude desktop app's Code tab
(https://claude.ai/download) or the claude command in a terminal
(https://code.claude.com/docs/en/setup).

The guide: https://github.com/PickleTech/pickle-strategist/blob/main/docs/get-started.md
TEXT
  check_tools
  case ":${PATH_BEFORE_INSTALL}:" in
    *":${tool_bin}:"*) ;;
    *) printf '\nOpen a new terminal (or add %s to your PATH) to use pickle.\n' "${tool_bin}" ;;
  esac

  # 3. A project. The script itself is piped into bash, so the questions read
  # the terminal directly; with none, as in CI, there is nothing to ask.
  if in_project; then
    upgrade_project
  elif [ "${PICKLE_SKIP_PROJECT:-0}" != "1" ] && { : </dev/tty; } 2>/dev/null; then
    offer_project
  else
    printf '\nStart a project with: pickle new my-firm%s\n' "${INVITE_CODE:+ --invite ${INVITE_CODE}}"
    printf '%s\n' "${UPGRADE_HINT}"
  fi
}

# Whether this folder, or one above it, is a Pickle project.
in_project() {
  local directory="${PWD}"
  while [ -n "${directory}" ] && [ "${directory}" != "/" ]; do
    [ -f "${directory}/pickle.toml" ] && return 0
    directory="$(dirname "${directory}")"
  done
  return 1
}

# The command is new now; bring this project's skill and SDK to it.
upgrade_project() {
  printf '\nThis folder is a Pickle project, so no new one is made. Upgrading it:\n\n'
  pickle upgrade --project </dev/null ||
    printf '\nThat did not finish. Once it is fixed, run: pickle upgrade\n'
}

# The other programs a project needs (pickle status checks the same ones).
check_tools() {
  if ! command -v cloudflared >/dev/null 2>&1; then
    if [ "$(uname -s)" = "Darwin" ] && command -v brew >/dev/null 2>&1 && { : </dev/tty; } 2>/dev/null; then
      local answer
      printf '\nYour server reaches Pickle through cloudflared, which is not installed.\n'
      printf 'Install it now with Homebrew (brew install cloudflared)? [Y/n] '
      IFS= read -r answer </dev/tty || answer="n"
      case "${answer}" in
        "" | [Yy]*) brew install cloudflared </dev/null || true ;;
      esac
    fi
  fi
  local -a missing=()
  command -v cloudflared >/dev/null 2>&1 ||
    missing+=("cloudflared, for the tunnel to your server: macOS: brew install cloudflared; Linux: https://pkg.cloudflare.com")
  command -v git >/dev/null 2>&1 ||
    missing+=("git, for your project's history: macOS: xcode-select --install; Linux: sudo apt install git")
  if [ "${#missing[@]}" -gt 0 ]; then
    printf '\nInstall these before you register with Pickle:\n'
    printf '  - %s\n' "${missing[@]}"
  fi
}

offer_project() {
  local name
  printf '\nStart a strategist project in %s?\n' "${PWD}"
  printf 'Your short lowercase strategist name (such as my-firm), or Enter to skip: '
  IFS= read -r name </dev/tty || name=""
  if [ -z "${name}" ]; then
    printf '\nSkipped. Later: pickle new my-firm%s\n' "${INVITE_CODE:+ --invite ${INVITE_CODE}}"
    printf '%s\n' "${UPGRADE_HINT}"
    return 0
  fi
  if ! pickle new "${name}" ${INVITE_CODE:+--invite "${INVITE_CODE}"} </dev/null; then
    printf '\nThat did not work; try again with: pickle new NAME\n'
    return 0
  fi
  printf '\n'
  (cd "${name}" && pickle claude </dev/null) ||
    printf '\nThat did not open; later: cd %s && pickle claude\n' "${name}"
}

say() { printf '==> %s\n' "$*"; }

usage() {
  cat <<'TEXT'
Usage: curl -fsSL https://pickle-tech.com/install.sh | bash -s -- --staging|--prod [--invite CODE]

  --staging      use Pickle staging (paper accounts; open now)
  --prod         use Pickle production (not open yet)
  --invite CODE  the code from your invite page, kept in the new project
TEXT
}

fail() {
  printf '\nError: %s\n' "$*" >&2
  exit 1
}

need() {
  command -v "$1" >/dev/null 2>&1 || fail "this installer needs \`$1\`."
}

PATH_BEFORE_INSTALL="${PATH}"
UPGRADE_HINT='To upgrade a project you already have, run in its folder: pickle upgrade'
main "$@"
