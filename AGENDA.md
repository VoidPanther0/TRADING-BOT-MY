# Jamal Project Agenda

**Project:** Jamal Trading Bot  
**Current stage:** Phase 1, product definition and foundation  
**Execution status:** No trading engine has been implemented yet.

## 1. Project objective

Create a configurable algorithmic trading system with MetaTrader 5 as the primary trading platform and a Python integration path. The system must prioritize controlled execution, measurable risk, testability, and transparent logs over claims of high returns.

## 2. Scope decisions

### Platforms

- **Primary:** MetaTrader 5 Expert Advisor using MQL5.
- **Additional:** Python integration for research, automation, monitoring, and optional MT5 execution through the MT5 terminal.
- Avoid two independent engines issuing orders to the same account without an explicit coordination layer.

### Initial instruments

- EURUSD
- XAUUSD
- US30
- XAGUSD

### Later candidates

- GBPUSD
- USDJPY

Instrument names, contract sizes, tick values, trading sessions, and minimum volumes must be read from or verified against the broker. The configured symbol may need a broker-specific suffix or prefix.

### AI integration

Potential providers include NVIDIA NIM, OpenRouter, OpenAI, and DeepSeek. Provider availability, free tiers, rate limits, and pricing can change.

AI is an optional analysis component. Strategy rules, order validation, and risk enforcement must remain deterministic and work without an AI provider.

## 3. Phase plan

### Phase 1: Documentation and product foundation

- [x] Choose project name: Jamal.
- [x] Record initial platform direction.
- [x] Record initial and future instrument candidates.
- [x] Define optional, provider-agnostic AI integration.
- [x] Draft public repository documentation and usage terms.
- [ ] Approve strategy requirements.
- [ ] Approve risk policy.
- [ ] Decide supported broker and account types.
- [ ] Decide whether the first release is MT5-only or includes Python execution.

**Exit criteria:** Requirements, risk limits, supported environments, and license terms are approved. No live-trading code is required for this phase.

### Phase 2: Architecture and technical design

- Define modules and interfaces.
- Define market-data and broker adapters.
- Define strategy signal format.
- Define risk checks and order lifecycle.
- Define configuration schema and secret handling.
- Define logging, monitoring, and emergency stop behavior.

**Exit criteria:** Architecture and interface specifications reviewed before implementation.

### Phase 3: Core engine

- Implement market-data access.
- Implement deterministic strategy modules.
- Implement position sizing and pre-trade risk checks.
- Implement order execution and position management.
- Add structured logs and failure handling.

**Exit criteria:** Unit and integration tests pass in a controlled test environment.

### Phase 4: Research and validation

- Build or select a reproducible backtesting process.
- Use realistic spread, commission, swap, slippage, and execution assumptions.
- Separate in-sample and out-of-sample data.
- Perform walk-forward validation.
- Test multiple market regimes and parameter sensitivity.
- Record drawdown, expectancy, profit factor, exposure, and trade count.

**Exit criteria:** Results are reproducible and documented. A high historical return alone is not sufficient.

### Phase 5: Demo forward testing

- Run on a demo account.
- Monitor order rejections, disconnects, latency, and differences from backtest assumptions.
- Test restart recovery and kill switch.
- Review logs and risk-limit enforcement.

**Exit criteria:** Extended demo operation meets pre-agreed reliability and risk criteria.

### Phase 6: Release readiness

- Review code and dependency security.
- Review license and documentation.
- Provide safe example configuration.
- Keep live mode disabled by default.
- Publish release notes and known limitations.

**Exit criteria:** Release is explicitly approved. Live trading is never enabled automatically by an update.

## 4. Decisions still required

1. Which broker and account type will be supported first?
2. Which strategy or strategy family is intended? Do not code a strategy before its rules are written down.
3. Which chart timeframes and trading sessions are in scope?
4. What are the maximum risk per trade, daily loss, total drawdown, and open exposure?
5. Should the first executable release be an MT5 EA, a Python application, or an MT5 EA with Python research tools?
6. Should public users be allowed to use the software only personally, or also commercially under a separate permission?

## 5. Definition of done

A phase is complete only when its stated deliverables exist, tests or review evidence are available where applicable, and unresolved risks are recorded. A feature is not complete merely because code was generated.

## 6. Project rules

- Never claim guaranteed returns or a guaranteed win rate.
- Never use live credentials in source control, screenshots, logs, or issue reports.
- Never enable live trading by default.
- Never let AI bypass risk controls.
- Keep strategy and risk rules reviewable.
- Document broker-specific assumptions.
- Prefer small, testable changes over a large unverified implementation.
