#!/usr/bin/env bash
# Run install.sh in a throwaway HOME against this checkout's marketplace, then
# check the command works, the plugin is installed for no session but a
# project's, and nothing asks for a project without a terminal.
#
#   tests/install_test.sh [SDK_SPEC]
#
# SDK_SPEC is what uv installs (default: pickle-strategy-sdk from PyPI); pass a
# wheel path to test an unreleased SDK.
set -euo pipefail

# Behave as a fresh terminal: no settings from a Claude Code session around us.
while read -r variable; do unset "${variable}"; done < <(compgen -e | grep -E '^(CLAUDE|CLAUDECODE)')

repo="$(cd "$(dirname "$0")/.." && pwd)"
sandbox="$(mktemp -d)"
trap 'rm -rf "${sandbox}"' EXIT
export HOME="${sandbox}/home"
mkdir -p "${HOME}"
claude_bin="$(dirname "$(command -v claude)")"
# Without uv on PATH, the installer installs it into this HOME.
uv_bin="$(dirname "$(command -v uv || echo "${HOME}/.local/bin/uv")")"
export PATH="${claude_bin}:${uv_bin}:/usr/local/bin:/usr/bin:/bin"
export UV_TOOL_DIR="${HOME}/.local/share/uv/tools" UV_TOOL_BIN_DIR="${HOME}/.local/bin"

run_installer() {
  PICKLE_SDK_SPEC="${1:-pickle-strategy-sdk}" PICKLE_MARKETPLACE="${repo}" \
    bash "${repo}/install.sh" --staging
}

run_installer "${1:-}" </dev/null | tee "${sandbox}/out"
grep -q "pickle new my-firm" "${sandbox}/out"
echo "--- second run upgrades in place"
PICKLE_SKIP_PROJECT=1 run_installer "${1:-}"

plugin="pickle@pickle"
if claude plugin list 2>&1 | grep -q "${plugin}"; then
  echo "the installer should not install the plugin for every session" >&2
  exit 1
fi

echo "--- a plugin an earlier installer put in user settings is removed"
claude plugin install "${plugin}" --scope user
run_installer "${1:-}" | tee "${sandbox}/out"
grep -q "Removed the Pickle plugin from your user settings" "${sandbox}/out"
if claude plugin list 2>&1 | grep -q "${plugin}"; then
  echo "the user-scope plugin is still installed" >&2
  exit 1
fi

export PATH="${HOME}/.local/bin:${PATH}"
pickle --version
pickle environment | grep -q "^staging https://api-staging.pickle-tech.com"
grep -q "server" <<<"$(pickle --help)" || { echo "this SDK has no server command" >&2; exit 1; }

cd "${sandbox}"
pickle new ci-firm
cd ci-firm
grep -q '"pickle@pickle": true' .claude/settings.json
pickle test

grep -q "pickle status" CLAUDE.md
pickle status

echo "--- the project has the plugin's one skill, and no MCP server"
grep -q "${plugin}" <<<"$(claude plugin list 2>&1)"
find "${HOME}/.claude/plugins" -path "*skills/pickle/SKILL.md" | grep -q . ||
  { echo "the plugin's pickle skill is not installed" >&2; exit 1; }
if find "${HOME}/.claude/plugins" -name ".mcp.json" -path "*pickle*" | grep -q .; then
  echo "the plugin should have no MCP server" >&2
  exit 1
fi

echo "--- the environment is required, and prod is not open"
for args in "" "--prod" "--bogus"; do
  # shellcheck disable=SC2086 # word splitting is the point: "" passes nothing
  if bash "${repo}/install.sh" ${args} >"${sandbox}/out" 2>&1; then
    echo "the installer should have refused: '${args}'" >&2
    exit 1
  fi
done
grep -q "unknown option" "${sandbox}/out"

echo "--- missing Claude Code stops with a link"
if PATH="${uv_bin}:/usr/bin:/bin" bash "${repo}/install.sh" --staging >"${sandbox}/out" 2>&1; then
  echo "the installer should have failed without claude" >&2
  exit 1
fi
grep -q "https://claude.ai/install.sh" "${sandbox}/out"
echo "install test passed"
