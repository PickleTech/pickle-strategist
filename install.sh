#!/usr/bin/env bash
# Install Pickle's strategist tools:
#
#   curl -fsSL https://raw.githubusercontent.com/PickleTech/pickle-strategist/main/install.sh | bash -s -- --staging
#
# --staging or --prod is required: it chooses which Pickle the tools talk to
# (`pickle environment`). Production is not open yet.
#
# 1. Checks that Claude Code is installed, and stops with a link if not.
# 2. Installs uv (https://docs.astral.sh/uv/) if it is missing.
# 3. Installs the pickle command (PyPI: pickle-strategy-sdk) as a uv tool.
# 4. Adds the Pickle plugin marketplace to Claude Code. The pickle
#    plugin (one skill that drives the pickle command) is not installed for
#    every Claude Code session: `pickle new` turns it on in each
#    project's .claude/settings.json and installs it for that project only.
#    A plugin an earlier installer put in your user settings is removed.
# 5. In a terminal, asks for a strategist name and runs `pickle new` with it,
#    which makes the project in the current folder and offers to start Claude
#    Code there. Enter skips it, so running the installer again to upgrade
#    makes nothing; without a terminal (CI) it is skipped.
#
# Running it again upgrades everything. It never asks for a password and never
# writes outside your home directory and the project folder you name.
#
# Settings, for testing or pinning (all optional):
#   PICKLE_SDK_SPEC        what `uv tool install` installs (default: pickle-strategy-sdk)
#   PICKLE_MARKETPLACE     the plugin marketplace (default: PickleTech/pickle-strategist)
#   PICKLE_SKIP_PLUGIN=1   install the command only, not the Claude marketplace
#   PICKLE_SKIP_PROJECT=1  don't offer to create a project

# Everything is inside main, which runs only once the whole script has
# downloaded: a cut-off download cannot run half an installer.
main() {
  set -euo pipefail

  local sdk_spec="${PICKLE_SDK_SPEC:-pickle-strategy-sdk}"
  local marketplace="${PICKLE_MARKETPLACE:-PickleTech/pickle-strategist}"
  local marketplace_name="pickle"
  local plugin="pickle@${marketplace_name}"
  local environment=""

  while [ "$#" -gt 0 ]; do
    case "$1" in
      --staging) environment="staging" ;;
      --prod | --production) environment="prod" ;;
      -h | --help)
        usage
        return 0
        ;;
      *) fail "unknown option: $1
$(usage)" ;;
    esac
    shift
  done
  if [ -z "${environment}" ]; then
    fail "choose which Pickle to use: --staging or --prod.
$(usage)"
  fi
  if [ "${environment}" = "prod" ]; then
    fail "Pickle production is not open yet. Use --staging:

    curl -fsSL https://raw.githubusercontent.com/PickleTech/pickle-strategist/main/install.sh | bash -s -- --staging"
  fi

  say "Installing Pickle's strategist tools for Pickle ${environment}."

  case "$(uname -s)" in
    Darwin | Linux) ;;
    *) fail "This installer supports macOS and Linux. On Windows, run it in WSL." ;;
  esac

  # 1. Claude Code.
  if ! command -v claude >/dev/null 2>&1; then
    fail "$(
      cat <<'TEXT'
Claude Code is not installed (no `claude` command on your PATH).
Install it first, then run this installer again:

    curl -fsSL https://claude.ai/install.sh | bash

More: https://code.claude.com/docs/en/setup
TEXT
    )"
  fi
  say "Found Claude Code: $(claude --version 2>/dev/null | head -n 1)"

  # 2. uv.
  if ! command -v uv >/dev/null 2>&1; then
    say "Installing uv..."
    need curl
    curl -LsSf https://astral.sh/uv/install.sh | sh
    export PATH="${HOME}/.local/bin:${HOME}/.cargo/bin:${PATH}"
    command -v uv >/dev/null 2>&1 || fail "uv was installed but is not on PATH; open a new terminal and run this again."
  fi
  say "Found uv: $(uv --version)"

  # 3. The pickle command. uv fetches a Python 3.13 if there is none.
  say "Installing the pickle command (${sdk_spec})..."
  uv tool install --upgrade --python '>=3.13' "${sdk_spec}"
  local tool_bin
  tool_bin="$(uv tool dir --bin)"
  export PATH="${tool_bin}:${PATH}"
  command -v pickle >/dev/null 2>&1 || fail "pickle did not install into ${tool_bin}."
  uv tool update-shell >/dev/null 2>&1 || true
  pickle environment "${environment}"

  # 4. The Claude plugin.
  if [ "${PICKLE_SKIP_PLUGIN:-0}" = "1" ]; then
    say "Skipping the Claude plugin (PICKLE_SKIP_PLUGIN=1)."
  else
    say "Adding the Pickle plugin marketplace to Claude Code..."
    # The marketplace is public: HTTPS works without a GitHub SSH key.
    export CLAUDE_CODE_PLUGIN_PREFER_HTTPS=1
    if claude plugin marketplace list 2>/dev/null | grep -qE "(^|[^[:alnum:]_-])${marketplace_name}([^[:alnum:]_-]|$)"; then
      claude plugin marketplace update "${marketplace_name}"
    else
      claude plugin marketplace add "${marketplace}"
    fi
    # Earlier installers put the plugin in the user's settings, which loaded
    # its MCP server in every Claude Code session. It belongs to projects now.
    if claude plugin list 2>/dev/null | grep -q "${plugin}" &&
      claude plugin uninstall "${plugin}" --scope user >/dev/null 2>&1; then
      say "Removed the Pickle plugin from your user settings: each project turns it on now."
      say "In a project made before this, run: claude plugin install ${plugin} --scope project"
    fi
  fi

  local tunnel_hint=""
  if ! command -v cloudflared >/dev/null 2>&1; then
    tunnel_hint="
To serve from a laptop through a Pickle tunnel, also install cloudflared
(macOS: brew install cloudflared; Linux: https://pkg.cloudflare.com)."
  fi

  cat <<TEXT

Pickle's strategist tools are installed.

  $(pickle --version 2>/dev/null || true)

The guide: https://github.com/PickleTech/pickle-strategist/blob/main/docs/get-started.md${tunnel_hint}
TEXT
  case ":${PATH_BEFORE_INSTALL}:" in
    *":${tool_bin}:"*) ;;
    *) printf '\nOpen a new terminal (or add %s to your PATH) to use pickle.\n' "${tool_bin}" ;;
  esac

  # 5. A project. The script itself is piped into bash, so the questions read
  # the terminal directly; with none, as in CI, there is nothing to ask.
  if [ "${PICKLE_SKIP_PROJECT:-0}" != "1" ] && { : </dev/tty; } 2>/dev/null; then
    offer_project
  else
    cat <<'TEXT'

Start a project, then talk to Claude in it:

    pickle new my-firm
TEXT
  fi
}

offer_project() {
  local name
  printf '\nStart a strategist project in %s?\n' "${PWD}"
  printf 'Your short lowercase strategist name (such as my-firm), or Enter to skip: '
  IFS= read -r name </dev/tty || name=""
  if [ -z "${name}" ]; then
    printf '\nSkipped. Later: pickle new my-firm\n'
    return 0
  fi
  if pickle new "${name}" </dev/tty; then
    return 0
  fi
  if [ -f "${name}/pickle.toml" ]; then
    printf '\nYour project %s is ready, but Claude Code did not start. Start it with: cd %s && claude\n' \
      "${PWD}/${name}" "${PWD}/${name}"
  else
    printf '\nThat did not work; try again with: pickle new NAME\n'
  fi
}

say() { printf '==> %s\n' "$*"; }

usage() {
  cat <<'TEXT'
Usage: curl -fsSL https://raw.githubusercontent.com/PickleTech/pickle-strategist/main/install.sh | bash -s -- --staging|--prod

  --staging   use Pickle staging (paper accounts; open now)
  --prod      use Pickle production (not open yet)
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
main "$@"
