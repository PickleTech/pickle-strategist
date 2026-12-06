---
description: Register this strategist and its server with Pickle
argument-hint: [endpoint URL] [contact email] [invite code]
---

Register this project's strategist with Pickle, following step 6 of the
`pickle-onboarding` skill. Check `test_project` passes first. Collect the
endpoint URL (or, if the server is not public, offer a Pickle tunnel with
`--tunnel` and no endpoint; serving then needs `cloudflared`), the
contact email and the invite code from `$ARGUMENTS` or by asking, then call
the `pickle_command` tool with `command: "register"`. Afterwards show the
registration with `command: "status"` and offer a sandbox run.
