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
`pickle environment staging|prod`.

The installer checks Claude Code is there, installs
[uv](https://docs.astral.sh/uv/) if needed, installs the `pickle`
command (the [`pickle-strategy-sdk`](https://pypi.org/project/pickle-strategy-sdk/)
package, with its own Python 3.13), and adds Pickle's plugin marketplace to
Claude Code. The **Pickle strategist** plugin itself is turned on per project
by `new` (next step), so Claude Code sessions outside your strategy projects
don't load it. Run the installer again any time to upgrade. You can read the script
first: [install.sh](../install.sh).

## 2. Create your project and start Claude

Run in a terminal, the installer ends by asking for your strategist name: a
short lowercase name such as `my-firm`. It makes the project in a new folder
of that name, in the folder you ran it from, and asks whether to start Claude
Code there. Press Enter at the name to skip it (when you rerun the installer
to upgrade, say). Without a terminal, as in CI, it asks nothing.

You can also do it yourself at any time:

```sh
pickle new my-firm     # asks whether to start Claude Code in my-firm/
```

`new` creates:

| Path | What it is |
| :- | :- |
| `pickle.toml` | Your strategist name, public key, and the list of strategies |
| `strategies/first.py` | Your first strategy, which trades nothing yet |
| `tests/test_first.py` | Its test, against the contract's example requests |
| `CLAUDE.md` | Rules for Claude in this project, and a pointer to the `pickle` skill |
| `.claude/settings.json` | Turns on the Pickle plugin for this project only |

It also creates your signing key in `~/.config/pickle/my-firm.key`.
That file is how Pickle knows a request comes from you. **Back it up, and
never commit or share it.** The project holds only the public half.

When Claude Code is installed, `new` also runs
`claude plugin install pickle@pickle --scope project` in the project. In a
clone of your project on another machine, run that command yourself from the
project folder.

Later, come back with `cd my-firm && claude`.

## 3. Talk to Claude

From here you work in plain conversation; there are no commands to learn.
The plugin's one skill, `pickle`, teaches Claude to drive the `pickle`
command for you. When `pickle new` starts Claude in your new project, Claude
begins registering you right away. Later, start with something like
"where am I?"; Claude runs `pickle status`, which says where you are and what
comes next, and takes you through the rest:

1. **Registering.** Claude asks for your contact email and whether Pickle
   sent you an invite code. If it did, a small window opens on your screen
   for you to paste the code into: it goes straight to Pickle, and Claude
   never sees it. With an invite code, Pickle approves you by itself once its
   checks pass; without one, a person at Pickle approves you afterwards.
   Either way works. Where no window can open (over SSH, for example), run
   `pickle invite` in your own terminal in the project; it saves the code
   privately for Claude's next `pickle register`.
2. **Your first strategy.** Say what it should do, for example "keep 60% of
   the account in VTI and 40% in BND, rebalancing when either drifts more than
   5 points, with the drift threshold as a setting". Claude writes it and runs
   the checks.
3. **Serving.** Claude starts your server in the background, through a Pickle
   tunnel if your machine isn't public (it needs
   [`cloudflared`](https://developers.cloudflare.com/cloudflare-one/connections/connect-networks/downloads/),
   `brew install cloudflared` on a Mac), and restarts it after every change to
   your code. The server keeps running after you close Claude. A tunnelled
   server serves paper accounts only, and misses runs while your machine
   sleeps.
4. **Approval.** While the server runs, Pickle checks it within about five
   minutes: that it can reach it, that your catalog is valid, and that a
   signed test request gets a valid answer. Ask Claude "where am I?" at any
   time.
5. **After approval.** Ask Claude to try a strategy in Pickle's sandbox, to
   backtest it over history, or to add an investor. An investor gets a
   one-time link where they enter their own IBKR paper login. You never handle
   an investor's password, and neither does Claude.

## 4. The same without Claude

Every step is a `pickle` command, so nothing needs Claude:

```sh
pickle status                    # where you are, and the next step
pickle test && uv run pytest     # check every strategy, and run your tests
pickle add second                # a new strategy
pickle register --tunnel --email you@example.com --ask-invite   # or without, if no code
pickle server start --tunnel     # serve in the background (or --public-host HOST)
pickle server restart            # after every change to a strategy's code
pickle server logs | status | stop
pickle sandbox [STRATEGY]        # Pickle calls it with a fake account
pickle backtest [STRATEGY] --start 2021-01-01 --wait
pickle deployments               # once approved
pickle investors add "Pat Doe"   # a one-time link to send Pat
pickle console                   # charts of backtests and live records
```

On your own public host instead of a tunnel, register with
`--endpoint https://your-host` and serve with `--public-host your-host`. Most
commands take `--json`. `pickle --help` lists them all.

If your key is ever exposed, `pickle key rotate` registers a new one, signed
by the old. If you lose it, contact Pickle to replace it.

## Getting help

Ask Claude in your project; it can read the SDK's full guide. Report problems
at [PickleTech/pickle-strategist issues](https://github.com/PickleTech/pickle-strategist/issues).
