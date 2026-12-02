# Backtesting procedure

Backtests can help identify implementation defects and characterize historical behavior; they cannot establish future profitability. The original reported win rate is not independently verified here. Evaluate expectancy, drawdown, tail losses, and costs as well as win rate.

## Reproducible test plan

1. Compile `Experts/AdaptiveMultiAssetEA.mq5` in the current MetaEditor build and save the compiler output with the test notes.
2. Test each exact broker symbol separately: RCG Markets `XAUUSD.cent`; Exness `XAUUSDm`; Exness `BTCUSDm`. These are user-provided names and may vary by server.
3. Use the broker's own tick history where possible and **Every tick based on real ticks** if supported. Include realistic variable spread, commission, swaps/funding, and execution assumptions.
4. Test a broad period that includes trends, ranges, high-volatility events, and quiet markets. Record missing data and modeling limitations.
5. Keep an untouched out-of-sample period. Do not repeatedly tune parameters against that holdout.
6. Run sensitivity checks around settings rather than selecting one best historical combination. Include stressed spreads/slippage and different start/end dates.
7. Compare with a no-trade baseline and, if useful, a simple benchmark. Check that results do not depend on one unusually profitable trade or a single regime.
8. Forward-test the selected configuration on demo for a meaningful period before considering any live deployment.

## Record for every run

- MT5 build, EA source revision/commit, broker/server, account type, exact symbol and specification.
- Date range, timeframe, modeling mode, deposit/currency, leverage, inputs, spread, commissions, swaps, and slippage assumptions.
- Net profit, profit factor, expected payoff, trade count, average win/loss, maximum balance/equity drawdown, largest loss, consecutive losses, and exposure.
- Tester report file and any warnings, invalid stops, rejected orders, or data gaps.

A high win rate can still lose money if average losses and transaction costs outweigh average wins. Historical results are not a promise or forecast. Do not publish a result without the full test context and limitations.
