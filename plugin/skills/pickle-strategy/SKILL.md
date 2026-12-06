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
  `uv run pickle-strategist add NAME`). Never edit the `[[strategies]]` list in
  `pickle-strategist.toml` by hand.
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

Run the `test_project` tool (all strategies against the contract's golden
requests, and the catalog) and `run_pytest` (the project's own tests). Fix
every failure before you report the work done. Add tests of the strategy's
own logic in `tests/`, building requests from the golden examples.

To check a ticket by hand, pass its JSON to `validate_ticket` with the
request it answers.
