//+------------------------------------------------------------------+
//| Adaptive Multi-Asset MT5 EA                                      |
//| Experimental baseline; test thoroughly before use.              |
//+------------------------------------------------------------------+
#property strict
#property version   "1.0.0"
#property description "EMA/RSI entries with ATR stops and risk-based sizing. Experimental; no profit guarantee."

#include <Trade/Trade.mqh>

CTrade trade;

input group "Signal"
input ENUM_TIMEFRAMES SignalTimeframe = PERIOD_M15;
input int             MAPeriod = 21;
input int             RSIPeriod = 14;
input double          BuyRSIMin = 60.0;
input double          SellRSIMax = 40.0;
input int             TrendLookbackBars = 10;

input group "Risk and exits"
input double          RiskPercent = 0.50;
input int             ATRPeriod = 14;
input double          StopATRMultiplier = 2.0;
input double          RewardRiskRatio = 2.0;
input double          TrailStartATR = 1.5;
input double          TrailDistanceATR = 1.0;

input group "Execution filters"
input int             MaxSpreadPoints = 0; // 0 disables absolute cap
input double          MaxSpreadToATR = 0.15; // 0 disables ATR-relative cap
input ulong           MagicNumber = 7102;
input ulong           DeviationPoints = 30;

int maHandle = INVALID_HANDLE;
int rsiHandle = INVALID_HANDLE;
int atrHandle = INVALID_HANDLE;
datetime lastBarTime = 0;

//+------------------------------------------------------------------+
int OnInit()
{
   if(MAPeriod < 2 || RSIPeriod < 2 || ATRPeriod < 2 ||
      TrendLookbackBars < 1 || RiskPercent <= 0.0 ||
      BuyRSIMin < 0.0 || BuyRSIMin > 100.0 ||
      SellRSIMax < 0.0 || SellRSIMax > 100.0 ||
      StopATRMultiplier <= 0.0 || RewardRiskRatio <= 0.0 ||
      TrailStartATR < 0.0 || TrailDistanceATR <= 0.0 ||
      MaxSpreadPoints < 0 || MaxSpreadToATR < 0.0)
   {
      Print("Invalid EA input(s); review the input ranges.");
      return INIT_PARAMETERS_INCORRECT;
   }

   maHandle = iMA(_Symbol, SignalTimeframe, MAPeriod, 0, MODE_EMA, PRICE_CLOSE);
   rsiHandle = iRSI(_Symbol, SignalTimeframe, RSIPeriod, PRICE_CLOSE);
   atrHandle = iATR(_Symbol, SignalTimeframe, ATRPeriod);
   if(maHandle == INVALID_HANDLE || rsiHandle == INVALID_HANDLE || atrHandle == INVALID_HANDLE)
   {
      PrintFormat("Could not create indicator handles. error=%d", GetLastError());
      return INIT_FAILED;
   }

   trade.SetExpertMagicNumber(MagicNumber);
   trade.SetDeviationInPoints(DeviationPoints);
   trade.SetTypeFillingBySymbol(_Symbol);
   lastBarTime = iTime(_Symbol, SignalTimeframe, 0); // do not enter mid-bar on attach
   return INIT_SUCCEEDED;
}

//+------------------------------------------------------------------+
void OnDeinit(const int reason)
{
   if(maHandle != INVALID_HANDLE) IndicatorRelease(maHandle);
   if(rsiHandle != INVALID_HANDLE) IndicatorRelease(rsiHandle);
   if(atrHandle != INVALID_HANDLE) IndicatorRelease(atrHandle);
}

//+------------------------------------------------------------------+
void OnTick()
{
   ManageTrailingStop();

   datetime barTime = iTime(_Symbol, SignalTimeframe, 0);
   if(barTime == 0 || barTime == lastBarTime)
      return;
   lastBarTime = barTime;

   // Avoid opening or interfering with any existing position on this symbol.
   // This is intentionally conservative for both netting and hedging accounts.
   if(HasAnyPositionOnSymbol())
      return;

   int barsNeeded = TrendLookbackBars + 2;
   double ma[], rsi[], atr[];
   ArraySetAsSeries(ma, true);
   ArraySetAsSeries(rsi, true);
   ArraySetAsSeries(atr, true);

   if(CopyBuffer(maHandle, 0, 0, barsNeeded, ma) < barsNeeded ||
      CopyBuffer(rsiHandle, 0, 0, 2, rsi) < 2 ||
      CopyBuffer(atrHandle, 0, 0, 2, atr) < 2)
   {
      PrintFormat("Not enough indicator data. error=%d", GetLastError());
      return;
   }

   double close1 = iClose(_Symbol, SignalTimeframe, 1);
   double atr1 = atr[1];
   if(close1 <= 0.0 || atr1 <= 0.0)
      return;

   // Both current and lookback EMA values are from completed candles.
   bool upTrend = ma[1] > ma[TrendLookbackBars + 1];
   bool downTrend = ma[1] < ma[TrendLookbackBars + 1];
   bool buySignal = close1 > ma[1] && rsi[1] >= BuyRSIMin && upTrend;
   bool sellSignal = close1 < ma[1] && rsi[1] <= SellRSIMax && downTrend;

   if(!buySignal && !sellSignal)
      return;
   if(!SpreadIsAcceptable(atr1))
      return;

   if(buySignal)
      OpenTrade(ORDER_TYPE_BUY, atr1);
   else if(sellSignal)
      OpenTrade(ORDER_TYPE_SELL, atr1);
}

//+------------------------------------------------------------------+
bool HasAnyPositionOnSymbol()
{
   for(int i = PositionsTotal() - 1; i >= 0; --i)
   {
      ulong ticket = PositionGetTicket(i);
      if(ticket == 0)
         continue;
      if(PositionGetString(POSITION_SYMBOL) == _Symbol)
         return true;
   }
   return false;
}

//+------------------------------------------------------------------+
bool SpreadIsAcceptable(const double atrValue)
{
   MqlTick tick;
   if(!SymbolInfoTick(_Symbol, tick) || tick.ask <= 0.0 || tick.bid <= 0.0)
      return false;

   double spread = tick.ask - tick.bid;
   if(MaxSpreadPoints > 0 && spread > MaxSpreadPoints * _Point)
      return false;
   if(MaxSpreadToATR > 0.0 && spread > atrValue * MaxSpreadToATR)
      return false;
   return true;
}

//+------------------------------------------------------------------+
double RoundPriceToTick(const double price, const bool roundUp)
{
   double tickSize = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_SIZE);
   if(tickSize <= 0.0)
      tickSize = _Point;
   double units = price / tickSize;
   double rounded = (roundUp ? MathCeil(units - 1e-10) : MathFloor(units + 1e-10)) * tickSize;
   return NormalizeDouble(rounded, (int)SymbolInfoInteger(_Symbol, SYMBOL_DIGITS));
}

//+------------------------------------------------------------------+
void OpenTrade(const ENUM_ORDER_TYPE orderType, const double atrValue)
{
   MqlTick tick;
   if(!SymbolInfoTick(_Symbol, tick))
      return;

   double entry = (orderType == ORDER_TYPE_BUY ? tick.ask : tick.bid);
   double minDistance = (double)SymbolInfoInteger(_Symbol, SYMBOL_TRADE_STOPS_LEVEL) * _Point;
   double stopDistance = MathMax(atrValue * StopATRMultiplier, minDistance + _Point);
   double sl, tp;

   if(orderType == ORDER_TYPE_BUY)
   {
      sl = RoundPriceToTick(entry - stopDistance, false);
      tp = RoundPriceToTick(entry + stopDistance * RewardRiskRatio, true);
   }
   else
   {
      sl = RoundPriceToTick(entry + stopDistance, true);
      tp = RoundPriceToTick(entry - stopDistance * RewardRiskRatio, false);
   }

   double volume = CalculateRiskVolume(orderType, entry, sl);
   if(volume <= 0.0)
   {
      Print("Entry skipped: risk-sized volume is invalid or below broker minimum.");
      return;
   }

   bool sent = false;
   if(orderType == ORDER_TYPE_BUY)
      sent = trade.Buy(volume, _Symbol, 0.0, sl, tp, "AdaptiveMultiAssetEA");
   else
      sent = trade.Sell(volume, _Symbol, 0.0, sl, tp, "AdaptiveMultiAssetEA");

   if(!sent || (trade.ResultRetcode() != TRADE_RETCODE_DONE &&
                trade.ResultRetcode() != TRADE_RETCODE_PLACED &&
                trade.ResultRetcode() != TRADE_RETCODE_DONE_PARTIAL))
   {
      PrintFormat("Order failed: retcode=%u (%s), comment=%s",
                  trade.ResultRetcode(), trade.ResultRetcodeDescription(), trade.ResultComment());
   }
   else
   {
      PrintFormat("Order accepted: type=%s volume=%.8f requested_entry=%.*f SL=%.*f TP=%.*f",
                  orderType == ORDER_TYPE_BUY ? "BUY" : "SELL", volume,
                  (int)SymbolInfoInteger(_Symbol, SYMBOL_DIGITS), entry,
                  (int)SymbolInfoInteger(_Symbol, SYMBOL_DIGITS), sl,
                  (int)SymbolInfoInteger(_Symbol, SYMBOL_DIGITS), tp);
   }
}

//+------------------------------------------------------------------+
double CalculateRiskVolume(const ENUM_ORDER_TYPE orderType, const double entry, const double sl)
{
   double equity = AccountInfoDouble(ACCOUNT_EQUITY);
   double riskMoney = equity * RiskPercent / 100.0;
   if(equity <= 0.0 || riskMoney <= 0.0)
      return 0.0;

   double lossForOneLot = 0.0;
   if(!OrderCalcProfit(orderType, _Symbol, 1.0, entry, sl, lossForOneLot))
   {
      PrintFormat("OrderCalcProfit failed. error=%d", GetLastError());
      return 0.0;
   }
   lossForOneLot = MathAbs(lossForOneLot);
   if(lossForOneLot <= 0.0)
      return 0.0;

   double minVolume = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MIN);
   double maxVolume = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MAX);
   double step = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_STEP);
   if(minVolume <= 0.0 || maxVolume <= 0.0 || step <= 0.0)
      return 0.0;

   double rawVolume = MathMin(riskMoney / lossForOneLot, maxVolume);
   if(rawVolume < minVolume)
      return 0.0; // never round up to minimum and silently exceed requested risk

   double volume = MathFloor((rawVolume + 1e-10) / step) * step;
   int volumeDigits = 0;
   double stepProbe = step;
   while(volumeDigits < 8 && MathAbs(stepProbe - MathRound(stepProbe)) > 1e-8)
   {
      stepProbe *= 10.0;
      volumeDigits++;
   }
   volume = NormalizeDouble(volume, volumeDigits);
   if(volume < minVolume)
      return 0.0;

   double margin = 0.0;
   if(!OrderCalcMargin(orderType, _Symbol, volume, entry, margin) ||
      margin <= 0.0 || margin > AccountInfoDouble(ACCOUNT_MARGIN_FREE))
   {
      Print("Entry skipped: margin calculation failed or free margin is insufficient.");
      return 0.0;
   }
   return volume;
}

//+------------------------------------------------------------------+
void ManageTrailingStop()
{
   double atr[];
   ArraySetAsSeries(atr, true);
   if(CopyBuffer(atrHandle, 0, 0, 2, atr) < 2 || atr[1] <= 0.0)
      return;

   MqlTick tick;
   if(!SymbolInfoTick(_Symbol, tick))
      return;

   for(int i = PositionsTotal() - 1; i >= 0; --i)
   {
      ulong ticket = PositionGetTicket(i);
      if(ticket == 0 || PositionGetString(POSITION_SYMBOL) != _Symbol ||
         (ulong)PositionGetInteger(POSITION_MAGIC) != MagicNumber)
         continue;

      long type = PositionGetInteger(POSITION_TYPE);
      double openPrice = PositionGetDouble(POSITION_PRICE_OPEN);
      double currentSL = PositionGetDouble(POSITION_SL);
      double currentTP = PositionGetDouble(POSITION_TP);
      double minDistance = (double)SymbolInfoInteger(_Symbol, SYMBOL_TRADE_STOPS_LEVEL) * _Point;
      double startDistance = atr[1] * TrailStartATR;
      double trailDistance = MathMax(atr[1] * TrailDistanceATR, minDistance + _Point);
      double newSL = 0.0;
      bool shouldModify = false;

      if(type == POSITION_TYPE_BUY && tick.bid - openPrice >= startDistance)
      {
         newSL = RoundPriceToTick(tick.bid - trailDistance, false);
         shouldModify = (currentSL == 0.0 || newSL > currentSL + _Point);
         if(tick.bid - newSL < minDistance)
            shouldModify = false;
      }
      else if(type == POSITION_TYPE_SELL && openPrice - tick.ask >= startDistance)
      {
         newSL = RoundPriceToTick(tick.ask + trailDistance, true);
         shouldModify = (currentSL == 0.0 || newSL < currentSL - _Point);
         if(newSL - tick.ask < minDistance)
            shouldModify = false;
      }

      if(shouldModify && !trade.PositionModify(ticket, newSL, currentTP))
         PrintFormat("Trailing stop update failed for ticket %I64u: %u (%s)",
                     ticket, trade.ResultRetcode(), trade.ResultRetcodeDescription());
   }
}
//+------------------------------------------------------------------+
