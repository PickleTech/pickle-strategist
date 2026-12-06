---
description: Create a Pickle strategist project with one empty strategy
argument-hint: <strategist-name>
allowed-tools: Bash(pickle-strategist new:*)
---

Create a Pickle strategist project named `$ARGUMENTS` (ask for a short
lowercase name if none was given) with `pickle-strategist new $ARGUMENTS`.
Then show the files it created, explain that the private key lives in
`~/.config/pickle-strategist/` and must be backed up and never committed, and
ask what the first strategy should do. Follow the `pickle-onboarding` skill
from step 3.
