# Jamal Project Agenda

**Current release:** v1.0 native MT5 Expert Advisor  
**Active platform:** MetaTrader 5 desktop  
**Implementation language:** MQL5  
**Active development branch:** main  
**Python:** Future separate implementation only; not part of the current MT5 EA.

## Platform decision

- [x] v1 runs natively inside MetaTrader 5 as an Expert Advisor.
- [x] MQL5 is the current implementation language.
- [x] No Python runtime is required for v1.
- [ ] A separate Python version may be planned after the MT5 version is validated.
- [x] Current source of truth is the main branch.

## Current v1 scope

- Native MT5 EA attached to a chart.
- EMA crossover with RSI confirmation.
- ATR-based stop loss and take profit.
- Risk-based volume calculation.
- Demo-account-only execution guard.
- Execution disabled by default until the user explicitly enables the EA input.
- Spread, open-position and daily equity-loss guards.
- On-chart status panel.
- Broker-specific settings verified through MT5 demo testing.

## Initial instruments

- EURUSD
- XAUUSD
- US30
- XAGUSD

Future candidates: GBPUSD and USDJPY.

Broker symbol names can contain suffixes or prefixes. Verify exact names, contract specifications, tick values, volume steps, stop levels and trading sessions in the target MT5 terminal. The v1 EA runs on the chart symbol; attach it to each symbol/timeframe separately.

## Release phases

### v1.0: Native MT5 baseline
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

### v1.1: Strategy validation
- Historical tests with realistic spread, commission and slippage.
- Out-of-sample and walk-forward validation.
- Record trade count, expectancy, profit factor, max drawdown and exposure.
- No profitability claims based only on a short backtest.

### v1.2: Monitoring and trade management
- Multi-symbol monitoring.
- Improved trade lifecycle management.
- Alerts and reporting.
- Restart and connection recovery tests.

### v1.3: Optional AI analysis
- Provider-neutral AI adapter planning.
- AI can explain or summarize signals only.
- AI cannot bypass risk checks or directly authorize trades.
- Check current provider APIs, pricing and limits before implementation.

### Future separate Python version
- Python implementation may be built later as a separate application.
- It must not be required to run the MQL5 EA.
- Avoid two independent engines trading the same account simultaneously without explicit coordination.

## Non-negotiable safety rules

- Never promise a guaranteed return or win rate.
- Keep demo-only execution in the current release.
- Do not add martingale, grid or averaging-down behavior by default.
- Never commit broker passwords, API keys or account credentials.
- Do not let AI override deterministic risk controls.
- Verify all broker-specific execution assumptions on demo.
- A successful compile is not proof of profitability or operational safety.

## Release acceptance checklist

- [ ] MetaEditor compiles the EA without errors.
- [ ] Signal-only mode behaves as documented.
- [ ] EA rejects a non-demo account.
- [ ] Demo execution remains disabled unless explicitly opted in.
- [ ] Volume sizing and stop distances are checked against broker contract data.
- [ ] Daily loss and position limits block new trades correctly.
- [ ] Demo forward testing completed and results documented.
