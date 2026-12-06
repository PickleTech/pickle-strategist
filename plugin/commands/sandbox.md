---
description: Check this strategist's registration and try a strategy in Pickle's sandbox
argument-hint: [strategy] [--settings JSON]
---

Call the `pickle_command` tool with `command: "status"` and show the
registration and Pickle's checks in plain words: what passed, what failed and
why. If it is still `pending` with no checks yet, say Pickle checks every five
minutes while `pickle-strategist serve --pickle-signature --tunnel` (or
`--public-host`) is running, and stop.

Once it is `approved`, call `pickle_command` with `command: "sandbox"` and
`args` from `$ARGUMENTS` (a strategy name, and `--settings` as JSON, both
optional; without a name Pickle runs the first strategy in the catalog, as
`project_info` lists them). Pickle calls the strategy with a fake account, as it will for real,
and runs the ticket against a simulated broker. Show the trades it asked for
and the simulated fills. The same command for the user's own terminal is
`pickle-strategist sandbox`.
