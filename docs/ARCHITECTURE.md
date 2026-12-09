# Jamal v1.0 Architecture

The application loads local YAML, initializes a local MT5 terminal, verifies that the connected account is DEMO, stores a UTC-day equity baseline, reads closed-candle rates for configured symbols, calculates EMA/RSI/ATR, evaluates the sample signal, and either logs it (dry-run) or applies guards before a demo order.

## Modules
- config.py: YAML loading and validation.
- indicators.py: pure indicator and signal functions.
- risk.py: position-size estimate and daily-loss calculation.
- mt5_adapter.py: MT5 connection, rates, positions and order submission.
- engine.py: orchestration, guard checks and logging.
- __main__.py: CLI.

## Trust boundary
The strategy does not send orders directly. Execution is owned by the engine and broker adapter. The AI integration is not implemented and has no authority in the order path.

## Current limitations
Single local process, local JSON risk state, no distributed coordination, no GUI, cloud service, backtester, notifications, AI integration, MQL5 EA or live execution. Broker filling rules may require adapter-specific changes.
