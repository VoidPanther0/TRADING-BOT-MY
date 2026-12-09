# Jamal Risk Policy

Jamal v1.0 is demo-only. The default configuration disables order execution.

## Default engineering limits
- Risk per trade: 0.25% of balance.
- Daily equity-loss guard: 1% from a locally stored UTC-day starting baseline.
- Maximum two Jamal positions total.
- Maximum one Jamal position per symbol.
- Maximum volume: 0.10 lots.
- Maximum spread: 50 points.

These are sample software defaults, not investment recommendations or guarantees.

## Order gates
Orders require an MT5 demo account, the --demo CLI flag, explicit config enablement, acceptable spread, an untriggered daily loss guard, available position capacity, and valid broker volume metadata.

## Position sizing
Lot sizing estimates risk from account balance, risk percentage, entry-to-stop distance, broker tick size/value, volume min/max/step, and a local max-volume cap. Tick values, contract sizes, conversion and slippage differ by broker. Realized losses can exceed estimates.

## Daily guard limitations
The daily baseline is a local JSON file keyed by account and UTC date. It is not tamper-proof, broker-enforced, or a replacement for account-level controls. Deleting the file resets the baseline on next startup.

## Operational rules
Keep stop-loss attached. Never remove stops to force a rejected order. Stop the bot if quotes or account data behave unexpectedly. Do not commit broker passwords or API keys. Supervise the demo terminal.

Live execution is not implemented. Do not bypass the account guard.
