---
description: Backtest a strategy over history with Pickle's simulator, and compare it with live
argument-hint: [strategy] [--start YYYY-MM-DD] [--end YYYY-MM-DD] [--cadence daily|weekly|monthly] [--opening-cash USD] [--settings JSON]
---

Backtest with the `backtest` tool of the `pickle-strategist` MCP server,
taking the strategy name and options from `$ARGUMENTS`. Without a strategy,
use the project's first (as `project_info` lists them). Without `--start`,
use five years before today with the monthly cadence. Pass `--settings` as an
object in `settings`.

Pickle calls the strategist's registered endpoint for each session, so first
call `pickle_command` with `command: "status"`: if the strategist is not
registered, say a backtest needs `/pickle-strategist:register` and stop. Tell
the user that `pickle-strategist serve` must be running with the code they
want tested (it calls their server, not the files here), then run the tool.
It waits up to five minutes; if the run is not finished, say so and read it
later with the `backtests` tool and its `backtest_run_id`.

Report, in plain words: the period and cadence, the total and annual return,
volatility, worst drawdown, closing value, and how many trades filled and were
rejected. Explain each rejection reason (for example `insufficient cash`, `no
price that session`, `limit not reached`) and, when the strategy's code
caused it, propose the fix. If the run failed, show its `error`: usually the
server stopped answering or refused a request; reproduce it with
`test_project`.

If the strategy has deployments (`pickle_command` with `command:
"deployments"`), offer to compare with its live record from the
`live_performance` tool. For charts, `pickle-strategist console` (in the
user's own terminal) shows each backtest beside the live record.

The same in the user's own terminal: `pickle-strategist backtest [STRATEGY]
--start YYYY-MM-DD`, `pickle-strategist backtest --list` and
`pickle-strategist backtest --show bt_...`.
