---
description: Register this strategist and its server with Pickle
argument-hint: [--tunnel | --endpoint URL] --email EMAIL [--invite CODE]
---

Register this project's strategist with Pickle, following step 6 of the
`pickle-onboarding` skill. Check `test_project` passes first. Collect the
endpoint URL (or, if the server is not public, offer a Pickle tunnel with
`--tunnel` and no endpoint; serving then needs `cloudflared`), the
contact email (`--email` is required) and the invite code (optional; without
one a person at Pickle approves) from `$ARGUMENTS` or by asking, then call
the `pickle_command` tool with `command: "register"` and `args` such as
`["--tunnel", "--email", EMAIL, "--invite", CODE]`. The same command for the
user's own terminal is
`pickle-strategist register --tunnel --email EMAIL --invite CODE`. Afterwards show the
registration with `command: "status"` and offer a sandbox run.
