# Pickle strategist tools

Everything a strategist installs to write, test, serve and register
[Pickle](https://pickle-tech.com) strategies with Claude, in the desktop app
or a terminal.

```sh
curl -fsSL https://pickle-tech.com/install.sh | bash -s -- --staging
```

Or start at [pickle-tech.com/how-it-works](https://pickle-tech.com/how-it-works/), then read the
[get-started guide](docs/get-started.md).

## What is here

| Path | What it is |
| :- | :- |
| [`install.sh`](install.sh) | The installer (`pickle-tech.com/install.sh` redirects to it on GitHub's `main`) |
| [`site/`](site) | The pickle-tech.com website, including `/how-it-works/` (Cloudflare Pages) |
| [`docs/get-started.md`](docs/get-started.md) | The get-started guide |

The `pickle` command is in the [`pickle-strategy-sdk`](https://pypi.org/project/pickle-strategy-sdk/)
package, and so is Pickle's Claude skill: `pickle new` writes it into each
project's `.claude/skills/pickle/`, and `pickle upgrade` brings the command and
a project (its skill and its SDK) to the newest release (ADRs 0052 and 0071 in
PickleTech/pickle). Run inside a project, the installer ends with
`pickle upgrade --project` and makes no new one.

## Without the installer

```sh
uv tool install --python '>=3.13' pickle-strategy-sdk
pickle environment staging
```

## Developing

`tests/install_test.sh` runs the installer in a throwaway home directory
without Claude Code, and checks the command works, a new project carries the
skill and turns on no plugin, and without a terminal the installer asks
nothing. CI runs it on Linux and macOS, with `shellcheck`. It installs from
PyPI, so a change that needs a new SDK passes once that SDK is released.

`tests/e2e_staging.sh --email you@example.com --invite CODE` walks the whole
strategist flow against Pickle staging on your own machine: install, `new`,
`test`, `register --tunnel`, `serve --tunnel`, `status`, and (once approved)
`sandbox` and `deployments`. It stops at the first failing step and says which.
It installs the tools for real. Add `--cleanup` to remove what the run made
when it ends, passed or failed: the temp project, the strategist's key, and,
over ssh as an operator (`--ssh TARGET`, your root login on the staging
server, or `$PICKLE_STAGING_SSH`), everything staging holds for the `e2e-*`
name, via `pickle-admin strategist remove`. Without it all of that stays; `--cleanup-only e2e-NNNN` removes an
earlier run's leftovers.

The install command fetches `https://pickle-tech.com/install.sh`, which
`site/_redirects` sends to `install.sh` on `main` at raw.githubusercontent.com,
so a merge to `main` publishes the installer.

`site/` is static HTML with no build step, served by Cloudflare Pages
(project `pickle-tech`, production branch `main`, build output directory
`site`) on `pickle-tech.com` and, as the staging twin, `staging.pickle-tech.com`
(the same build; Pickle's ADR 0068). A merge to `main` publishes it, and each
pull request gets a preview URL. `site/_redirects` sends the old `/get-pickle`
to `/how-it-works/`, and `/sign-up` to the sign-up form at
`app-staging.pickle-tech.com/sign-up`: there is no production yet, so both
sites sign people up on staging.

## License

Apache-2.0
