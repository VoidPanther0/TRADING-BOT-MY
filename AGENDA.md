# Jamal Project Agenda

**Current release:** v1.0 demo-first baseline (native MT5 Expert Advisor + Python application)  
**Active platform:** MetaTrader 5 desktop on Windows  
**Implementation languages:** MQL5 (Expert Advisor) and Python 3.11 (baseline application)  
**Active development branch:** main  
**Execution:** dry-run default; demo-only orders when explicitly enabled  
**Live trading:** not implemented

## Platform decision

- [x] v1 runs natively inside MetaTrader 5 as an Expert Advisor.
- [x] MQL5 is the implementation language of the EA.
- [x] A Python 3.11 baseline runs alongside it on Windows with a local MT5 terminal; the EA does not depend on Python.
- [x] Current source of truth is the main branch.
- [ ] Deeper Python tooling (backtesting, reporting) may evolve after the MT5 version is validated.

## Current v1 scope

### Native MT5 Expert Advisor

- Native MT5 EA attached to a chart.
- Supported timeframes restricted to M1, M5 and M15.
- EMA crossover with RSI confirmation.
- ATR-based stop loss and take profit.
- Risk-based volume calculation.
- Demo-account-only execution guard.
- Execution disabled by default until the user explicitly enables the EA input.
- Spread, open-position and daily equity-loss guards.
- On-chart status panel.
- Broker-specific settings verified through MT5 demo testing.

### Python baseline

- Windows + locally installed MT5 terminal connection.
- Supported timeframes restricted to M1, M5 and M15.
- Demo-account verification; non-demo accounts are rejected.
- Dry-run by default; demo orders require both CLI and config opt-in.
- EMA(20/50) crossover + RSI(14) filter + ATR(14) stop/target example.
- Risk-based lot estimate using broker tick specifications.
- Spread, max-position and daily equity-loss guards.
- YAML config, local logs, unit tests and CI workflow.

## Initial instruments

- EURUSD
- XAUUSD
- US30
- XAGUSD

Future candidates: GBPUSD and USDJPY.

Broker symbol names can contain suffixes or prefixes. Verify exact names, contract specifications, tick values, volume steps, stop levels and trading sessions in the target MT5 terminal. The v1 EA runs on the chart symbol; attach it to each symbol/timeframe separately.

## Release phases

### v1.0: Demo-first baseline

Native MT5 Expert Advisor:

- [x] Native MQL5 EA source added.
- [x] Demo-only account check.
- [x] Explicit demo execution opt-in.
- [x] EMA/RSI/ATR example strategy.
- [x] Risk sizing, spread and position guards.
- [x] Daily equity-loss guard.
- [x] On-chart status panel.
- [ ] Compile in MetaEditor and resolve any broker/build-specific issues.
- [ ] Test signal-only mode in Strategy Tester.
- [ ] Verify demo orders, SL and TP with the chosen broker.

Python baseline:

- [x] Project identity and initial instruments.
- [x] Python package and YAML configuration.
- [x] MT5 terminal adapter and demo-account guard.
- [x] EMA crossover + RSI confirmation + ATR stop/target sample strategy.
- [x] Risk-based volume calculation.
- [x] Spread, position-count and daily equity-loss guards.
- [x] Dry-run and explicit demo execution modes.
- [x] Logs, unit tests, CI workflow and installation documentation.
- [ ] Install cleanly on target Windows machine with Python 3.11.
- [ ] Connect to the chosen broker's MT5 demo account.
- [ ] Configure exact broker symbol names and confirm quotes.
- [ ] Run dry-run without sending orders.
- [ ] Run unit tests successfully.
- [ ] Enable demo execution only after reviewing local risk settings.
- [ ] Verify demo order, SL and TP in MT5.
- [ ] Verify position and daily-loss guards.
- [ ] Complete extended demo forward testing and record results.

### v1.1: Strategy validation and reporting

- Historical tests with realistic spread, commission, swap and slippage.
- Out-of-sample and walk-forward validation.
- Record trade count, expectancy, profit factor, max drawdown and exposure.
- No profitability claims based only on a short backtest.

### v1.2: Monitoring and trade management

- Multi-symbol monitoring.
- Improved trade lifecycle management.
- Local dashboard for connection status, signals, open trades, P/L, risk status, logs and safe controls.
- Optional notifications, alerts and reporting.
- Restart and connection recovery tests.

### v1.3: Optional AI analysis

- Provider-neutral AI adapter planning (for example NVIDIA NIM, OpenRouter, OpenAI, DeepSeek).
- AI can explain or summarize signals only.
- AI cannot bypass risk checks or directly authorize trades.
- Check current provider APIs, pricing and limits before implementation.

### v1.4: Packaging and operations

- Installer, VPS guide, health monitoring, recovery tests, release automation and operational security review.

### Python and MT5 coordination

- The Python baseline is a separate application; it must not be required to run the MQL5 EA.
- Avoid running two independent engines on the same account simultaneously without explicit coordination.

## Non-negotiable safety rules

- Never promise a guaranteed return or win rate.
- Keep demo-only execution in the current release.
- Do not add martingale, grid or averaging-down behavior by default.
- Never commit broker passwords, API keys or account credentials.
- Do not let AI override deterministic risk controls.
- Never bypass the demo-account guard.
- Verify all broker-specific execution assumptions on demo.
- Backtests must include realistic costs and out-of-sample validation.
- A successful compile or unit test suite is not proof of profitability or operational safety.

## Release acceptance checklist

- [ ] MetaEditor compiles the EA without errors.
- [ ] Signal-only mode behaves as documented.
- [ ] EA rejects a non-demo account.
- [ ] Demo execution remains disabled unless explicitly opted in.
- [ ] Volume sizing and stop distances are checked against broker contract data.
- [ ] Daily loss and position limits block new trades correctly.
- [ ] Python baseline installs cleanly on Windows with Python 3.11.
- [ ] Python dry-run sends no orders.
- [ ] Unit tests pass.
- [ ] Demo order, SL and TP verified in MT5.
- [ ] Extended demo forward testing completed and results documented.
