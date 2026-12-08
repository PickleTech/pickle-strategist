---
name: pickle-onboarding
description: Guide a new Pickle strategist from an empty folder to a registered strategy server - create the project, write and test a first strategy, serve it, and register with Pickle. Use when the user is getting started with Pickle or asks how to register, serve or get their strategy onto Pickle.
---

# Onboarding a Pickle strategist

Walk the user through these steps in order, doing each one for them and
showing the result. Stop at a step that fails and fix it first.

1. **Tools.** Check `pickle-strategist --version` runs. If not, the user
   installs with `curl -fsSL https://raw.githubusercontent.com/PickleTech/pickle-strategist/main/install.sh | bash -s -- --staging`.
   `pickle-strategist environment` shows which Pickle the tools talk to; if
   none is chosen, run `pickle-strategist environment staging`.
2. **Project.** If there is no `pickle-strategist.toml` here or above, ask
   for the strategist's short lowercase name (such as `my-firm`) and run
   `pickle-strategist new NAME`, then work in that directory. `new` creates
   the strategist's signing key in `~/.config/pickle-strategist/`; tell the
   user to back it up and never commit it.
   It also turns on this plugin for the new project only, so ask the user to
   start `claude` again from inside that folder.
3. **First strategy.** Ask what the strategy should do, then write it with
   the `pickle-strategy` skill.
4. **Test.** Run the `test_project` and `run_pytest` tools until both pass.
5. **Serve.** `pickle-strategist serve --pickle-signature` serves every
   strategy and the catalog on 127.0.0.1:8000, accepting only calls signed by
   Pickle. Pickle must reach it over public HTTPS. Ask which applies:
   - **Their own public host name** (a server or a proxy they run): serve
     with `--public-host HOST` and register with `--endpoint https://HOST`.
   - **A laptop or any machine that is not public:** register with
     `--tunnel` (no `--endpoint`), then serve with
     `pickle-strategist serve --pickle-signature --tunnel`, which runs
     Pickle's tunnel beside the server. It needs `cloudflared` on PATH
     (`brew install cloudflared` on a Mac; Linux packages at
     https://pkg.cloudflare.com). A tunnelled server serves paper accounts
     only, and misses runs while the laptop sleeps.
   Serving runs until stopped, so give the user the command to run in their
   own terminal rather than running it yourself.
6. **Register.** Use the `pickle_command` tool with `command: "register"`
   and `args` such as `["--endpoint", "https://HOST", "--email", EMAIL,
   "--invite", CODE]`, or `["--tunnel", "--email", EMAIL, "--invite", CODE]`
   (see `pickle-strategist register --help`). `--email` is required and
   exactly one of `--endpoint` or `--tunnel`; `--invite` is optional (without
   it a person at Pickle approves). When giving the user a command to type,
   give the whole line, such as
   `pickle-strategist register --tunnel --email EMAIL --invite CODE`. If the tool says the SDK does
   not have `register` yet, tell the user to rerun the installer to upgrade.
7. **Sandbox.** Once registered, `pickle_command` with `command: "sandbox"`
   has Pickle call the endpoint with a fake account, as it will for real, and
   shows the ticket and the execution. `status` shows the registration.
8. **After approval.** `pickle_command` with `command: "deployments"` lists
   the strategist's deployments (which investors' accounts run which
   strategy), and `command: "executions"` with the deployment id (and
   optionally an execution id) shows what Pickle ran and traded.
9. **Investors.** Once approved, `command: "investors"` with `args: ["add",
   NAME]` names an investor and prints a one-time link for the user to send
   them; the investor enters their own IBKR paper login there. `args: []`
   lists the investors and who has connected, and `["link", INVESTOR_ID]`
   makes a new link (SDK 0.11.0 or later). Pickle sets the mandates.

If the strategist's key is ever exposed, `pickle-strategist key rotate` (run
by the user in their terminal) registers a new key, signed by the old one.

Pickle trades paper (simulated) accounts only until live trading opens. Never
ask the user for a broker password: investors enter theirs only in Pickle's
own web form.
