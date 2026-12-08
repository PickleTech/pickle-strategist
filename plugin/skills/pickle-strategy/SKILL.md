---
name: pickle-strategy
description: Write, change or debug a Pickle trading strategy in a pickle-strategist project (a directory with pickle-strategist.toml). Use when the user asks to build a strategy, change what one trades, add settings, or fix a failing strategy test.
---

# Writing a Pickle strategy

A Pickle strategy is a plain Python function. Pickle calls it with a
`TicketRequest` (an investor's account snapshot: cash, positions, prices,
compliance rules, the investor's settings) and it returns a `TradeTicket`
(the trades to make). Pickle executes the ticket at the broker. The strategy
never talks to a broker itself.

## Before you write code

1. Call the `contract_guide` tool of the `pickle-strategist` MCP server and
   read it. It is the SDK's own guide for the installed version.
2. Call `project_info` to see the strategist's name and existing strategies.
3. For the shape of real input, call `golden_requests`.

## Rules

- One strategy per module in `strategies/`, a function decorated with
  `@strategy_service` that takes a `TicketRequest` and returns a `TradeTicket`.
- Add a strategy only with the `add_strategy` tool (or
  `pickle-strategist add NAME`). Never add, remove or rename entries in the
  `[[strategies]]` list in `pickle-strategist.toml`, and never change an
  entry's `name` or `target`.
- Whenever you write or change what a strategy does, set its entry's `title`
  (a few words, such as "60/40 VTI/BND rebalance") and `description` (one or
  two plain sentences an investor reads in Pickle's console) in
  `pickle-strategist.toml`. These two fields are the only ones you edit by
  hand; the placeholders `add` writes ("First", empty description) must not
  survive your change.
- The ticket must answer its request: `request_id=request.request_id`, a new
  `ticket_id` from `new_ticket_id()`, and `schema_version=request.schema_version`.
- List the request's compliance rules the ticket honours in
  `compliance_checks`. Never place a trade a rule forbids.
- Investor choices go in the module's `SETTINGS_SCHEMA` (JSON Schema, object,
  each property with a default). Refuse bad settings in
  `check_settings(settings)` by raising `StrategyRejection`.
- Use `Decimal` for money and quantities, never `float`.
- A strategy must be deterministic for a given request and fast: no network
  calls during a request unless the user insists and understands the risk.
- Never read or write the strategist's private key
  (`~/.config/pickle-strategist/`), and never put secrets in the project.

## After every change

Check `project_info` shows the strategy's real title and description. Run
the `test_project` tool (all strategies against the contract's golden
requests, and the catalog) and `run_pytest` (the project's own tests). Fix
every failure before you report the work done. Add tests of the strategy's
own logic in `tests/`, building requests from the golden examples.

To check a ticket by hand, pass its JSON to `validate_ticket` with the
request it answers.

## Backtesting

Once the strategist is registered and `pickle-strategist serve` runs the
current code, the `backtest` tool has Pickle replay history against the
strategy: it calls the registered endpoint once per session with a simulated
account, fills the trades at that session's Treasury quotes (buys at the ask,
sells at the bid, no fees), pays coupons, maturities and fed funds on cash,
and returns the performance and every rejected trade with its reason. Use it
to check a change does what the user meant over real history, not as a
substitute for `test_project`. `is_backtest(request)` is true for these
calls; a strategy should not behave differently because of it. Bonds are
priced per unit of par, a quantity is a face amount, and a TIPS's marks are
already multiplied by its index ratio. Read past runs with `backtests`, and a
deployment's live record with `live_performance`. A strategist has ten
backtests a day, so do not run one after every edit.
