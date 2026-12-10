//+------------------------------------------------------------------+
//|                                      Algo01_EMA_Pullback.mq5     |
//| FONIX independent EA: EMA 9/21 trend pullback with candle break.  |
//| Demo-account only. Fixed 0.01 lots. No martingale or grid.       |
//+------------------------------------------------------------------+
#property strict
#property version   "1.00"
#property description "FONIX Algo01: EMA 9/21 pullback scalper for EURUSD M5."
#property description "Demo-only execution; fixed 0.01 lot; ATR risk controls."

#include <Trade/Trade.mqh>

enum ENUM_FONIX_RISK_MODE
{
   FONIX_BALANCED  = 0,
   FONIX_AGGRESSIVE = 1
};

input group "Strategy"
input ENUM_TIMEFRAMES InpTimeframe          = PERIOD_M5;
input int             InpFastEMA            = 9;
input int             InpSlowEMA            = 21;
input int             InpATRPeriod          = 14;
input double          InpPullbackATRBuffer  = 0.20;
input double          InpATRStopMultiplier  = 1.80;
input double          InpRewardRiskRatio    = 1.50;

input group "Execution"
input double          InpFixedLot           = 0.01; // Fixed volume; never auto-increased.
input ENUM_FONIX_RISK_MODE InpRiskMode      = FONIX_BALANCED;
input ulong           InpMagicNumber        = 26121001;
input int             InpDeviationPoints    = 10;
input double          InpMaxSpreadPoints    = 20.0;
input bool            InpEnableDemoOrders   = false; // Explicit opt-in; demo accounts only.
input bool            InpEmergencyStop      = false; // Set true to block all new entries.

input group "Risk protection"
input double          InpBalancedDailyLossPct  = 2.0;
input double          InpAggressiveDailyLossPct = 3.0;
input double          InpAggressiveMaxDrawdownPct = 5.0;
input int             InpBalancedMaxPositions = 3;
input int             InpAggressiveMaxPositions = 6;

input group "Trade management"
input bool            InpUseBreakEven       = true;
input double          InpBreakEvenAtR       = 1.0;
input double          InpBreakEvenOffsetPoints = 1.0;
input bool            InpUseTrailingStop    = true;
input double          InpTrailStartR        = 1.20;
input double          InpTrailATRMultiplier = 1.00;

CTrade trade;
int g_fastHandle = INVALID_HANDLE;
int g_slowHandle = INVALID_HANDLE;
int g_atrHandle  = INVALID_HANDLE;
datetime g_lastBarTime = 0;
datetime g_lastEntryBar = 0;
double g_dayStartEquity = 0.0;
double g_equityPeak = 0.0;
double g_maxObservedDrawdownPct = 0.0;
string g_status = "Initializing";

struct PerformanceStats
{
   int total;
   int wins;
   int losses;
   int buyTrades;
   int buyWins;
   int sellTrades;
   int sellWins;
   double netProfit;
   double grossProfit;
   double grossLoss;
};
PerformanceStats g_stats;

string DayKey()
{
   MqlDateTime dt;
   TimeToStruct(TimeCurrent(), dt);
   return StringFormat("FONIX_A01_%I64d_%I64d_%04d%02d%02d",
                       AccountInfoInteger(ACCOUNT_LOGIN), InpMagicNumber,
                       dt.year, dt.mon, dt.day);
}

void LoadDailyBaseline()
{
   string key = DayKey();
   if(!GlobalVariableCheck(key))
      GlobalVariableSet(key, AccountInfoDouble(ACCOUNT_EQUITY));
   g_dayStartEquity = GlobalVariableGet(key);
}

bool IsDemoAccount()
{
   return (AccountInfoInteger(ACCOUNT_TRADE_MODE) == ACCOUNT_TRADE_MODE_DEMO);
}

int PositionLimit()
{
   return (InpRiskMode == FONIX_BALANCED)
          ? InpBalancedMaxPositions : InpAggressiveMaxPositions;
}

double DailyLossLimitPct()
{
   return (InpRiskMode == FONIX_BALANCED)
          ? InpBalancedDailyLossPct : InpAggressiveDailyLossPct;
}

int CountOurPositions()
{
   int count = 0;
   for(int i = PositionsTotal() - 1; i >= 0; --i)
   {
      ulong ticket = PositionGetTicket(i);
      if(ticket == 0)
         continue;
      if((ulong)PositionGetInteger(POSITION_MAGIC) == InpMagicNumber &&
         PositionGetString(POSITION_SYMBOL) == _Symbol)
         count++;
   }
   return count;
}

bool HasConflictingNettingPosition()
{
   ENUM_ACCOUNT_MARGIN_MODE mode =
      (ENUM_ACCOUNT_MARGIN_MODE)AccountInfoInteger(ACCOUNT_MARGIN_MODE);
   if(mode == ACCOUNT_MARGIN_MODE_RETAIL_HEDGING)
      return false;

   // Netting accounts have one aggregate position per symbol. Do not alter
   // a position opened manually or by another EA.
   if(PositionSelect(_Symbol))
   {
      if((ulong)PositionGetInteger(POSITION_MAGIC) != InpMagicNumber)
         return true;
   }
   return false;
}

bool IsNewClosedBar()
{
   datetime times[1];
   if(CopyTime(_Symbol, InpTimeframe, 0, 1, times) != 1)
      return false;
   if(times[0] == g_lastBarTime)
      return false;
   g_lastBarTime = times[0];
   return true;
}

bool ReadSignal(bool &buySignal, bool &sellSignal, double &atrValue)
{
   buySignal = false;
   sellSignal = false;
   atrValue = 0.0;

   double fast[], slow[], atr[];
   MqlRates rates[];
   ArraySetAsSeries(fast, true);
   ArraySetAsSeries(slow, true);
   ArraySetAsSeries(atr, true);
   ArraySetAsSeries(rates, true);

   // CopyBuffer start position 1 reads closed candles only.
   if(CopyBuffer(g_fastHandle, 0, 1, 3, fast) != 3 ||
      CopyBuffer(g_slowHandle, 0, 1, 3, slow) != 3 ||
      CopyBuffer(g_atrHandle, 0, 1, 2, atr) != 2 ||
      CopyRates(_Symbol, InpTimeframe, 1, 3, rates) != 3)
      return false;

   atrValue = atr[0];
   if(atrValue <= 0.0)
      return false;

   // With series arrays: [0] = most recently closed candle, [1] = prior.
   bool upTrend = fast[0] > slow[0] && fast[0] > fast[1] &&
                  rates[0].close > slow[0];
   bool downTrend = fast[0] < slow[0] && fast[0] < fast[1] &&
                    rates[0].close < slow[0];

   double buffer = atrValue * InpPullbackATRBuffer;
   bool bullishPullback = rates[0].low <= fast[0] + buffer &&
                          rates[0].close > fast[0] &&
                          rates[0].close > rates[0].open &&
                          rates[0].close > rates[1].high;
   bool bearishPullback = rates[0].high >= fast[0] - buffer &&
                          rates[0].close < fast[0] &&
                          rates[0].close < rates[0].open &&
                          rates[0].close < rates[1].low;

   buySignal = upTrend && bullishPullback;
   sellSignal = downTrend && bearishPullback;
   return true;
}

double NormalizePrice(double price)
{
   int digits = (int)SymbolInfoInteger(_Symbol, SYMBOL_DIGITS);
   return NormalizeDouble(price, digits);
}

double NormalizeFixedVolume()
{
   double minVol = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MIN);
   double maxVol = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MAX);
   double step = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_STEP);
   if(step <= 0.0 || InpFixedLot < minVol - 1e-9 ||
      InpFixedLot > maxVol + 1e-9)
      return 0.0;

   double steps = MathRound(InpFixedLot / step);
   double normalized = NormalizeDouble(steps * step, 8);
   if(MathAbs(normalized - InpFixedLot) > 1e-7)
      return 0.0;
   return normalized;
}

bool RiskGuardsPass(string &reason)
{
   if(InpEmergencyStop)
   {
      reason = "Emergency stop enabled";
      return false;
   }
   if(!IsDemoAccount())
   {
      reason = "Blocked: demo account required";
      return false;
   }

   double equity = AccountInfoDouble(ACCOUNT_EQUITY);
   if(g_dayStartEquity <= 0.0)
   {
      reason = "Daily equity baseline unavailable";
      return false;
   }

   double dailyLoss = MathMax(0.0,
      (g_dayStartEquity - equity) / g_dayStartEquity * 100.0);
   if(dailyLoss >= DailyLossLimitPct())
   {
      reason = StringFormat("Daily loss limit reached: %.2f%%", dailyLoss);
      return false;
   }

   if(InpRiskMode == FONIX_AGGRESSIVE && g_equityPeak > 0.0)
   {
      double dd = MathMax(0.0,
         (g_equityPeak - equity) / g_equityPeak * 100.0);
      if(dd >= InpAggressiveMaxDrawdownPct)
      {
         reason = StringFormat("Aggressive drawdown guard: %.2f%%", dd);
         return false;
      }
   }

   if(CountOurPositions() >= PositionLimit())
   {
      reason = "Maximum position count reached";
      return false;
   }
   if(HasConflictingNettingPosition())
   {
      reason = "Netting account has a position not owned by this EA";
      return false;
   }

   MqlTick tick;
   if(!SymbolInfoTick(_Symbol, tick) || tick.ask <= 0.0 || tick.bid <= 0.0)
   {
      reason = "No valid quote";
      return false;
   }
   double spread = (tick.ask - tick.bid) / _Point;
   if(spread > InpMaxSpreadPoints)
   {
      reason = StringFormat("Spread filter: %.1f > %.1f points",
                            spread, InpMaxSpreadPoints);
      return false;
   }

   reason = "Risk checks passed";
   return true;
}

bool PlaceEntry(bool isBuy, double atrValue)
{
   MqlTick tick;
   if(!SymbolInfoTick(_Symbol, tick))
      return false;

   double volume = NormalizeFixedVolume();
   if(volume <= 0.0)
   {
      g_status = "Broker volume constraints reject fixed 0.01 lot";
      Print("FONIX Algo01: fixed volume 0.01 is invalid for this symbol/broker.");
      return false;
   }

   int stopLevel = (int)SymbolInfoInteger(_Symbol, SYMBOL_TRADE_STOPS_LEVEL);
   double minDistance = (stopLevel + 2) * _Point;
   double stopDistance = MathMax(atrValue * InpATRStopMultiplier, minDistance);
   double entry = isBuy ? tick.ask : tick.bid;
   double sl = isBuy ? entry - stopDistance : entry + stopDistance;
   double tpDistance = stopDistance * InpRewardRiskRatio;
   double tp = isBuy ? entry + tpDistance : entry - tpDistance;

   sl = NormalizePrice(sl);
   tp = NormalizePrice(tp);

   trade.SetExpertMagicNumber(InpMagicNumber);
   trade.SetDeviationInPoints(InpDeviationPoints);
   trade.SetTypeFillingBySymbol(_Symbol);
   ResetLastError();

   bool sent = isBuy
      ? trade.Buy(volume, _Symbol, 0.0, sl, tp, "FONIX Algo01 EMA Pullback")
      : trade.Sell(volume, _Symbol, 0.0, sl, tp, "FONIX Algo01 EMA Pullback");

   uint retcode = trade.ResultRetcode();
   if(!sent || (retcode != TRADE_RETCODE_DONE &&
                retcode != TRADE_RETCODE_PLACED &&
                retcode != TRADE_RETCODE_DONE_PARTIAL))
   {
      g_status = "Order rejected: " + trade.ResultRetcodeDescription();
      Print("FONIX Algo01 order failed. retcode=", retcode,
            " description=", trade.ResultRetcodeDescription(),
            " lastError=", GetLastError());
      return false;
   }

   g_lastEntryBar = g_lastBarTime;
   g_status = isBuy ? "BUY submitted" : "SELL submitted";
   Print("FONIX Algo01 ", (isBuy ? "BUY" : "SELL"),
         " submitted. Fixed lot=", DoubleToString(volume, 2),
         " SL=", DoubleToString(sl, _Digits),
         " TP=", DoubleToString(tp, _Digits),
         " ticket=", trade.ResultOrder());
   return true;
}

void ManageOpenPositions()
{
   if(!InpUseBreakEven && !InpUseTrailingStop)
      return;

   double atr[];
   ArraySetAsSeries(atr, true);
   if(CopyBuffer(g_atrHandle, 0, 1, 1, atr) != 1 || atr[0] <= 0.0)
      return;

   MqlTick tick;
   if(!SymbolInfoTick(_Symbol, tick))
      return;

   int stopsLevel = (int)SymbolInfoInteger(_Symbol, SYMBOL_TRADE_STOPS_LEVEL);
   double minStopDistance = (stopsLevel + 2) * _Point;

   for(int i = PositionsTotal() - 1; i >= 0; --i)
   {
      ulong ticket = PositionGetTicket(i);
      if(ticket == 0 ||
         (ulong)PositionGetInteger(POSITION_MAGIC) != InpMagicNumber ||
         PositionGetString(POSITION_SYMBOL) != _Symbol)
         continue;

      ENUM_POSITION_TYPE type =
         (ENUM_POSITION_TYPE)PositionGetInteger(POSITION_TYPE);
      double openPrice = PositionGetDouble(POSITION_PRICE_OPEN);
      double oldSL = PositionGetDouble(POSITION_SL);
      double oldTP = PositionGetDouble(POSITION_TP);
      double current = (type == POSITION_TYPE_BUY) ? tick.bid : tick.ask;
      double initialRisk = (oldSL > 0.0)
         ? MathAbs(openPrice - oldSL) : atr[0] * InpATRStopMultiplier;
      if(initialRisk <= 0.0)
         continue;

      double profitDistance = (type == POSITION_TYPE_BUY)
         ? current - openPrice : openPrice - current;
      double newSL = oldSL;

      if(InpUseBreakEven && profitDistance >= initialRisk * InpBreakEvenAtR)
      {
         double be = openPrice + ((type == POSITION_TYPE_BUY) ? 1.0 : -1.0)
                     * InpBreakEvenOffsetPoints * _Point;
         if(type == POSITION_TYPE_BUY && (newSL == 0.0 || be > newSL))
            newSL = be;
         if(type == POSITION_TYPE_SELL && (newSL == 0.0 || be < newSL))
            newSL = be;
      }

      if(InpUseTrailingStop && profitDistance >= initialRisk * InpTrailStartR)
      {
         double trailDistance = MathMax(atr[0] * InpTrailATRMultiplier,
                                        minStopDistance);
         double candidate = (type == POSITION_TYPE_BUY)
            ? current - trailDistance : current + trailDistance;
         if(type == POSITION_TYPE_BUY && (newSL == 0.0 || candidate > newSL))
            newSL = candidate;
         if(type == POSITION_TYPE_SELL && (newSL == 0.0 || candidate < newSL))
            newSL = candidate;
      }

      if(newSL <= 0.0 || MathAbs(newSL - oldSL) < _Point)
         continue;

      // Never loosen an existing stop and respect broker stop distance.
      if(type == POSITION_TYPE_BUY)
      {
         if(newSL >= tick.bid - minStopDistance)
            newSL = tick.bid - minStopDistance;
         if(oldSL > 0.0 && newSL <= oldSL)
            continue;
      }
      else
      {
         if(newSL <= tick.ask + minStopDistance)
            newSL = tick.ask + minStopDistance;
         if(oldSL > 0.0 && newSL >= oldSL)
            continue;
      }

      newSL = NormalizePrice(newSL);
      if(!trade.PositionModify(ticket, newSL, oldTP))
         Print("FONIX Algo01 position modify failed. ticket=", ticket,
               " retcode=", trade.ResultRetcode(),
               " ", trade.ResultRetcodeDescription());
   }
}

void RebuildPerformanceStats()
{
   ZeroMemory(g_stats);
   if(!HistorySelect(0, TimeCurrent()))
      return;

   int totalDeals = HistoryDealsTotal();
   for(int i = 0; i < totalDeals; ++i)
   {
      ulong deal = HistoryDealGetTicket(i);
      if(deal == 0)
         continue;
      if((ulong)HistoryDealGetInteger(deal, DEAL_MAGIC) != InpMagicNumber ||
         HistoryDealGetString(deal, DEAL_SYMBOL) != _Symbol)
         continue;

      ENUM_DEAL_ENTRY entry = (ENUM_DEAL_ENTRY)HistoryDealGetInteger(deal, DEAL_ENTRY);
      if(entry != DEAL_ENTRY_OUT && entry != DEAL_ENTRY_OUT_BY)
         continue;

      double result = HistoryDealGetDouble(deal, DEAL_PROFIT) +
                      HistoryDealGetDouble(deal, DEAL_SWAP) +
                      HistoryDealGetDouble(deal, DEAL_COMMISSION) +
                      HistoryDealGetDouble(deal, DEAL_FEE);
      g_stats.total++;
      g_stats.netProfit += result;
      if(result > 0.0)
      {
         g_stats.wins++;
         g_stats.grossProfit += result;
      }
      else if(result < 0.0)
      {
         g_stats.losses++;
         g_stats.grossLoss += MathAbs(result);
      }

      // Find the opening deal for this position identifier to classify side.
      long positionId = HistoryDealGetInteger(deal, DEAL_POSITION_ID);
      for(int j = 0; j < totalDeals; ++j)
      {
         ulong openDeal = HistoryDealGetTicket(j);
         if(openDeal == 0 ||
            HistoryDealGetInteger(openDeal, DEAL_POSITION_ID) != positionId ||
            (ENUM_DEAL_ENTRY)HistoryDealGetInteger(openDeal, DEAL_ENTRY) != DEAL_ENTRY_IN)
            continue;

         ENUM_DEAL_TYPE openType =
            (ENUM_DEAL_TYPE)HistoryDealGetInteger(openDeal, DEAL_TYPE);
         if(openType == DEAL_TYPE_BUY)
         {
            g_stats.buyTrades++;
            if(result > 0.0) g_stats.buyWins++;
         }
         else if(openType == DEAL_TYPE_SELL)
         {
            g_stats.sellTrades++;
            if(result > 0.0) g_stats.sellWins++;
         }
         break;
      }
   }
}

void UpdateDrawdownTracker()
{
   double equity = AccountInfoDouble(ACCOUNT_EQUITY);
   if(equity > g_equityPeak)
      g_equityPeak = equity;
   if(g_equityPeak > 0.0)
   {
      double dd = MathMax(0.0, (g_equityPeak - equity) / g_equityPeak * 100.0);
      if(dd > g_maxObservedDrawdownPct)
         g_maxObservedDrawdownPct = dd;
   }
}

void UpdatePanel()
{
   double winRate = (g_stats.total > 0)
      ? 100.0 * g_stats.wins / g_stats.total : 0.0;
   double profitFactor = (g_stats.grossLoss > 0.0)
      ? g_stats.grossProfit / g_stats.grossLoss
      : (g_stats.grossProfit > 0.0 ? 999.0 : 0.0);
   double avgTrade = (g_stats.total > 0) ? g_stats.netProfit / g_stats.total : 0.0;

   Comment("FONIX Algo01 | EMA Pullback | v1.00\n",
           "Symbol/TF: ", _Symbol, " / ", EnumToString(InpTimeframe),
           " | Risk mode: ", (InpRiskMode == FONIX_BALANCED ? "BALANCED" : "AGGRESSIVE"), "\n",
           "Execution: ", (InpEnableDemoOrders ? "Demo opt-in" : "Signal-only"),
           " | Account: ", (IsDemoAccount() ? "DEMO" : "BLOCKED"), "\n",
           "Fixed lot: 0.01 | Positions: ", CountOurPositions(), "/", PositionLimit(), "\n",
           "Trades: ", g_stats.total, " | Wins: ", g_stats.wins,
           " | Losses: ", g_stats.losses, " | Win rate: ", DoubleToString(winRate, 1), "%\n",
           "Net: ", DoubleToString(g_stats.netProfit, 2),
           " | PF: ", DoubleToString(profitFactor, 2),
           " | Avg: ", DoubleToString(avgTrade, 2), "\n",
           "BUY: ", g_stats.buyTrades, " (wins ", g_stats.buyWins, ")",
           " | SELL: ", g_stats.sellTrades, " (wins ", g_stats.sellWins, ")\n",
           "Max observed runtime DD: ", DoubleToString(g_maxObservedDrawdownPct, 2), "%\n",
           "Status: ", g_status);
}

int OnInit()
{
   if(_Symbol != "EURUSD" || _Period != PERIOD_M5 || InpTimeframe != PERIOD_M5)
   {
      Print("FONIX Algo01 must be attached to EURUSD M5. Broker suffixes require source adjustment.");
      return INIT_PARAMETERS_INCORRECT;
   }

   if(InpFastEMA <= 0 || InpSlowEMA <= InpFastEMA || InpATRPeriod <= 0 ||
      InpFixedLot != 0.01 || InpPullbackATRBuffer < 0.0 ||
      InpATRStopMultiplier <= 0.0 || InpRewardRiskRatio <= 0.0 ||
      InpMaxSpreadPoints <= 0.0 || InpDeviationPoints < 0 ||
      InpBalancedDailyLossPct <= 0.0 || InpAggressiveDailyLossPct <= 0.0 ||
      InpAggressiveMaxDrawdownPct <= 0.0 ||
      InpBalancedMaxPositions < 1 || InpAggressiveMaxPositions < 1 ||
      InpBreakEvenAtR <= 0.0 || InpTrailStartR <= 0.0 ||
      InpTrailATRMultiplier <= 0.0)
   {
      Print("FONIX Algo01: invalid inputs. Fixed lot must remain exactly 0.01.");
      return INIT_PARAMETERS_INCORRECT;
   }

   g_fastHandle = iMA(_Symbol, InpTimeframe, InpFastEMA, 0, MODE_EMA, PRICE_CLOSE);
   g_slowHandle = iMA(_Symbol, InpTimeframe, InpSlowEMA, 0, MODE_EMA, PRICE_CLOSE);
   g_atrHandle = iATR(_Symbol, InpTimeframe, InpATRPeriod);
   if(g_fastHandle == INVALID_HANDLE || g_slowHandle == INVALID_HANDLE ||
      g_atrHandle == INVALID_HANDLE)
   {
      Print("FONIX Algo01: indicator handle creation failed. Error=", GetLastError());
      return INIT_FAILED;
   }

   trade.SetExpertMagicNumber(InpMagicNumber);
   trade.SetDeviationInPoints(InpDeviationPoints);
   trade.SetTypeFillingBySymbol(_Symbol);

   LoadDailyBaseline();
   g_equityPeak = AccountInfoDouble(ACCOUNT_EQUITY);
   RebuildPerformanceStats();
   g_status = IsDemoAccount() ? "Initialized; demo-only guard active"
                              : "Initialized; trading blocked until demo login";
   UpdatePanel();
   return INIT_SUCCEEDED;
}

void OnDeinit(const int reason)
{
   if(g_fastHandle != INVALID_HANDLE) IndicatorRelease(g_fastHandle);
   if(g_slowHandle != INVALID_HANDLE) IndicatorRelease(g_slowHandle);
   if(g_atrHandle != INVALID_HANDLE) IndicatorRelease(g_atrHandle);
   Comment("");
}

void OnTradeTransaction(const MqlTradeTransaction &trans,
                        const MqlTradeRequest &request,
                        const MqlTradeResult &result)
{
   if(trans.type == TRADE_TRANSACTION_DEAL_ADD)
   {
      RebuildPerformanceStats();
      UpdatePanel();
   }
}

void OnTick()
{
   UpdateDrawdownTracker();
   ManageOpenPositions();

   if(!IsNewClosedBar())
      return;

   RebuildPerformanceStats();

   string guardReason;
   if(!RiskGuardsPass(guardReason))
   {
      g_status = guardReason;
      UpdatePanel();
      return;
   }

   bool buySignal = false, sellSignal = false;
   double atrValue = 0.0;
   if(!ReadSignal(buySignal, sellSignal, atrValue))
   {
      g_status = "Indicator history not ready";
      UpdatePanel();
      return;
   }

   if(!buySignal && !sellSignal)
   {
      g_status = "No confirmed pullback signal";
      UpdatePanel();
      return;
   }

   if(g_lastEntryBar == g_lastBarTime)
   {
      g_status = "Duplicate entry blocked on this candle";
      UpdatePanel();
      return;
   }

   if(!InpEnableDemoOrders)
   {
      g_status = buySignal ? "BUY signal; execution disabled"
                           : "SELL signal; execution disabled";
      Print("FONIX Algo01 signal-only: ", g_status);
      UpdatePanel();
      return;
   }

   if(!IsDemoAccount())
   {
      g_status = "BLOCKED: demo account required";
      UpdatePanel();
      return;
   }

   PlaceEntry(buySignal, atrValue);
   UpdatePanel();
}
