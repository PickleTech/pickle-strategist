---
description: List this strategist's investors, add one, or get a new paper login link
argument-hint: [add NAME | link INVESTOR_ID]
---

Call the `pickle_command` tool with `command: "investors"` and `args` from
`$ARGUMENTS`: nothing (or `list`) lists the investors; `add` and the
investor's name names a new investor and prints a one-time link; `link` and
an `investor_id` prints a new link. Pass `--json` too when you need the
fields.

Show the investors in plain words: name, whether each has connected their
IBKR paper login, and how many accounts and active mandates each has. For a
link, give the user the URL to send to that investor, say it works once and
when it expires, and that the investor enters their own IBKR paper username
and password there. Never ask the user, or the investor, for a password or
username yourself. Once an investor has connected, Pickle sets the mandate on
their account.

If Pickle says the registration is not approved, say investors come after
approval and suggest `/pickle-strategist:sandbox` to check its status. If the
tool says this SDK has no `investors` yet, say to run
`uv tool upgrade pickle-strategy-sdk` (0.11.0 or later). The same command for
the user's own terminal is `pickle-strategist investors`.
