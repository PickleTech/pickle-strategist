# Becoming a Pickle strategist

Pickle runs investment strategies for investors' brokerage accounts. A
**strategist** writes strategies; Pickle calls them on a schedule with an
investor's account snapshot, receives the trades to make, executes them at the
broker, and sends back what happened. Your code never touches a broker or an
investor's credentials.

This guide takes you from nothing to a strategy Pickle can call, with Claude
doing most of the typing, in the Claude desktop app or in a terminal. Pickle
trades **paper (simulated) accounts only** for now.

## 1. Install

You need macOS or Linux (Windows: use WSL), and Claude Code in either form:
the [Claude desktop app](https://claude.ai/download)'s Code tab, or
[Claude Code](https://code.claude.com/docs/en/setup) in a terminal.

[Sign up](https://pickle-tech.com/sign-up) with your email address. Pickle
emails you a link (or, if Pickle invited you, you have one already). Its page
shows one command; run it in a terminal, in the folder where you want your
project:

```sh
curl -fsSL https://pickle-tech.com/install.sh | bash -s -- --staging --invite 483920
```

The six-digit code works once, for 30 minutes; opening the link again gives
a fresh one. Your new project keeps it, so Claude registers you without
asking for a code. Pickle allows one strategist per email address. Without a
code, the same command without `--invite ...` installs too, and a person at
Pickle approves you after you register.

`--staging` or `--prod` is required and chooses which Pickle your tools talk
to; only staging is open now. Change it later with
`pickle environment staging|prod`.

The installer installs [uv](https://docs.astral.sh/uv/) if needed and the
`pickle` command (the
[`pickle-strategy-sdk`](https://pypi.org/project/pickle-strategy-sdk/)
package, with its own Python 3.13). It doesn't need Claude to run, and it
doesn't start it. You can read the script first: [install.sh](../install.sh).

## 2. Create your project

In a terminal, the installer ends by asking for your strategist name: a short
lowercase name such as `my-firm`. It makes the project in a new folder of that
name, in the folder you ran it from. Press Enter to skip it. Without a
terminal, as in CI, it asks nothing.

Last, it runs `pickle claude` in the project, which asks where to open it:
in the Claude desktop app (macOS, recommended and already highlighted), with
`claude` in this terminal, or not now. Move with the arrow keys and press
Enter (or press a choice's number; Esc is not now). If you pick one, the next step is already done: just talk in the
terminal, or confirm the folder and press Enter in the desktop app.

You can also do it yourself at any time:

```sh
pickle new my-firm
```

`new` creates:

| Path | What it is |
| :- | :- |
| `pickle.toml` | Your strategist name, public key, and the list of strategies |
| `strategies/` | Your strategies, one module each; empty until you add the first |
| `tests/test_catalog.py` | A test that your catalog is one Pickle accepts |
| `CLAUDE.md` | Rules for Claude in this project; it starts your registration on your first message |
| `.claude/skills/pickle/` | Pickle's skill: how Claude drives the `pickle` command for you |

It also creates your signing key in `~/.config/pickle/my-firm.key`.
That file is how Pickle knows a request comes from you. **Back it up, and
never commit or share it.** The project holds only the public half.

## 3. Open it in Claude and talk

If you said not now, open the project in Claude whenever you're ready:

```sh
cd my-firm && pickle claude
```

It asks the same question. `pickle claude terminal` and `pickle claude desktop`
skip it.

- **Claude desktop app:** confirm the folder in the app, and press Enter to
  send the first message it fills in. To open it by hand instead, in the Code
  tab, choose **Local** in the environment selector under the message box,
  then the folder button beside it, **Open folder…**, and pick `my-firm`
  ([the app's own steps](https://code.claude.com/docs/en/desktop-quickstart)).
  Leave the session's worktree option off: a strategist project works in
  one folder, and if a session does open in a worktree, `pickle` and Claude
  still use the main project folder.
- **Terminal:** `claude` starts in the project and sends the first message
  for you.

The first message is "Set me up as a Pickle strategist: register me, start
my server, help me create my first strategy, and offer me a backtest of it."
Type it yourself if you open the folder another way.

The skill lives in the project, so both find it with nothing else to install.

From here you work in plain conversation; there are no commands to learn.
The project's skill, `pickle`, teaches Claude to drive the `pickle` command
for you. After the first message, Claude begins registering you right away. Later, start with something like "where am I?"; Claude runs
`pickle status`, which says where you are and what comes next, and takes you
through the rest:

1. **Registering.** Claude asks how Pickle should reach your server (a
   tunnel suits most people). If you installed with the command from your
   sign-up or invite link's page, your project already has your code, and
   Pickle takes your contact email from the email that link came in.
   Otherwise Claude asks whether Pickle emailed you a link; if so, open it
   again and give Claude the six-digit code the page shows. Without one,
   Claude suggests signing up, or asks for your contact email. A code works once and for 30 minutes, so it is fine to type it in
   the chat. With a code, Pickle approves you by itself once its checks
   pass; without one, a person at Pickle approves you afterwards. Either way
   works.
2. **Serving.** Right after registering, before you have any strategy,
   Claude starts your server in the background, through a Pickle tunnel if
   your machine isn't public (it needs
   [`cloudflared`](https://developers.cloudflare.com/cloudflare-one/connections/connect-networks/downloads/),
   `brew install cloudflared` on a Mac). The server keeps running after you
   close Claude. A tunnelled server serves paper accounts only, and misses
   runs while your machine sleeps.
3. **Approval.** As the server starts, Pickle checks it within seconds: that
   it can reach it and that your server answers its signed requests. With an
   sign-up or invite code you are approved then and there; without one, a person at
   Pickle approves you, and you can carry on meanwhile.
4. **Your first strategy.** Now the fun part: talk ideas through with
   Claude. Say what it should do, for example "keep 60% of the account in VTI
   and 40% in BND, rebalancing when either drifts more than 5 points, with the
   drift threshold as a setting". Claude adds it with a title that says so,
   such as "60/40 VTI/BND rebalance", writes it, runs the checks and restarts
   the server so Pickle picks it up (it restarts it after every change to
   your code). Then Claude asks whether you want a backtest of it, as it does
   after every new strategy. Ask Claude "where am I?" at any time.
5. **After approval.** Ask Claude to try a strategy in Pickle's sandbox, to
   backtest it over history, or to add an investor. An investor gets a
   one-time link where they enter their own IBKR paper login. You never handle
   an investor's password, and neither does Claude.

## 4. The same without Claude

Every step is a `pickle` command, so nothing needs Claude:

```sh
pickle status                    # where you are, and the next step
pickle test && uv run pytest     # check every strategy, and run your tests
pickle add "60/40 VTI/BND rebalance"   # a new strategy, by its title
pickle list                      # your strategies, by title
pickle register --tunnel --invite 483920   # or --email you@example.com, without an invite
pickle server start --tunnel     # serve in the background (or --public-host HOST)
pickle server restart            # after every change to a strategy's code
pickle server logs | status | stop
pickle sandbox [STRATEGY]        # Pickle calls it with a fake account
pickle backtest [STRATEGY ...] --start 2021-01-01 --wait   # several run at once, in one table
pickle deployments               # once approved
pickle investors add "Pat Doe"   # a one-time link to send Pat
pickle console                   # charts of backtests and live records
pickle upgrade                   # the newest pickle, and this project brought up to it
```

On your own public host instead of a tunnel, register with
`--endpoint https://your-host` and serve with `--public-host your-host`. Most
commands take `--json`. `pickle --help` lists them all.

If your key is ever exposed, `pickle key rotate` registers a new one, signed
by the old. If you lose it, contact Pickle to replace it.

## Upgrading

Claude tells you when a newer Pickle is out, and asks before it upgrades. You
can also ask it to ("upgrade Pickle"), or run this in your project:

```sh
pickle upgrade
```

It upgrades the `pickle` command, then your project: Pickle's skill and the
SDK your strategies run on. It runs your tests on the new SDK and restarts
your server only if they pass. `pickle status` shows the versions you have
and the newest one.

If your `pickle` is older than 0.22.8 it has no `upgrade` yet. Run the
installer once more, in your project folder, without a code:

```sh
curl -fsSL https://pickle-tech.com/install.sh | bash -s -- --staging
```

## Getting help

Ask Claude in your project; it can read the SDK's full guide. Report problems
at [PickleTech/pickle-strategist issues](https://github.com/PickleTech/pickle-strategist/issues).
