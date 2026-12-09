//+------------------------------------------------------------------+
//| EURUSD_M5_BulkBot.mq5                                            |
//| Separate demo-first EA: EMA trend + RSI confirmation             |
//| Each position has an individual cash loss/profit exit.           |
//+------------------------------------------------------------------+
#property strict
#property version   "1.10"
#property description "EURUSD M5 bulk-entry EA. Demo account only."

#include <Trade/Trade.mqh>

CTrade trade;

// Trading controls
input bool   InpEnableTrading       = true;      // Auto-entry enabled, demo account restriction remains mandatory
input double InpLots                = 0.01;
input int    InpMaxSimultaneous     = 6;
input double InpLossPerTradeUSD     = 0.10;
input double InpProfitPerTradeUSD   = 0.50;
input ulong  InpMagic               = 9122609;
input int    InpMaxSpreadPoints     = 25;
input int    InpDeviationPoints     = 10;

// Fast entry strategy: M1 EMA trend with RSI confirmation; EA stays attached to EURUSD M5
input int    InpFastEMA             = 5;
input int    InpSlowEMA             = 13;
input int    InpRSIPeriod           = 14;
input double InpBuyRSIMin           = 52.0;
input double InpSellRSIMax          = 48.0;

int fastEmaHandle = INVALID_HANDLE;
int slowEmaHandle = INVALID_HANDLE;
int rsiHandle     = INVALID_HANDLE;
datetime lastSignalBar = 0;

bool IsCorrectEnvironment()
{
   if(_Symbol != "EURUSD")
   {
      Print("This EA is restricted to EURUSD. Current chart: ", _Symbol);
      return false;
   }
   if(_Period != PERIOD_M5)
   {
      Print("Attach this EA to an EURUSD M5 chart only. Signals are evaluated on M1.");
      return false;
   }
   if(!InpEnableTrading)
   {
      return false;
   }
   if((ENUM_ACCOUNT_TRADE_MODE)AccountInfoInteger(ACCOUNT_TRADE_MODE) != ACCOUNT_TRADE_MODE_DEMO)
   {
      Print("Safety block: this EA only permits demo accounts.");
      return false;
   }
   if((ENUM_ACCOUNT_MARGIN_MODE)AccountInfoInteger(ACCOUNT_MARGIN_MODE) != ACCOUNT_MARGIN_MODE_RETAIL_HEDGING)
   {
      Print("Safety block: six separate positions require an MT5 hedging account. Netting accounts are not supported.");
      return false;
   }
   return true;
}

int CountOurPositions()
{
   int count = 0;
   for(int i = PositionsTotal() - 1; i >= 0; --i)
   {
      ulong ticket = PositionGetTicket(i);
      if(ticket == 0 || !PositionSelectByTicket(ticket))
         continue;
      if(PositionGetString(POSITION_SYMBOL) == _Symbol &&
         (ulong)PositionGetInteger(POSITION_MAGIC) == InpMagic)
         count++;
   }
   return count;
}

bool CashStops(const ENUM_ORDER_TYPE orderType, const double volume,
               const double referencePrice, double &sl, double &tp)
{
   double tickSize = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_SIZE);
   double tickValueLoss = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_VALUE_LOSS);
   double tickValueProfit = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_VALUE_PROFIT);
   int digits = (int)SymbolInfoInteger(_Symbol, SYMBOL_DIGITS);

   if(tickSize <= 0.0 || tickValueLoss <= 0.0 || tickValueProfit <= 0.0 || volume <= 0.0)
      return false;

   double lossDistance = (InpLossPerTradeUSD / (tickValueLoss * volume)) * tickSize;
   double profitDistance = (InpProfitPerTradeUSD / (tickValueProfit * volume)) * tickSize;

   long stopsLevel = SymbolInfoInteger(_Symbol, SYMBOL_TRADE_STOPS_LEVEL);
   double minDistance = (double)stopsLevel * _Point;
   if(lossDistance < minDistance || profitDistance < minDistance)
   {
      Print("Cash exits are closer than broker minimum stop distance. No order sent. ",
            "Loss distance=", lossDistance, ", profit distance=", profitDistance,
            ", broker minimum=", minDistance);
      return false;
   }

   if(orderType == ORDER_TYPE_BUY)
   {
      sl = NormalizeDouble(referencePrice - lossDistance, digits);
      tp = NormalizeDouble(referencePrice + profitDistance, digits);
   }
   else
   {
      sl = NormalizeDouble(referencePrice + lossDistance, digits);
      tp = NormalizeDouble(referencePrice - profitDistance, digits);
   }
   return true;
}

void ManageCashExits()
{
   for(int i = PositionsTotal() - 1; i >= 0; --i)
   {
      ulong ticket = PositionGetTicket(i);
      if(ticket == 0 || !PositionSelectByTicket(ticket))
         continue;

      if(PositionGetString(POSITION_SYMBOL) != _Symbol ||
         (ulong)PositionGetInteger(POSITION_MAGIC) != InpMagic)
         continue;

      // MT5 position profit and swap are floating values. Entry commission
      // may not be reflected here, so the final account result can differ.
      double netFloating = PositionGetDouble(POSITION_PROFIT) +
                           PositionGetDouble(POSITION_SWAP);

      if(netFloating <= -InpLossPerTradeUSD || netFloating >= InpProfitPerTradeUSD)
      {
         if(!trade.PositionClose(ticket))
            Print("Close failed for ticket ", ticket, ". Retcode: ",
                  trade.ResultRetcode(), " ", trade.ResultRetcodeDescription());
      }
   }
}

bool ReadSignal(bool &buySignal, bool &sellSignal, datetime &barTime)
{
   buySignal = false;
   sellSignal = false;

   MqlRates rates[];
   double fast[], slow[], rsi[];

   ArraySetAsSeries(rates, true);
   ArraySetAsSeries(fast, true);
   ArraySetAsSeries(slow, true);
   ArraySetAsSeries(rsi, true);

   if(CopyRates(_Symbol, PERIOD_M1, 0, 3, rates) != 3 ||
      CopyBuffer(fastEmaHandle, 0, 0, 3, fast) != 3 ||
      CopyBuffer(slowEmaHandle, 0, 0, 3, slow) != 3 ||
      CopyBuffer(rsiHandle, 0, 0, 3, rsi) != 3)
      return false;

   // Use the last fully closed M1 candle (index 1) for faster signals.
   barTime = rates[1].time;
   buySignal  = (fast[1] > slow[1] && rsi[1] >= InpBuyRSIMin);
   sellSignal = (fast[1] < slow[1] && rsi[1] <= InpSellRSIMax);
   return true;
}

void OpenSignalBatch(const bool isBuy)
{
   int existing = CountOurPositions();
   int slots = InpMaxSimultaneous - existing;
   if(slots <= 0)
      return;

   double ask = SymbolInfoDouble(_Symbol, SYMBOL_ASK);
   double bid = SymbolInfoDouble(_Symbol, SYMBOL_BID);
   double spreadPoints = (ask - bid) / _Point;
   if(spreadPoints > InpMaxSpreadPoints)
   {
      Print("Spread filter blocked entry: ", spreadPoints, " points.");
      return;
   }

   double volume = InpLots;
   double minLot = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MIN);
   double maxLot = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MAX);
   double stepLot = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_STEP);
   if(volume < minLot || volume > maxLot || stepLot <= 0.0 ||
      MathAbs(volume / stepLot - MathRound(volume / stepLot)) > 0.000001)
   {
      Print("Configured lot size is invalid for this broker: ", volume);
      return;
   }

   ENUM_ORDER_TYPE orderType = isBuy ? ORDER_TYPE_BUY : ORDER_TYPE_SELL;
   double referencePrice = isBuy ? ask : bid;
   double sl = 0.0, tp = 0.0;
   if(!CashStops(orderType, volume, referencePrice, sl, tp))
      return;

   for(int n = 0; n < slots; ++n)
   {
      bool sent = false;
      if(isBuy)
         sent = trade.Buy(volume, _Symbol, 0.0, sl, tp, "EURUSD M5 BulkBot BUY");
      else
         sent = trade.Sell(volume, _Symbol, 0.0, sl, tp, "EURUSD M5 BulkBot SELL");

      if(!sent)
      {
         Print("Entry ", n + 1, " failed. Retcode: ",
               trade.ResultRetcode(), " ", trade.ResultRetcodeDescription());
         break;
      }
   }
}

int OnInit()
{
   if(_Symbol != "EURUSD" || _Period != PERIOD_M5)
   {
      Print("Attach EURUSD_M5_BulkBot to an EURUSD M5 chart. Fast signals use M1 data.");
      return INIT_FAILED;
   }

   if(InpMaxSimultaneous < 1 || InpMaxSimultaneous > 6 ||
      InpLots <= 0.0 || InpLossPerTradeUSD <= 0.0 ||
      InpProfitPerTradeUSD <= 0.0 ||
      InpFastEMA <= 0 || InpSlowEMA <= InpFastEMA ||
      InpRSIPeriod <= 0)
   {
      Print("Invalid input settings.");
      return INIT_PARAMETERS_INCORRECT;
   }

   fastEmaHandle = iMA(_Symbol, PERIOD_M1, InpFastEMA, 0, MODE_EMA, PRICE_CLOSE);
   slowEmaHandle = iMA(_Symbol, PERIOD_M1, InpSlowEMA, 0, MODE_EMA, PRICE_CLOSE);
   rsiHandle = iRSI(_Symbol, PERIOD_M1, InpRSIPeriod, PRICE_CLOSE);

   if(fastEmaHandle == INVALID_HANDLE || slowEmaHandle == INVALID_HANDLE ||
      rsiHandle == INVALID_HANDLE)
   {
      Print("Failed to initialize indicator handles.");
      return INIT_FAILED;
   }

   trade.SetExpertMagicNumber(InpMagic);
   trade.SetDeviationInPoints(InpDeviationPoints);
   trade.SetTypeFillingBySymbol(_Symbol);
   Print("EURUSD M5 BulkBot initialized. Fast M1 signal auto-entry enabled; demo account only.");
   return INIT_SUCCEEDED;
}

void OnDeinit(const int reason)
{
   if(fastEmaHandle != INVALID_HANDLE) IndicatorRelease(fastEmaHandle);
   if(slowEmaHandle != INVALID_HANDLE) IndicatorRelease(slowEmaHandle);
   if(rsiHandle != INVALID_HANDLE) IndicatorRelease(rsiHandle);
}

void OnTick()
{
   // Never manage or close positions from a live account.
   if((ENUM_ACCOUNT_TRADE_MODE)AccountInfoInteger(ACCOUNT_TRADE_MODE) != ACCOUNT_TRADE_MODE_DEMO)
      return;

   if(_Symbol != "EURUSD" || _Period != PERIOD_M5)
      return;

   ManageCashExits();

   if(!IsCorrectEnvironment())
      return;

   bool buySignal = false, sellSignal = false;
   datetime signalBar = 0;
   if(!ReadSignal(buySignal, sellSignal, signalBar))
      return;

   if(signalBar == lastSignalBar)
      return;

   if(!buySignal && !sellSignal)
      return;

   lastSignalBar = signalBar;
   OpenSignalBatch(buySignal);
}
//+------------------------------------------------------------------+
