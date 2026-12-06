# Pickle strategist tools

Everything a strategist installs to write, test, serve and register
[Pickle](https://pickle-tech.com) strategies with Claude Code.

```sh
curl -fsSL https://pickle-tech.com/get-pickle | bash -s -- --staging
```

Then read the [onboarding guide](docs/onboarding.md).

## What is here

| Path | What it is |
| :- | :- |
| [`install.sh`](install.sh) | The installer `pickle-tech.com/get-pickle` serves |
| [`.claude-plugin/marketplace.json`](.claude-plugin/marketplace.json) | The `pickle` Claude Code plugin marketplace |
| [`plugin/`](plugin) | The `pickle-strategist` plugin: skills, slash commands, and the MCP server's configuration |
| [`docs/onboarding.md`](docs/onboarding.md) | The onboarding guide |

The `pickle-strategist` command and its MCP server (`pickle-strategist mcp`)
are in the [`pickle-strategy-sdk`](https://pypi.org/project/pickle-strategy-sdk/)
package.

## Without the installer

```sh
uv tool install --python '>=3.13' pickle-strategy-sdk
pickle-strategist environment staging
claude plugin marketplace add PickleTech/pickle-strategist
claude plugin install pickle-strategist@pickle
```

## Developing

`tests/install_test.sh` runs the installer in a throwaway home directory
against this checkout's plugin, and checks Claude Code connects the MCP
server. CI runs it on Linux and macOS, with `shellcheck` and
`claude plugin validate`.

`pickle-tech.com/get-pickle` redirects (Cloudflare redirect rule, 302) to
`https://raw.githubusercontent.com/PickleTech/pickle-strategist/main/install.sh`,
so a merge to `main` publishes the installer.

Plugin releases: bump `version` in `plugin/.claude-plugin/plugin.json`, or
users keep their cached copy.

## License

Apache-2.0
