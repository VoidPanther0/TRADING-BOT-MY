# Jamal Cloud and Provider Configuration Template

This document defines a safe starting point for future cloud, API-provider, and local configuration. It does not mean Jamal currently has a cloud backend or a deployed trading service.

## 1. Deployment principle

The MT5 terminal and its broker connection are normally run on a supported desktop or VPS environment. Do not assume a generic serverless function can host an MT5 terminal or execute trades directly.

A future cloud service may handle non-execution tasks such as:

- User preferences and configuration metadata.
- Notifications and monitoring.
- Trade and system event summaries.
- License or account entitlement checks, if implemented.
- AI-provider routing, subject to strict secret handling.

The trading process should continue to enforce risk locally, even if cloud services or AI providers become unavailable.

## 2. Environment variable template

Create a local `.env` file from this template only when the relevant component is implemented. Keep the real `.env` file out of Git.

```dotenv
# Application
JAMAL_ENV=development
JAMAL_LOG_LEVEL=INFO

# Trading safety
JAMAL_TRADING_MODE=demo
JAMAL_LIVE_TRADING_ENABLED=false

# MT5 connection
MT5_LOGIN=
MT5_PASSWORD=
MT5_SERVER=
MT5_TERMINAL_PATH=

# AI provider selection
AI_ENABLED=false
AI_PROVIDER=
AI_MODEL=
AI_API_KEY=
AI_BASE_URL=

# Optional cloud service
CLOUD_ENABLED=false
CLOUD_API_BASE_URL=
CLOUD_API_KEY=

# Optional database
DATABASE_URL=
```

Do not fill these fields with real credentials in a committed example file. Never use a real trading account password as a cloud API key.

## 3. Provider-neutral AI configuration example

This is a conceptual YAML template, not an implemented application schema. Adapt it only after the provider adapter interface is finalized.

```yaml
ai:
  enabled: false
  provider: ""
  model: ""
  timeout_seconds: 20
  max_retries: 1
  fallback_provider: ""
  providers:
    nvidia:
      enabled: false
      api_key_env: NVIDIA_API_KEY
      base_url: ""
      model: ""
    openrouter:
      enabled: false
      api_key_env: OPENROUTER_API_KEY
      base_url: ""
      model: ""
    openai:
      enabled: false
      api_key_env: OPENAI_API_KEY
      base_url: ""
      model: ""
    deepseek:
      enabled: false
      api_key_env: DEEPSEEK_API_KEY
      base_url: ""
      model: ""
```

Provider endpoints, model identifiers, free-tier limits, and terms must be checked against the provider's current official documentation before implementation. Do not assume a provider offers permanent free access.

## 4. Example instrument configuration

Broker symbol names and trading specifications vary. Verify the actual symbols in the target MT5 terminal.

```yaml
instruments:
  - symbol: EURUSD
    enabled: true
  - symbol: XAUUSD
    enabled: true
  - symbol: US30
    enabled: true
  - symbol: XAGUSD
    enabled: true

future_candidates:
  - GBPUSD
  - USDJPY
```

Do not assume these symbols share the same contract size, tick value, margin, trading hours, or minimum volume.

## 5. Secret management

- Commit only placeholder values, never real API keys or passwords.
- Add `.env`, local credential files, terminal data, account exports, and private logs to `.gitignore`.
- Use environment variables or a proper secret manager for deployed services.
- Restrict secret access to the smallest set of processes and people.
- Rotate any key that is accidentally exposed.
- Redact secrets from logs, exception traces, screenshots, and support bundles.
- Never send broker passwords or account credentials to an AI provider.
- Do not store secrets in frontend code or public configuration files.

## 6. Cloud deployment checklist

Before enabling a cloud component:

- [ ] Identify exactly what runs locally and what runs in the cloud.
- [ ] Define authentication and authorization.
- [ ] Use TLS for network traffic.
- [ ] Define secret storage and rotation.
- [ ] Define database access controls and backups.
- [ ] Add request validation, rate limits, and audit logs.
- [ ] Ensure cloud outages cannot disable local risk limits.
- [ ] Ensure cloud or AI responses cannot directly bypass order validation.
- [ ] Document data retention and deletion behavior.
- [ ] Test recovery after network loss and service restart.

## 7. Live trading guard

Live trading must require explicit operator action and a separate configuration path. A safe default is:

```dotenv
JAMAL_TRADING_MODE=demo
JAMAL_LIVE_TRADING_ENABLED=false
```

The implementation must reject live orders unless all required safety checks pass. A cloud setting or AI response must never silently turn live trading on.

## 8. Configuration status

All examples in this document are planning templates. They are not evidence that cloud deployment, provider routing, MT5 connectivity, or secret management has already been implemented.
