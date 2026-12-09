//+------------------------------------------------------------------+
//|                                                   JamalEA.mq5    |
//| Native MT5 Expert Advisor. Demo-only order execution.            |
//+------------------------------------------------------------------+
#property strict
#property version   "1.0"
#property description "Jamal native MT5 EA. Demo-only execution; disabled by default."

#include <Trade/Trade.mqh>

input group "Strategy"
input int      InpFastEMA              = 20;
input int      InpSlowEMA              = 50;
input int      InpRSIPeriod            = 14;
input double   InpLongRSIMin           = 52.0;
input double   InpLongRSIMax           = 68.0;
input double   InpShortRSIMin          = 32.0;
input double   InpShortRSIMax          = 48.0;
input int      InpATRPeriod            = 14;
input double   InpATRStopMultiplier    = 2.0;
input double   InpRewardRiskRatio      = 1.5;

input group "Risk controls"
input double   InpRiskPercent          = 0.25;
input double   InpDailyLossLimitPct    = 1.0;
input int      InpMaxOpenPositions     = 2;
input double   InpMaxSpreadPoints      = 50.0;
input double   InpMaxLots              = 0.10;
input ulong    InpMagicNumber          = 26012026;
input int      InpDeviationPoints      = 20;

input group "Execution safety"
input bool     InpEnableDemoOrders     = false; // Must be explicitly enabled on a DEMO account.

CTrade trade;
int fastHandle = INVALID_HANDLE;
int slowHandle = INVALID_HANDLE;
int rsiHandle  = INVALID_HANDLE;
int atrHandle  = INVALID_HANDLE;
datetime lastBarTime = 0;
string statusText = "Initializing";

string DailyBaselineKey()
{
   MqlDateTime dt;
   TimeToStruct(TimeCurrent(), dt);
   long login = AccountInfoInteger(ACCOUNT_LOGIN);
   return StringFormat("JAMAL_EQ_%I64d_%04d%02d%02d", login, dt.year, dt.mon, dt.day);
}

double DailyStartEquity()
{
   string key = DailyBaselineKey();
   if(!GlobalVariableCheck(key))
      GlobalVariableSet(key, AccountInfoDouble(ACCOUNT_EQUITY));
   return GlobalVariableGet(key);
}

bool IsDemoAccount()
{
   return (AccountInfoInteger(ACCOUNT_TRADE_MODE) == ACCOUNT_TRADE_MODE_DEMO);
}

int CountJamalPositions()
{
   int count = 0;
   for(int i = PositionsTotal() - 1; i >= 0; --i)
   {
      ulong ticket = PositionGetTicket(i);
      if(ticket == 0)
         continue;
      if((ulong)PositionGetInteger(POSITION_MAGIC) == InpMagicNumber)
         count++;
   }
   return count;
}

bool HasJamalPositionOnChartSymbol()
{
   for(int i = PositionsTotal() - 1; i >= 0; --i)
   {
      ulong ticket = PositionGetTicket(i);
      if(ticket == 0)
         continue;
      if((ulong)PositionGetInteger(POSITION_MAGIC) == InpMagicNumber &&
         PositionGetString(POSITION_SYMBOL) == _Symbol)
         return true;
   }
   return false;
}

bool IsNewBar()
{
   datetime currentBar[1];
   if(CopyTime(_Symbol, _Period, 0, 1, currentBar) != 1)
      return false;
   if(currentBar[0] == lastBarTime)
      return false;
   lastBarTime = currentBar[0];
   return true;
}

bool ReadSignalData(bool &buySignal, bool &sellSignal, double &atrValue)
{
   buySignal = false;
   sellSignal = false;

   double fast[], slow[], rsi[], atr[];
   ArraySetAsSeries(fast, true);
   ArraySetAsSeries(slow, true);
   ArraySetAsSeries(rsi, true);
   ArraySetAsSeries(atr, true);

   // Shift 1 and 2 are fully closed candles. Index 0 is the latest closed candle.
   if(CopyBuffer(fastHandle, 0, 1, 2, fast) != 2 ||
      CopyBuffer(slowHandle, 0, 1, 2, slow) != 2 ||
      CopyBuffer(rsiHandle, 0, 1, 1, rsi) != 1 ||
      CopyBuffer(atrHandle, 0, 1, 1, atr) != 1)
      return false;

   if(atr[0] <= 0.0)
      return false;

   bool crossUp   = (fast[1] <= slow[1] && fast[0] > slow[0]);
   bool crossDown = (fast[1] >= slow[1] && fast[0] < slow[0]);

   buySignal  = crossUp && rsi[0] >= InpLongRSIMin && rsi[0] <= InpLongRSIMax;
   sellSignal = crossDown && rsi[0] >= InpShortRSIMin && rsi[0] <= InpShortRSIMax;
   atrValue = atr[0];
   return true;
}

double NormalizeVolumeDown(double rawVolume)
{
   double minVolume = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MIN);
   double maxVolume = MathMin(SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MAX), InpMaxLots);
   double step      = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_STEP);

   if(step <= 0.0 || maxVolume < minVolume || rawVolume < minVolume)
      return 0.0;

   double volume = MathMin(rawVolume, maxVolume);
   volume = MathFloor(volume / step + 1e-9) * step;

   int digits = 0;
   double scaled = step;
   while(digits < 8 && MathAbs(scaled - MathRound(scaled)) > 1e-8)
   {
      scaled *= 10.0;
      digits++;
   }
   volume = NormalizeDouble(volume, digits);
   if(volume < minVolume)
      return 0.0;
   return volume;
}

double CalculateRiskVolume(ENUM_ORDER_TYPE orderType, double entry, double stopLoss)
{
   double equity = AccountInfoDouble(ACCOUNT_EQUITY);
   double riskMoney = equity * InpRiskPercent / 100.0;
   if(equity <= 0.0 || riskMoney <= 0.0)
      return 0.0;

   double oneLotProfit = 0.0;
   if(!OrderCalcProfit(orderType, _Symbol, 1.0, entry, stopLoss, oneLotProfit))
   {
      Print("Jamal: OrderCalcProfit failed. Error=", GetLastError());
      return 0.0;
   }

   double lossPerLot = MathAbs(oneLotProfit);
   if(lossPerLot <= 0.0)
      return 0.0;

   return NormalizeVolumeDown(riskMoney / lossPerLot);
}

void UpdatePanel(string signal, string riskStatus)
{
   string mode = IsDemoAccount() ? "DEMO" : "NON-DEMO (BLOCKED)";
   string execution = InpEnableDemoOrders ? "Demo orders opted-in" : "Signal-only";
   Comment(
      "JAMAL MT5 EA v1.0\n",
      "Symbol: ", _Symbol, " | Timeframe: ", EnumToString(_Period), "\n",
      "Account: ", mode, " | Mode: ", execution, "\n",
      "Signal: ", signal, "\n",
      "Risk: ", riskStatus, "\n",
      "Open Jamal positions: ", CountJamalPositions(), "/", InpMaxOpenPositions, "\n",
      "Status: ", statusText
   );
}

int OnInit()
{
   // Jamal v1 supports only M1, M5 and M15 chart periods.
   if(_Period != PERIOD_M1 && _Period != PERIOD_M5 && _Period != PERIOD_M15)
   {
      Print("Jamal: unsupported timeframe. Use M1, M5 or M15 only.");
      return INIT_PARAMETERS_INCORRECT;
   }

   if(InpFastEMA <= 0 || InpSlowEMA <= InpFastEMA ||
      InpRSIPeriod <= 0 || InpATRPeriod <= 0 ||
      InpRiskPercent <= 0.0 || InpRiskPercent > 1.0 ||
      InpDailyLossLimitPct <= 0.0 || InpDailyLossLimitPct > 5.0 ||
      InpMaxOpenPositions <= 0 || InpATRStopMultiplier <= 0.0 ||
      InpRewardRiskRatio <= 0.0 || InpMaxLots <= 0.0 ||
      InpMaxSpreadPoints <= 0.0 || InpDeviationPoints < 0 ||
      InpLongRSIMin < 0.0 || InpLongRSIMax > 100.0 ||
      InpLongRSIMin > InpLongRSIMax ||
      InpShortRSIMin < 0.0 || InpShortRSIMax > 100.0 ||
      InpShortRSIMin > InpShortRSIMax)
   {
      Print("Jamal: invalid input parameters.");
      return INIT_PARAMETERS_INCORRECT;
   }

   fastHandle = iMA(_Symbol, _Period, InpFastEMA, 0, MODE_EMA, PRICE_CLOSE);
   slowHandle = iMA(_Symbol, _Period, InpSlowEMA, 0, MODE_EMA, PRICE_CLOSE);
   rsiHandle  = iRSI(_Symbol, _Period, InpRSIPeriod, PRICE_CLOSE);
   atrHandle  = iATR(_Symbol, _Period, InpATRPeriod);

   if(fastHandle == INVALID_HANDLE || slowHandle == INVALID_HANDLE ||
      rsiHandle == INVALID_HANDLE || atrHandle == INVALID_HANDLE)
   {
      Print("Jamal: indicator handle creation failed. Error=", GetLastError());
      return INIT_FAILED;
   }

   trade.SetExpertMagicNumber(InpMagicNumber);
   trade.SetDeviationInPoints(InpDeviationPoints);
   trade.SetTypeFillingBySymbol(_Symbol);

   statusText = IsDemoAccount() ? "Ready on demo account (M1/M5/M15)" : "Trading blocked: demo account required";
   UpdatePanel("Waiting for a closed-candle signal", "Monitoring");
   return INIT_SUCCEEDED;
}

void OnDeinit(const int reason)
{
   if(fastHandle != INVALID_HANDLE) IndicatorRelease(fastHandle);
   if(slowHandle != INVALID_HANDLE) IndicatorRelease(slowHandle);
   if(rsiHandle  != INVALID_HANDLE) IndicatorRelease(rsiHandle);
   if(atrHandle  != INVALID_HANDLE) IndicatorRelease(atrHandle);
   Comment("");
}

void OnTick()
{
   if(!IsDemoAccount())
   {
      statusText = "BLOCKED: connect an MT5 demo account";
      UpdatePanel("No trading", "Account guard active");
      return;
   }

   double startEquity = DailyStartEquity();
   double equity = AccountInfoDouble(ACCOUNT_EQUITY);
   double dailyLossPct = (startEquity > 0.0)
      ? MathMax(0.0, (startEquity - equity) / startEquity * 100.0)
      : 100.0;

   if(dailyLossPct >= InpDailyLossLimitPct)
   {
      statusText = "Daily equity-loss limit reached; new entries blocked";
      UpdatePanel("No new entries", StringFormat("Daily loss %.2f%% / %.2f%%", dailyLossPct, InpDailyLossLimitPct));
      return;
   }

   if(!IsNewBar())
      return;

   bool buySignal, sellSignal;
   double atrValue = 0.0;
   if(!ReadSignalData(buySignal, sellSignal, atrValue))
   {
      statusText = "Waiting for sufficient indicator data";
      UpdatePanel("Unavailable", "Indicator data not ready");
      return;
   }

   string signal = buySignal ? "BUY" : (sellSignal ? "SELL" : "No signal");
   string riskStatus = StringFormat("Daily loss %.2f%% / %.2f%%", dailyLossPct, InpDailyLossLimitPct);

   if(!buySignal && !sellSignal)
   {
      statusText = "Scanning closed candles";
      UpdatePanel(signal, riskStatus);
      return;
   }

   if(!InpEnableDemoOrders)
   {
      statusText = "Signal found; order execution is disabled";
      UpdatePanel(signal, "Signal-only mode");
      Print("Jamal signal: ", signal, " on ", _Symbol, " ", EnumToString(_Period));
      return;
   }

   if(CountJamalPositions() >= InpMaxOpenPositions || HasJamalPositionOnChartSymbol())
   {
      statusText = "Position limit blocks this entry";
      UpdatePanel(signal, "Position limit active");
      return;
   }

   MqlTick tick;
   if(!SymbolInfoTick(_Symbol, tick) || tick.ask <= 0.0 || tick.bid <= 0.0)
   {
      statusText = "No valid market quote";
      UpdatePanel(signal, "Quote unavailable");
      return;
   }

   double spreadPoints = (tick.ask - tick.bid) / _Point;
   if(spreadPoints > InpMaxSpreadPoints)
   {
      statusText = "Spread filter blocked this entry";
      UpdatePanel(signal, StringFormat("Spread %.1f > %.1f points", spreadPoints, InpMaxSpreadPoints));
      return;
   }

   bool isBuy = buySignal;
   ENUM_ORDER_TYPE orderType = isBuy ? ORDER_TYPE_BUY : ORDER_TYPE_SELL;
   double entry = isBuy ? tick.ask : tick.bid;

   int stopsLevel = (int)SymbolInfoInteger(_Symbol, SYMBOL_TRADE_STOPS_LEVEL);
   double minStopDistance = (stopsLevel + 2) * _Point;
   double stopDistance = MathMax(atrValue * InpATRStopMultiplier, minStopDistance);
   double targetDistance = stopDistance * InpRewardRiskRatio;

   double sl = isBuy ? entry - stopDistance : entry + stopDistance;
   double tp = isBuy ? entry + targetDistance : entry - targetDistance;
   int priceDigits = (int)SymbolInfoInteger(_Symbol, SYMBOL_DIGITS);
   sl = NormalizeDouble(sl, priceDigits);
   tp = NormalizeDouble(tp, priceDigits);

   double volume = CalculateRiskVolume(orderType, entry, sl);
   if(volume <= 0.0)
   {
      statusText = "Calculated volume is below broker minimum or invalid";
      UpdatePanel(signal, "Order blocked by volume sizing");
      return;
   }

   bool sent = isBuy
      ? trade.Buy(volume, _Symbol, 0.0, sl, tp, "Jamal MT5 demo")
      : trade.Sell(volume, _Symbol, 0.0, sl, tp, "Jamal MT5 demo");

   uint retcode = trade.ResultRetcode();
   if(!sent || (retcode != TRADE_RETCODE_DONE &&
                retcode != TRADE_RETCODE_PLACED &&
                retcode != TRADE_RETCODE_DONE_PARTIAL))
   {
      statusText = "Broker rejected order; inspect MT5 Journal";
      Print("Jamal order failed. Retcode=", retcode, " ", trade.ResultRetcodeDescription());
      UpdatePanel(signal, "Order rejected");
      return;
   }

   statusText = "Demo order submitted";
   Print("Jamal demo order submitted: ", signal, " ", _Symbol,
         " volume=", DoubleToString(volume, 2),
         " SL=", DoubleToString(sl, priceDigits),
         " TP=", DoubleToString(tp, priceDigits));
   UpdatePanel(signal, "Demo order submitted");
}
