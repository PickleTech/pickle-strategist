# Writing a Pickle strategy

A Pickle strategy is a plain Python function. Pickle calls it with a
`TicketRequest` (an investor's account snapshot: cash, positions, prices,
compliance rules, the investor's settings) and it returns a `TradeTicket`
(the trades to make). Pickle executes the ticket at the broker. The strategy
never talks to a broker itself.

## Before you write code

1. Run `pickle guide` and read it. It is the SDK's own guide for the
   installed version.
2. Run `pickle list --json` to see the strategist's name and strategies.
3. For the shape of real input, run `pickle golden` (or
   `pickle golden ticket-request.json` for one).

## Rules

- One strategy per module in `strategies/`, a function decorated with
  `@strategy_service` that takes a `TicketRequest` and returns a `TradeTicket`.
- Add a strategy only with `pickle add NAME`. Never add, remove or rename entries in the
  `[[strategies]]` list in `pickle.toml`, and never change an
  entry's `name` or `target`.
- Whenever you write or change what a strategy does, set its entry's `title`
  (a few words, such as "60/40 VTI/BND rebalance") and `description` (one or
  two plain sentences an investor reads in Pickle's console) in
  `pickle.toml`. These two fields are the only ones you edit by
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
  (`~/.config/pickle/`), and never put secrets in the project.

## After every change

Check `pickle list` shows the strategy's real title and description. Run
`pickle test` (all strategies against the contract's golden requests, and the
catalog) and `uv run pytest` (the project's own tests), and the other checks
the project's CLAUDE.md names. Fix every failure before you report the work
done. Add tests of the strategy's own logic in `tests/`, building requests
from the golden examples. If the background server is running,
`pickle server restart` so Pickle calls the new code.

To check a ticket by hand, save its JSON and run
`pickle validate TICKET.json --golden ticket-request.json` (or
`--request REQUEST.json`).

## Backtesting

Once the strategist is registered and the server runs the current code
(`pickle server restart` after a change), `pickle backtest STRATEGY --start
YYYY-MM-DD --wait` has Pickle replay history against the
strategy: it calls the registered endpoint once per session with a simulated
account, fills the trades at that session's Treasury quotes (buys at the ask,
sells at the bid, no fees), pays coupons, maturities and fed funds on cash,
and returns the performance and every rejected trade with its reason. Use it
to check a change does what the user meant over real history, not as a
substitute for `test_project`. `is_backtest(request)` is true for these
calls; a strategy should not behave differently because of it. Bonds are
priced per unit of par, a quantity is a face amount, and a TIPS's marks are
already multiplied by its index ratio. Read past runs with `pickle backtest --list` and `--show bt_...`, and a
deployment's live record with `pickle performance DEPLOYMENT`. A strategist has ten
backtests a day, so do not run one after every edit.
