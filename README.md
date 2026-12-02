# Adaptive Multi-Asset MT5 EA

A configurable MetaTrader 5 Expert Advisor starter for research and testing on broker-specific symbols, including XAUUSD and BTCUSD variants. The initial implementation uses closed-bar EMA/RSI signals, ATR-derived protective levels, spread filters, risk-based volume sizing, and magic-number-aware position management.

> **Risk warning:** This software is experimental, provided as-is, and is not investment advice. It has not been compiled or independently validated in MetaTrader 5, and it makes no claim of profitability. Automated trading can lose some or all of your capital. Test with your broker's specifications in Strategy Tester and on demo before considering live use.

## Repository contents

- `Experts/AdaptiveMultiAssetEA.mq5` — initial single-file EA implementation.
- `config/` — illustrative, non-importable starting profiles for the named broker symbols.
- `docs/` — installation, broker setup, backtesting, testing checklist, and risk disclosure.
- `CONTRIBUTING.md`, `SECURITY.md`, and `CHANGELOG.md` — project contribution and maintenance guidance.

## Strategy outline

The EA evaluates a signal once per new bar on the chart's selected timeframe. It compares the last completed candle with an EMA, applies an RSI threshold, and checks EMA direction over a configurable lookback. ATR from the last completed candle determines initial stop distance and trailing behavior. It skips entries when the spread exceeds configured limits, when a position already exists on the symbol, or when the calculated volume would be below the broker's minimum lot for the requested risk.

This is a baseline implementation, not a proven trading system. The EMA/RSI/ATR parameters and profiles are examples only. Broker symbol suffixes and contract specifications vary; attach the EA to the exact symbol in Market Watch and verify every setting.

## Installation

1. Open MetaTrader 5 and choose **File → Open Data Folder**.
2. Copy `Experts/AdaptiveMultiAssetEA.mq5` into `MQL5/Experts/`.
3. Open it in MetaEditor, compile, and resolve any compiler or broker-specific issues before testing.
4. In MT5, refresh **Navigator → Expert Advisors**, then attach the EA to the exact symbol and timeframe you intend to test (for example `XAUUSD.cent`, `XAUUSDm`, or `BTCUSDm`).
5. Enable algorithmic trading only on a demo account for initial tests. Confirm the smiley/Algo Trading state, symbol, timeframe, inputs, and Journal/Experts logs.

The `config/*.json` files are documentation examples, not MT5 `.set` files. They are not loaded by the EA.

## Risk and symbol configuration

The EA uses account equity and `OrderCalcProfit()` to estimate the loss for one lot between the proposed entry and stop, then rounds volume down to the broker's volume step. If the risk-sized volume is below minimum volume, the EA skips the trade instead of increasing risk to force a minimum lot. This estimate does not guarantee the final loss: gaps, slippage, commissions, swaps, execution differences, and currency conversion can affect results.

- `RiskPercent` is a per-trade risk target, not a guarantee or account-level drawdown limit.
- `MaxSpreadPoints` is an absolute cap in the symbol's points; set to `0` to disable it. `MaxSpreadToATR` optionally filters spread relative to ATR.
- Stops use ATR, not a universal point distance. They are widened to respect the broker's minimum stop distance where necessary.
- Tick size, digits, contract size, volume minimum/step, trading hours, stop/freeze levels, and execution rules are broker-specific. Verify them in MT5's **Specification** window and with demo tests.
- Avoid running multiple strategies on the same symbol/account until you understand netting/hedging behavior. This EA refuses new entries if any position already exists on the symbol and only trails a position whose magic number matches.

See [Broker setup](docs/BROKER_SETUP.md), [Backtesting](docs/BACKTESTING.md), and [Risk disclosure](docs/RISK_DISCLOSURE.md).

## Known limitations

- No MT5 compiler is available in this repository workflow; the source has not yet been compiled in MetaEditor.
- No broker tick data, symbol specifications, verified `.set` files, or backtest results are included.
- The EA has no portfolio-wide exposure control, news/calendar filter, session filter, or daily loss limit.
- Position and order behavior can differ by account mode and broker. Review the source and verify on demo before live use.

Please report reproducible bugs with the MT5 build, broker/server, exact symbol specification, account mode (netting/hedging), inputs, and relevant Journal/Experts messages. Never include account credentials or personal data.
