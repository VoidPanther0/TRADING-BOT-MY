# Testing

Install dependencies, set PYTHONPATH to src, and run:

\`\`\`powershell
pip install -r requirements.txt
$env:PYTHONPATH="src"
python -m unittest discover -s tests -v
\`\`\`

Unit tests cover indicator output, no-signal behavior, lot sizing and daily-loss calculations. They do not prove broker execution reliability or profitability.

## Manual demo checklist
- [ ] Confirm demo account connected.
- [ ] Run dry-run and verify no orders are placed.
- [ ] Confirm broker symbol names and quotes.
- [ ] Enable demo execution explicitly in local config.
- [ ] Run a single demo pass and inspect any order.
- [ ] Verify SL and TP on the demo position.
- [ ] Check position and daily-loss guards.
- [ ] Review terminal Journal/Experts and application logs.
- [ ] Test Ctrl+C shutdown.
- [ ] Forward-test across sessions and market conditions.

A future backtester must model spread, commissions, swaps, slippage, execution delays, and trading sessions, and must separate in-sample and out-of-sample data. Passing unit tests is not proof of profitability.
