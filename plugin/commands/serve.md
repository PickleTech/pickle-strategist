---
description: Serve this project's strategies locally for Pickle
argument-hint: [--public-host HOST | --tunnel]
---

Explain, then give the user this exact command to paste into a second
terminal, in the project folder (it runs until stopped, so do not run it
yourself unless asked):

    pickle-strategist serve --pickle-signature $ARGUMENTS

If `$ARGUMENTS` is empty, use `--tunnel` when `status` shows a tunnel, else
ask for the public host name. `pickle-strategist` runs itself in the project's
own environment, so the user needs no `uv run`. Once it runs, Pickle checks a
pending registration within about five minutes; offer
`/pickle-strategist:sandbox` to follow along.

It serves every strategy and `GET /catalog` on 127.0.0.1:8000 and accepts
only calls signed by Pickle. Behind the user's own proxy, pass the public
host name with `--public-host`. A strategist registered with `--tunnel` adds
`--tunnel`, which runs Pickle's tunnel beside the server and needs
`cloudflared` on PATH (`brew install cloudflared` on a Mac). Check `test_project` passes first.
