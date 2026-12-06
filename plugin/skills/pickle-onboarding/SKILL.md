---
name: pickle-onboarding
description: Guide a new Pickle strategist from an empty folder to a registered strategy server - create the project, write and test a first strategy, serve it, and register with Pickle. Use when the user is getting started with Pickle or asks how to register, serve or get their strategy onto Pickle.
---

# Onboarding a Pickle strategist

Walk the user through these steps in order, doing each one for them and
showing the result. Stop at a step that fails and fix it first.

1. **Tools.** Check `pickle-strategist --version` runs. If not, the user
   installs with `curl -fsSL https://pickle-tech.com/get-pickle | bash`.
2. **Project.** If there is no `pickle-strategist.toml` here or above, ask
   for the strategist's short lowercase name (such as `my-firm`) and run
   `pickle-strategist new NAME`, then work in that directory. `new` creates
   the strategist's signing key in `~/.config/pickle-strategist/`; tell the
   user to back it up and never commit it.
3. **First strategy.** Ask what the strategy should do, then write it with
   the `pickle-strategy` skill.
4. **Test.** Run the `test_project` and `run_pytest` tools until both pass.
5. **Serve.** `uv run pickle-strategist serve --pickle-signature` serves every
   strategy and the catalog on 127.0.0.1:8000, accepting only calls signed by
   Pickle. Pickle must reach it over public HTTPS: either the user's own host
   name (pass it with `--public-host`), or a Pickle tunnel offered at
   registration.
6. **Register.** Use the `pickle_command` tool with `command: "register"`
   (see `pickle-strategist register --help` for its arguments: the endpoint,
   a contact email, an invite code, and `--tunnel` for a server that is not
   public). If the tool says the SDK does not have `register` yet, tell the
   user registration opens soon and that everything up to step 5 is done.
7. **Sandbox.** Once registered, `pickle_command` with `command: "sandbox"`
   has Pickle call the endpoint with a fake account, as it will for real, and
   shows the ticket and the execution. `status` shows the registration.
8. **After approval.** `pickle_command` with `command: "deployments"` lists
   the strategist's deployments (which investors' accounts run which
   strategy), and `command: "executions"` with the deployment id (and
   optionally an execution id) shows what Pickle ran and traded.

Pickle trades paper (simulated) accounts only until live trading opens. Never
ask the user for a broker password: investors enter theirs only in Pickle's
own web form.
