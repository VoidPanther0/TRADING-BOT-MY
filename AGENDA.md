# Jamal Project Agenda

**Current branch:** jamal-v1.0-build  
**Release target:** v1.0 demo-first baseline  
**Platform:** Windows + Python 3.11 + local MetaTrader 5 terminal  
**Execution:** dry-run default; demo-only orders when explicitly enabled  
**Live trading:** not implemented

## v1.0 baseline deliverables
- [x] Project identity and initial instruments.
- [x] Python package and YAML configuration.
- [x] MT5 terminal adapter and demo-account guard.
- [x] EMA crossover + RSI confirmation + ATR stop/target sample strategy.
- [x] Risk-based volume calculation.
- [x] Spread, position-count and daily equity-loss guards.
- [x] Dry-run and explicit demo execution modes.
- [x] Logs, unit tests, CI workflow and installation documentation.

## Acceptance checklist
- [ ] Install cleanly on target Windows machine with Python 3.11.
- [ ] Connect to the chosen broker's MT5 demo account.
- [ ] Configure exact broker symbol names and confirm quotes.
- [ ] Run dry-run without sending orders.
- [ ] Run unit tests successfully.
- [ ] Enable demo execution only after reviewing local risk settings.
- [ ] Verify demo order, SL and TP in MT5.
- [ ] Verify position and daily-loss guards.
- [ ] Complete extended demo forward testing and record results.

## Planned future phases
### v1.1 Backtesting and reporting
Historical data import, realistic spread/commission/swap/slippage modeling, performance reports, out-of-sample and walk-forward testing.

### v1.2 Dashboard and notifications
Local dashboard for connection status, signals, open trades, P/L, risk status, logs and safe controls. Add optional notifications.

### v1.3 AI providers
Optional NVIDIA NIM, OpenRouter, OpenAI and DeepSeek adapters. AI may summarize or explain signals but cannot bypass deterministic strategy and risk checks. Provider access and pricing must be checked at implementation time.

### v1.4 Packaging and operations
Installer, VPS guide, health monitoring, recovery tests, release automation and operational security review.

## Release rules
- No guaranteed profit or win-rate claims.
- No martingale, grid or averaging down in the baseline.
- Never commit broker passwords or API keys.
- Never bypass the demo-account guard.
- Backtests must include realistic costs and out-of-sample validation.
- Unit tests do not prove strategy profitability or broker execution reliability.
