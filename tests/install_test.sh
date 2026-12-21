#!/usr/bin/env bash
# Run install.sh in a throwaway HOME, then check the command works without
# Claude Code, a new project carries Pickle's skill, nothing asks for a
# project without a terminal, and run inside a project it upgrades that one.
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
# Without uv on PATH, the installer installs it into this HOME. CI installs
# no Claude Code: the installer must not need it.
uv_bin="$(dirname "$(command -v uv || echo "${HOME}/.local/bin/uv")")"
export PATH="${uv_bin}:/usr/local/bin:/usr/bin:/bin"
export UV_TOOL_DIR="${HOME}/.local/share/uv/tools" UV_TOOL_BIN_DIR="${HOME}/.local/bin"

run_installer() {
  PICKLE_SDK_SPEC="${1:-pickle-strategy-sdk}" bash "${repo}/install.sh" --staging
}

expect() {
  grep -qF -- "$1" "$2" || { echo "expected '$1' in $2:" >&2; cat "$2" >&2; exit 1; }
}

run_installer "${1:-}" </dev/null >"${sandbox}/out"
cat "${sandbox}/out"
expect "pickle new my-firm" "${sandbox}/out"
expect "run in its folder: pickle upgrade" "${sandbox}/out"
expect "Claude desktop app" "${sandbox}/out"
echo "--- second run upgrades in place"
PICKLE_SKIP_PROJECT=1 run_installer "${1:-}"

export PATH="${HOME}/.local/bin:${PATH}"
pickle --version
grep -qF "[{terminal,desktop}]" <<<"$(pickle claude --help 2>/dev/null)" || { echo 'the installer runs a bare "pickle claude", which asks where; this SDK needs 0.21.3 or later' >&2; exit 1; }
pickle environment >"${sandbox}/env"
expect "staging https://api-staging.pickle-tech.com" "${sandbox}/env"

cd "${sandbox}"
pickle new ci-firm >"${sandbox}/new"
expect "Your private key is" "${sandbox}/new"
echo "--- an invite code from the installer is kept in the new project"
grep -qF -- "--invite" <<<"$(pickle new --help 2>/dev/null)" || { echo 'the installer passes --invite to pickle new; this SDK needs 0.22.0 or later' >&2; exit 1; }
pickle new invited-firm --no-git --invite 483920 >/dev/null
test "$(cat invited-firm/.pickle/invite)" = 483920 || { echo "pickle new did not keep the invite code" >&2; exit 1; }
cd ci-firm
pickle test

echo "--- the project carries Pickle's skill and turns on no plugin"
test -f .claude/skills/pickle/SKILL.md || { echo "no skill in the project" >&2; exit 1; }
test -f .claude/skills/pickle/strategy.md || { echo "no strategy.md in the project" >&2; exit 1; }
test ! -e .claude/settings.json || { echo "the project should turn on no plugin" >&2; exit 1; }
expect "pickle status --json" CLAUDE.md
pickle status

echo "--- run inside a project, the installer upgrades it and makes no new one"
grep -qF -- "--project" <<<"$(pickle upgrade --help 2>/dev/null)" || { echo 'the installer runs "pickle upgrade --project"; this SDK needs 0.22.8 or later' >&2; exit 1; }
run_installer "${1:-}" </dev/null >"${sandbox}/out"
expect "This folder is a Pickle project" "${sandbox}/out"
expect "the command's version" "${sandbox}/out"
if grep -qF "Start a project with" "${sandbox}/out"; then
  echo "inside a project the installer should offer no new one" >&2
  exit 1
fi

echo "--- the environment is required, and prod is not open"
for args in "" "--prod" "--staging --invite" "--staging --invite 12;3" "--bogus"; do
  # shellcheck disable=SC2086 # word splitting is the point: "" passes nothing
  if bash "${repo}/install.sh" ${args} >"${sandbox}/out" 2>&1; then
    echo "the installer should have refused: '${args}'" >&2
    exit 1
  fi
done
expect "unknown option" "${sandbox}/out"
echo "install test passed"
