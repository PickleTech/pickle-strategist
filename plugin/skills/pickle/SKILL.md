---
name: pickle
description: Everything a Pickle strategist does, through the `pickle` command - onboarding (register with or without an invite code, serve, wait for approval), writing and testing strategies, starting and restarting the server, sandbox runs, backtests, deployments and investors. Use in any folder with pickle.toml, or when the user wants to start with Pickle.
---

# Working as a Pickle strategist

Pickle runs investment strategies for investors' brokerage accounts. A
strategist writes strategies; Pickle calls them on a schedule with an account
snapshot and executes the trades they return. The user talks to you in plain
words; you run the `pickle` command for them and explain what happened. There
are no slash commands: never ask the user to type one.

## Start every conversation with `pickle status`

Run `pickle status --json` first, and again whenever you are unsure where
things stand. It reports the environment, the project, the key, the
registration and Pickle's checks (or `not_registered`), the background server,
and `next`: the next step. Tell the user in a sentence where they are and what
comes next, then do it.

If `pickle` is not found, the user installs it in a terminal with
`curl -fsSL https://raw.githubusercontent.com/PickleTech/pickle-strategist/main/install.sh | bash -s -- --staging`.
If no environment is chosen, run `pickle environment staging`.

If there is no project here, ask for the strategist's short lowercase name
(such as `my-firm`) and run `pickle new NAME --no-launch`. It makes the
project folder, the strategist's key and a first empty strategy. Then ask the
user to quit and run `claude` again inside that folder, since this plugin is
turned on per project.

## The onboarding path

Do each step for the user, show the result, and stop to fix anything that
fails. `pickle status` says which step is next. In a new project the first
step is registering: start it at once, before anything else, even when the
user's first message only says hello.

1. **Register.** Ask for the contact email, and ask whether Pickle sent an
   invite code as a yes-or-no question. Never ask the user to type the code
   in the chat. Registering through a tunnel suits a laptop or any machine
   that isn't public (most people); on their own public host name, use
   `--endpoint https://HOST` instead of `--tunnel` below.
   - With a code: tell the user a small window will open for them to paste
     it, so it goes to Pickle without passing through this chat, then run
     `pickle register --tunnel --email EMAIL --ask-invite` with a ten-minute
     timeout. If it says no dialog can open here, ask the user to run
     `pickle invite` in their own terminal, in this project folder, and to
     tell you when it is done; then run
     `pickle register --tunnel --email EMAIL`, which sends the code it saved.
     `pickle status` shows `invite_saved` meanwhile.
   - Without a code: `pickle register --tunnel --email EMAIL`. A person at
     Pickle approves it afterwards; say so, and that it can take a while.
   If the user pastes a code into the chat anyway, use it with
   `--invite CODE`, and mention that the window keeps it out of the chat next
   time. With an invite code, Pickle approves the registration by itself once
   its checks pass. Both paths are fine.
2. **Write the first strategy.** Ask what it should do, then follow
   [strategy.md](strategy.md). Finish with `pickle test` and `uv run pytest`
   both passing.
3. **Start the server.** `pickle server start --tunnel` (or
   `--public-host HOST`). It runs in the background, outlives this
   conversation, and waits until the server answers. The tunnel needs
   `cloudflared` (`brew install cloudflared` on a Mac); if it is missing, ask
   the user to install it. A tunnelled server serves paper accounts only and
   misses runs while the machine sleeps. Start it only once the first strategy
   passes its tests, so Pickle's checks and an invite's approval see a real
   strategy.
4. **Wait for the checks and approval.** Pickle checks a pending registration
   every five minutes while the server runs: that it can reach it, that the
   catalog is valid, and that a signed test request gets a valid answer.
   `pickle status` shows each check. If one fails, find the cause (often
   `pickle server logs`), fix it, `pickle server restart`, and check again
   later. Don't poll in a tight loop: tell the user what you are waiting for
   and check when they come back or ask.
5. **Try it in the sandbox.** Once approved (or while pending), `pickle sandbox
   [STRATEGY] [--settings JSON]` has Pickle call the strategy with a fake
   account and run the ticket against a simulated broker. Explain the trades
   and fills it shows.
6. **Investors.** Once approved, `pickle investors add "NAME"` prints a
   one-time link for the user to send that investor, who enters their own IBKR
   paper login there. `pickle investors` lists who has connected;
   `pickle investors link INVESTOR_ID` makes a new link. Pickle sets the
   mandates.

## The server

- **Restart it after every change to a strategy's code:** `pickle server
  restart` (it reuses the options it last started with). The server imports
  the code when it starts, so without a restart Pickle keeps calling the old
  code.
- `pickle server status` says whether it runs and answers; `pickle server logs`
  shows the end of its log (in the project's `.pickle/server.log`);
  `pickle server stop` stops it.
- Use `pickle server`, never `pickle serve` from your own shell: a server you
  start yourself dies with this conversation.

## Day to day

- `pickle list` lists the strategies; the first is what `sandbox` and
  `backtest` use when none is named. `pickle add NAME` adds one.
- `pickle backtest [STRATEGY] --start YYYY-MM-DD --wait` has Pickle replay
  history against the running server (registered, pending or approved). Report
  the period, return, volatility, worst drawdown and rejected trades, and fix
  rejections the strategy's code caused. A strategist has ten backtests a day,
  so don't run one after every edit. `pickle backtest --list` and
  `--show bt_...` read earlier runs.
- `pickle deployments` lists which investors' accounts run which strategy;
  `pickle executions DEPLOYMENT [EXECUTION]` shows what Pickle ran and traded;
  `pickle performance DEPLOYMENT` gives its live record.
- `pickle console` opens the strategist console in the user's browser, with
  charts of backtests and live records. Suggest it; it opens on their machine.
- Most commands take `--json` for Pickle's whole answer.

## Secrets

- The strategist's private key lives in `~/.config/pickle/` and never in the
  project. Never read it, print it, copy it or commit it. Tell the user once to
  back it up. If it is exposed, `pickle key rotate` replaces it.
- Never ask for an invite code in the chat; the `--ask-invite` window or
  `pickle invite` takes it.
- Never ask for a broker username or password, the user's or an investor's.
  Investors enter theirs only in Pickle's own web form, at the link.
- Pickle trades paper (simulated) accounts only until live trading opens.
