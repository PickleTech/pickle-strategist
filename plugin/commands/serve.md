---
description: Serve this project's strategies locally for Pickle
argument-hint: [--public-host HOST | --tunnel]
---

Explain, then give the user this command to run in their own terminal (it
runs until stopped, so do not run it yourself unless asked):

    uv run pickle-strategist serve --pickle-signature $ARGUMENTS

It serves every strategy and `GET /catalog` on 127.0.0.1:8000 and accepts
only calls signed by Pickle. Behind the user's own proxy, pass the public
host name with `--public-host`. A strategist registered with `--tunnel` adds
`--tunnel`, which runs Pickle's tunnel beside the server and needs
`cloudflared` on PATH (`brew install cloudflared` on a Mac). Check `test_project` passes first.
