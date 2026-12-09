# Jamal Trading Bot

**Jamal** is a planned, configurable algorithmic trading project focused on MetaTrader 5 and Python. The repository is currently in its documentation and planning phase. No live-trading strategy or profitability claim is being made.

> **Risk warning:** Automated trading can lose some or all of the capital allocated to it. Jamal is experimental software, not investment advice. Never connect an untested build to a live account.

## Project status

- [x] Project identity and initial scope documented
- [x] Initial instrument list defined
- [ ] Requirements and strategy rules approved
- [ ] Architecture and interfaces implemented
- [ ] Historical backtesting and validation
- [ ] Demo-account forward testing
- [ ] Security and operational review
- [ ] Optional live deployment, only after explicit user configuration

See [AGENDA.md](AGENDA.md) for the work plan and [CLOUD_TEMPLATE.md](CLOUD_TEMPLATE.md) for configuration examples.

## Goals

1. Build a maintainable trading system with clear separation between strategy, execution, risk controls, data, and reporting.
2. Support MetaTrader 5 as the primary execution environment.
3. Provide a Python integration path for research, automation, and users who prefer Python.
4. Make AI-assisted analysis optional. Core order and risk logic must not depend on an AI API being available.
5. Make symbols, timeframes, risk limits, and provider settings configurable rather than hard-coded.
6. Validate every strategy using realistic costs and out-of-sample testing before considering live use.

## Initial instruments

Broker symbol names can differ. Configure the exact names exposed by the connected broker.

| Instrument | Initial status |
|---|---|
| EURUSD | Planned initial instrument |
| XAUUSD (Gold) | Planned initial instrument |
| US30 | Planned initial instrument |
| XAGUSD (Silver) | Planned initial instrument |
| GBPUSD | Future candidate |
| USDJPY | Future candidate |

Do not assume every broker uses these exact ticker names or offers every instrument.

## Planned platform options

### MetaTrader 5

The primary route is an MT5 Expert Advisor written in MQL5, with explicit controls for order placement, position management, and risk limits.

### Python

A Python integration can use the official MetaTrader 5 Python package to communicate with a locally installed MT5 terminal on supported Windows environments. Python is also suitable for research, data processing, backtesting, and monitoring.

These are two interfaces to plan for, not a promise that two independent execution engines will be maintained. The architecture should avoid conflicting orders from multiple engines.

## Optional AI providers

The design may support provider adapters for services such as NVIDIA NIM, OpenRouter, OpenAI, and DeepSeek, depending on their current API availability, pricing, and terms.

- AI must be optional and replaceable.
- API keys must remain private and must never be committed.
- AI output must not bypass deterministic risk checks.
- An AI response must never directly authorize an order without strategy validation and risk validation.
- The bot must fail safely when a provider is unavailable, rate-limited, or returns invalid output.

## Non-negotiable safety principles

- Demo mode by default.
- Live trading disabled unless explicitly enabled by the operator.
- Maximum risk per trade, maximum daily loss, maximum drawdown, and maximum open exposure must be configurable.
- Include spread, commission, swap, slippage, and execution failures in testing.
- Provide a kill switch and a way to close or disable automated activity.
- Log decisions, signals, orders, errors, and configuration changes without logging secrets.
- No martingale, grid, or averaging-down behavior unless separately specified, tested, and explicitly enabled.

## Development approach

1. Define requirements and risk policy.
2. Design interfaces and configuration.
3. Implement market-data and execution adapters.
4. Build deterministic strategy and risk modules.
5. Add historical backtesting.
6. Run out-of-sample and walk-forward validation.
7. Run extended demo forward tests.
8. Review security, failure handling, and operational readiness.

## Repository structure (planned)

```text
JAMAL/
├── README.md
├── AGENDA.md
├── CLOUD_TEMPLATE.md
├── LICENSE
├── docs/
│   ├── ARCHITECTURE.md
│   ├── STRATEGY_SPEC.md
│   └── RISK_POLICY.md
├── mt5/
├── python/
├── config/
└── tests/
```

Directories and implementation files will be added when their requirements are agreed. Avoid generating placeholder code that is not usable.

## License and usage

This repository is published under the custom terms in [LICENSE](LICENSE). It is source-available, not an OSI-approved open-source project. Read the license before copying, modifying, redistributing, or using the software commercially.

## Disclaimer

Jamal is provided for software development, research, and testing. It does not provide financial, investment, or trading advice. Past performance does not guarantee future results. The project authors make no promise of profit, win rate, or capital preservation. You are responsible for broker compliance, local laws, account settings, and every trade executed through your account.
