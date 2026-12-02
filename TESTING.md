# Testing checklist

## Source and runtime

- [ ] Compile in MetaEditor and record MT5/MetaEditor build and compiler output.
- [ ] Verify indicator buffers use closed bars for entries and handle insufficient history.
- [ ] Check invalid input handling and indicator handle cleanup.
- [ ] Confirm tick-size price rounding, volume-step rounding, stop-distance handling, and minimum-lot skip behavior for each symbol.
- [ ] Confirm spread filters behave as expected when absolute and ATR-relative limits are enabled/disabled.
- [ ] Verify OrderCalcProfit/OrderCalcMargin behavior with the broker's symbol contract and account currency.
- [ ] Review Journal/Experts output for rejected orders, invalid stops, insufficient margin, and indicator-data failures.

## Position management

- [ ] Test no-position entry, existing manual position, existing other-EA position, EA-owned position, and close/reopen behavior.
- [ ] Test on both netting and hedging account modes if supported.
- [ ] Confirm trailing stop only modifies a position with this EA's magic number and never loosens its stop.
- [ ] Test market closed, widened spread, gap, and stop/freeze-level conditions.
- [ ] Verify no duplicate entries occur within a bar and attaching mid-bar does not trigger an unintended immediate entry.

## Strategy validation

- [ ] Backtest XAUUSD.cent, XAUUSDm, and BTCUSDm independently with the actual broker's data and costs.
- [ ] Keep an out-of-sample period and perform parameter sensitivity and stressed-cost tests.
- [ ] Demo forward-test across different market regimes.
- [ ] Review drawdown and tail losses, not only win rate or net profit.

This checklist is not a certification of safety or profitability. Passing it does not make live trading risk-free.
