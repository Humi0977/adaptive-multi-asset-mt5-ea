# Contributing

Thanks for helping improve this experimental EA. Changes should prioritize correctness, risk controls, transparent testing, and clear documentation rather than claims of higher returns.

## Before opening a pull request

- Explain the behavior change and any limitations.
- Include reproducible steps and the MT5/MetaEditor build used.
- For trading or execution changes, describe the account mode and symbol specifications used (digits, tick size/value, volume limits, stops/freeze levels, spread, and costs).
- Include Strategy Tester evidence only with complete settings, date range, data/modeling mode, costs, drawdown, and limitations. Do not present backtests as guarantees.
- Update `TESTING.md`, docs, and `CHANGELOG.md` where appropriate.
- Never include credentials, account IDs, or private trading data.

## Scope

Do not add unverified broker-specific settings as defaults. Keep example profiles clearly marked illustrative. Avoid strategies that bypass broker rules, risk disclosures, or user consent. All contributors are responsible for reviewing the applicable license and local rules.
