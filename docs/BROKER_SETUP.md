# Broker setup and symbol verification

The EA is designed to run on the chart symbol (`_Symbol`); it does not hard-code a broker or symbol name. Use the exact symbol displayed in your own MT5 terminal. Examples supplied by the user include RCG Markets `XAUUSD.cent` and Exness `XAUUSDm` / `BTCUSDm`; names and specifications can differ by server and account type.

## Before attaching the EA

For each broker, account, and symbol, open **Market Watch → Specification** and record:

- Exact symbol name and whether the market is currently open.
- Digits, point size, tick size, tick value, contract size, and profit/margin currency.
- Minimum, maximum, and step for volume.
- Stops level and freeze level.
- Typical and high-percentile spread during the intended trading hours.
- Trading sessions, commission, swap/funding, and execution/filling rules.
- Account mode: netting or hedging; leverage and margin requirements.

Do not infer these from another broker's similarly named symbol or from a web table. Recheck after a broker changes its contract specification.

## Inputs to review

- `SignalTimeframe`: the timeframe on which completed-bar signals are calculated; it need not match the chart timeframe.
- `RiskPercent`: risk target based on equity and estimated loss to the initial stop. Start with a small demo value; it is not a guarantee of maximum realized loss.
- `StopATRMultiplier`, `RewardRiskRatio`, `TrailStartATR`, `TrailDistanceATR`: strategy parameters requiring independent testing.
- `MaxSpreadPoints`: absolute spread ceiling in symbol points; zero disables this check.
- `MaxSpreadToATR`: spread ceiling as a fraction of ATR; zero disables this check. Set an appropriate ceiling only after observing the symbol's spread distribution.
- `MagicNumber`: use a distinct value for each EA instance/strategy.

The two spread checks are both active when their respective limits are nonzero. An overly tight threshold may prevent all trading; an overly loose one may admit costly entries. Measure in Strategy Tester and demo before deciding.

## Deployment checklist

1. Compile the source in MetaEditor and check for zero errors and warnings you understand.
2. Attach one instance to one symbol on a demo account; avoid duplicate instances on the same symbol.
3. Confirm account mode, Algo Trading permissions, symbol sessions, and EA input values.
4. Observe spread and Journal/Experts logs over multiple market conditions, including high volatility and market reopen.
5. Confirm the calculated volume and protective SL/TP are accepted and that the risk estimate is plausible for the broker's contract.
6. Do not copy a profile between brokers without rechecking all symbol and account specifications.

The JSON profile files are illustrative notes only. They are not verified broker recommendations, are not imported by the EA, and are not MT5 `.set` files.
