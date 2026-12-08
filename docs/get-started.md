# Becoming a Pickle strategist

Pickle runs investment strategies for investors' brokerage accounts. A
**strategist** writes strategies; Pickle calls them on a schedule with an
investor's account snapshot, receives the trades to make, executes them at the
broker, and sends back what happened. Your code never touches a broker or an
investor's credentials.

This guide takes you from nothing to a strategy Pickle can call, with Claude
Code doing most of the typing. Pickle trades **paper (simulated) accounts
only** for now.

## 1. Install

You need macOS or Linux (Windows: use WSL) and
[Claude Code](https://code.claude.com/docs/en/setup). Then:

```sh
curl -fsSL https://raw.githubusercontent.com/PickleTech/pickle-strategist/main/install.sh | bash -s -- --staging
```

`--staging` or `--prod` is required and chooses which Pickle your tools talk
to; only staging is open now. Change it later with
`pickle-strategist environment staging|prod`.

The installer checks Claude Code is there, installs
[uv](https://docs.astral.sh/uv/) if needed, installs the `pickle-strategist`
command (the [`pickle-strategy-sdk`](https://pypi.org/project/pickle-strategy-sdk/)
package, with its own Python 3.13), and adds Pickle's plugin marketplace to
Claude Code. The **Pickle strategist** plugin itself is turned on per project
by `new` (next step), so Claude Code sessions outside your strategy projects
don't load it. Run the installer again any time to upgrade. You can read the script
first: [install.sh](../install.sh).

## 2. Create your project

```sh
pickle-strategist new my-firm     # your short lowercase strategist name
cd my-firm
claude
```

`new` creates:

| Path | What it is |
| :- | :- |
| `pickle-strategist.toml` | Your strategist name, public key, and the list of strategies |
| `strategies/first.py` | Your first strategy, which trades nothing yet |
| `tests/test_first.py` | Its test, against the contract's example requests |
| `CLAUDE.md` | Rules for Claude in this project |
| `.claude/settings.json` | Turns on the Pickle plugin for this project only |

It also creates your signing key in `~/.config/pickle-strategist/my-firm.key`.
That file is how Pickle knows a request comes from you. **Back it up, and
never commit or share it.** The project holds only the public half.

When Claude Code is installed, `new` also runs
`claude plugin install pickle-strategist@pickle --scope project` in the
project. In a project made before SDK 0.11.0, or in a clone of your project on
another machine, run that command yourself from the project folder.

## 3. Write a strategy with Claude

In Claude Code, describe what you want, for example:

> This is a Pickle strategy project. Make my `first` strategy keep 60% of the
> account in VTI and 40% in BND, rebalancing when either drifts more than 5
> points, with the drift threshold as a setting.

`first` is the empty starter strategy that `new` created. Start `claude` from
inside the project folder: the `CLAUDE.md` that `new` wrote there, together
with the plugin, tells Claude it's working on a Pickle strategy.

The plugin gives Claude the SDK's guide, the contract's example requests and
the project's checks through the local `pickle-strategist` MCP server, and
the `pickle-strategy` skill tells it the rules a strategy follows. Claude
runs the checks after each change.

Slash commands:

| Command | Does |
| :- | :- |
| `/pickle-strategist:add NAME [what it does]` | Add a strategy, its test and its catalog entry |
| `/pickle-strategist:test` | Check every strategy and the catalog, and run your tests |
| `/pickle-strategist:list` | List the project's strategies (the first is the sandbox's default) |
| `/pickle-strategist:register --tunnel --email EMAIL [--invite CODE]` | Register with Pickle (see step 5) |
| `/pickle-strategist:serve --tunnel` | The command that serves your strategies to Pickle |
| `/pickle-strategist:sandbox` | Pickle's checks, then a sandbox run once approved |
| `/pickle-strategist:backtest [STRATEGY] --start YYYY-MM-DD` | Backtest a strategy over history with Pickle's simulator |

The same, without Claude:

```sh
pickle-strategist add second   # a new strategy
pickle-strategist test         # every strategy against the golden requests
pickle-strategist list         # the project's strategies, in catalog order
uv run pytest                  # your own tests
```

Inside a project, `pickle-strategist test`, `add` and `serve` run themselves in
the project's own environment (its `.venv`), so you never need `uv run` for
them.

## 4. Serve

```sh
pickle-strategist serve --pickle-signature
```

This serves every strategy at `/<name>/strategy` and the catalog at
`GET /catalog` on `127.0.0.1:8000`, and refuses any call Pickle did not sign.
Pickle must reach it over public HTTPS, in one of two ways:

- **Your own host name.** Put the server behind a host name you control and
  pass it with `--public-host HOST`.
- **A Pickle tunnel**, for a laptop or any machine that is not public.
  Register with `--tunnel` (step 5), then serve with
  `pickle-strategist serve --pickle-signature --tunnel`. This needs
  [`cloudflared`](https://developers.cloudflare.com/cloudflare-one/connections/connect-networks/downloads/)
  (`brew install cloudflared` on a Mac). A tunnelled server serves paper
  accounts only, and misses runs while your machine sleeps.

## 5. Register

> If `pickle-strategist --help` lists no `register`, rerun the installer to
> upgrade.

Ask Claude to register (`/pickle-strategist:register`), or run it yourself.
`--email` is required; `--invite` takes the invite code Pickle sent you (without
one, a person at Pickle approves you). On a laptop, with a tunnel:

```sh
pickle-strategist register --tunnel --email you@example.com --invite YOUR-CODE
pickle-strategist serve --pickle-signature --tunnel    # leave it running
```

On your own public host:

```sh
pickle-strategist register --endpoint https://your-host --email you@example.com --invite YOUR-CODE
pickle-strategist serve --pickle-signature --public-host your-host
```

Within about five minutes Pickle checks, without a person: that it can reach
your server, that your catalog is valid, and that a signed test request gets a
valid answer. Then, in another terminal in the project folder:

- `pickle-strategist status` shows your registration and its checks.
  `register`, `status` and `sandbox` print a short summary; add `--json` for
  Pickle's whole answer.
- `pickle-strategist sandbox [STRATEGY] [--settings JSON]` has Pickle call
  one strategy (by default the first in `pickle-strategist list`) as it will
  for real, with a fake account, and shows the request, your ticket and the
  simulated execution.

Once approved, `pickle-strategist deployments` lists your deployments and
`pickle-strategist executions DEPLOYMENT` shows what Pickle ran and traded.

Registered (pending or approved), `pickle-strategist backtest [STRATEGY]
--start 2021-01-01 [--cadence daily|weekly|monthly] [--settings JSON]` has
Pickle replay history against your running server and prints the return,
volatility, worst drawdown and rejected trades; `pickle-strategist console`
shows your backtests as charts beside your deployments' live records. Needs
pickle-strategy-sdk 0.11.0 or later for the Claude tools.

If your key is ever exposed, `pickle-strategist key rotate` registers a new
one, signed by the old. If you lose it, contact Pickle to replace it.

## 6. Investors

Once approved, you name your investors and each connects their own IBKR paper
login, entered only in Pickle's web form. You never handle an investor's
password, and neither does Claude.

```sh
pickle-strategist investors add "Pat Doe"   # prints a one-time link to send Pat
pickle-strategist investors                 # your investors, and who has connected
pickle-strategist investors link cus_...    # a new link, if the first expired
```

A link works once, for 48 hours (`--hours` for up to 14 days). You have up
to ten investors. Once an investor has connected, Pickle sets the mandate on
their account. These commands need SDK 0.11.0 or later.

## Getting help

Ask Claude in your project; it can read the SDK's full guide. Report problems
at [PickleTech/pickle-strategist issues](https://github.com/PickleTech/pickle-strategist/issues).
