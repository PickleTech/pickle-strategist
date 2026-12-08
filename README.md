# Pickle strategist tools

Everything a strategist installs to write, test, serve and register
[Pickle](https://pickle-tech.com) strategies with Claude Code.

```sh
curl -fsSL https://raw.githubusercontent.com/PickleTech/pickle-strategist/main/install.sh | bash -s -- --staging
```

Or start at [pickle-tech.com/get-started](https://pickle-tech.com/get-started/), then read the
[get-started guide](docs/get-started.md).

## What is here

| Path | What it is |
| :- | :- |
| [`install.sh`](install.sh) | The installer (served from GitHub at `raw.githubusercontent.com/.../main/install.sh`) |
| [`site/`](site) | The pickle-tech.com website, including `/get-started/` (Cloudflare Pages) |
| [`.claude-plugin/marketplace.json`](.claude-plugin/marketplace.json) | The `pickle` Claude Code plugin marketplace |
| [`plugin/`](plugin) | The `pickle-strategist` plugin: skills, slash commands, and the MCP server's configuration |
| [`docs/get-started.md`](docs/get-started.md) | The get-started guide |

The `pickle-strategist` command and its MCP server (`pickle-strategist mcp`)
are in the [`pickle-strategy-sdk`](https://pypi.org/project/pickle-strategy-sdk/)
package.

## Without the installer

```sh
uv tool install --python '>=3.13' pickle-strategy-sdk
pickle-strategist environment staging
claude plugin marketplace add PickleTech/pickle-strategist
```

The plugin is installed per project: `pickle-strategist new` writes the
project's `.claude/settings.json` and runs
`claude plugin install pickle-strategist@pickle --scope project` there.

## Developing

`tests/install_test.sh` runs the installer in a throwaway home directory
against this checkout's plugin, and checks the plugin is installed for no
session but a new project's, and that Claude Code connects its MCP server
there. CI runs it on Linux and macOS, with `shellcheck` and
`claude plugin validate`.

`tests/e2e_staging.sh --email you@example.com --invite CODE` walks the whole
strategist flow against Pickle staging on your own machine: install, `new`,
`test`, `register --tunnel`, `serve --tunnel`, `status`, and (once approved)
`sandbox` and `deployments`. It stops at the first failing step and says which.
It installs the tools for real. Add `--cleanup` to remove what the run made
when it ends, passed or failed: the temp project, the strategist's key, and,
over ssh as an operator (`--ssh`, default `root@staging.pickle-tech.com`),
everything staging holds for the `e2e-*` name, via `pickle-platform strategist
remove`. Without it all of that stays; `--cleanup-only e2e-NNNN` removes an
earlier run's leftovers.

The install command fetches `install.sh` straight from `main` on GitHub, so a
merge to `main` publishes the installer.

`site/` is static HTML with no build step, served by Cloudflare Pages
(project `pickle-tech`, production branch `main`, build output directory
`site`) on `pickle-tech.com`. A merge to `main` publishes it, and each pull
request gets a preview URL. `site/_redirects` sends the old `/get-pickle` to
`/get-started/`.

Plugin releases: bump `version` in `plugin/.claude-plugin/plugin.json`, or
users keep their cached copy.

## License

Apache-2.0
