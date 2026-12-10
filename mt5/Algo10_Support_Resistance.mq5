//+------------------------------------------------------------------+
//| Algo10_Support_Resistance.mq5 |
//| Swing support/resistance break-and-retest with candle confirmation |
//| FONIX independent EA; EURUSD M5; fixed 0.01; demo-only.          |
//+------------------------------------------------------------------+
#define EA_TAG "ALGO10_SR_RETEST"
#define MAGIC_ID 26121010
#property strict
#property version "1.00"
#include <Trade/Trade.mqh>

enum ENUM_FONIX_MODE { FONIX_BALANCED=0, FONIX_AGGRESSIVE=1 };
input group "Trading"
input double InpFixedLot=0.01;
input ENUM_FONIX_MODE InpRiskMode=FONIX_BALANCED;
input ulong InpMagicNumber=MAGIC_ID;
input bool InpEnableDemoOrders=false;
input bool InpEmergencyStop=false;
input int InpDeviationPoints=10;
input double InpMaxSpreadPoints=20.0;
input double InpATRStopMultiplier=1.8;
input double InpRewardRiskRatio=1.5;
input group "Risk limits"
input double InpBalancedDailyLossPct=2.0;
input double InpAggressiveDailyLossPct=3.0;
input double InpAggressiveMaxDrawdownPct=5.0;
input int InpBalancedMaxPositions=3;
input int InpAggressiveMaxPositions=6;
input group "Trade management"
input bool InpUseBreakEven=true;
input double InpBreakEvenAtR=1.0;
input bool InpUseTrailingStop=true;
input double InpTrailStartR=1.2;
input double InpTrailATRMultiplier=1.0;

CTrade trade;

int atrHandle=INVALID_HANDLE;
datetime lastBar=0, lastEntryBar=0;
double dayStartEquity=0, equityPeak=0, maxRuntimeDD=0;
string statusText="Initializing";
int statTrades=0, statWins=0, statLosses=0, statBuy=0, statSell=0;
double statNet=0, grossWin=0, grossLoss=0, buyNet=0, sellNet=0;

string DailyKey()
{
 MqlDateTime d; TimeToStruct(TimeCurrent(),d);
 return StringFormat("FONIX_%s_%I64d_%04d%02d%02d",EA_TAG,AccountInfoInteger(ACCOUNT_LOGIN),(int)d.year,(int)d.mon,(int)d.day);
}
bool IsDemo(){ return AccountInfoInteger(ACCOUNT_TRADE_MODE)==ACCOUNT_TRADE_MODE_DEMO; }
int MaxPositions(){ return InpRiskMode==FONIX_BALANCED?InpBalancedMaxPositions:InpAggressiveMaxPositions; }
double DailyLimit(){ return InpRiskMode==FONIX_BALANCED?InpBalancedDailyLossPct:InpAggressiveDailyLossPct; }
bool NewBar()
{
 datetime t[1]; if(CopyTime(_Symbol,PERIOD_M5,0,1,t)!=1) return false;
 if(t[0]==lastBar) return false; lastBar=t[0]; return true;
}
int OurPositions()
{
 int n=0;
 for(int i=PositionsTotal()-1;i>=0;i--)
 {
  ulong ticket=PositionGetTicket(i); if(ticket==0) continue;
  if((ulong)PositionGetInteger(POSITION_MAGIC)==InpMagicNumber && PositionGetString(POSITION_SYMBOL)==_Symbol) n++;
 }
 return n;
}
bool ForeignNettingPosition()
{
 if((ENUM_ACCOUNT_MARGIN_MODE)AccountInfoInteger(ACCOUNT_MARGIN_MODE)==ACCOUNT_MARGIN_MODE_RETAIL_HEDGING) return false;
 if(!PositionSelect(_Symbol)) return false;
 return (ulong)PositionGetInteger(POSITION_MAGIC)!=InpMagicNumber;
}
bool RiskAllowed(string &why)
{
 if(InpEmergencyStop){why="Emergency stop active";return false;}
 if(!IsDemo()){why="Blocked: MT5 demo account required";return false;}
 double eq=AccountInfoDouble(ACCOUNT_EQUITY);
 if(dayStartEquity<=0){why="Daily baseline unavailable";return false;}
 double daily=MathMax(0.0,(dayStartEquity-eq)/dayStartEquity*100.0);
 if(daily>=DailyLimit()){why="Daily loss guard triggered";return false;}
 if(InpRiskMode==FONIX_AGGRESSIVE && equityPeak>0)
 {
  double dd=MathMax(0.0,(equityPeak-eq)/equityPeak*100.0);
  if(dd>=InpAggressiveMaxDrawdownPct){why="Aggressive drawdown guard triggered";return false;}
 }
 if(OurPositions()>=MaxPositions()){why="Position limit reached";return false;}
 if(ForeignNettingPosition()){why="Foreign netting position detected";return false;}
 MqlTick q; if(!SymbolInfoTick(_Symbol,q)||q.ask<=0||q.bid<=0){why="Quote unavailable";return false;}
 if((q.ask-q.bid)/_Point>InpMaxSpreadPoints){why="Spread filter blocked entry";return false;}
 why="OK"; return true;
}
double FixedVolume()
{
 double mn=SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_MIN),mx=SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_MAX),st=SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_STEP);
 if(st<=0 || InpFixedLot<mn-1e-9 || InpFixedLot>mx+1e-9) return 0;
 double v=MathRound(InpFixedLot/st)*st;
 if(MathAbs(v-InpFixedLot)>1e-7) return 0;
 return NormalizeDouble(v,8);
}
double Px(double p){return NormalizeDouble(p,(int)SymbolInfoInteger(_Symbol,SYMBOL_DIGITS));}
bool ReadATR(double &atr)
{
 double b[]; ArraySetAsSeries(b,true);
 if(CopyBuffer(atrHandle,0,1,1,b)!=1||b[0]<=0) return false;
 atr=b[0]; return true;
}
bool SendOrder(bool buy,double atr)
{
 MqlTick q; if(!SymbolInfoTick(_Symbol,q)) return false;
 double vol=FixedVolume(); if(vol<=0){statusText="Broker cannot represent fixed 0.01 lot";Print(EA_TAG,": fixed lot rejected by broker volume rules");return false;}
 double mind=(SymbolInfoInteger(_Symbol,SYMBOL_TRADE_STOPS_LEVEL)+2)*_Point;
 double dist=MathMax(atr*InpATRStopMultiplier,mind);
 double entry=buy?q.ask:q.bid, sl=Px(buy?entry-dist:entry+dist), tp=Px(buy?entry+dist*InpRewardRiskRatio:entry-dist*InpRewardRiskRatio);
 trade.SetExpertMagicNumber(InpMagicNumber); trade.SetDeviationInPoints(InpDeviationPoints); trade.SetTypeFillingBySymbol(_Symbol);
 ResetLastError();
 bool ok=buy?trade.Buy(vol,_Symbol,0,sl,tp,EA_TAG):trade.Sell(vol,_Symbol,0,sl,tp,EA_TAG);
 uint rc=trade.ResultRetcode();
 if(!ok||(rc!=TRADE_RETCODE_DONE&&rc!=TRADE_RETCODE_PLACED&&rc!=TRADE_RETCODE_DONE_PARTIAL))
 {statusText="Order rejected: "+trade.ResultRetcodeDescription();Print(EA_TAG," order failed rc=",rc," ",trade.ResultRetcodeDescription()," err=",GetLastError());return false;}
 lastEntryBar=lastBar; statusText=buy?"BUY submitted":"SELL submitted";
 Print(EA_TAG," ",statusText," volume=",DoubleToString(vol,2)," SL=",sl," TP=",tp); return true;
}
void ManagePositions()
{
 if(!InpUseBreakEven&&!InpUseTrailingStop) return;
 double atr; if(!ReadATR(atr)) return;
 MqlTick q; if(!SymbolInfoTick(_Symbol,q)) return;
 double mind=(SymbolInfoInteger(_Symbol,SYMBOL_TRADE_STOPS_LEVEL)+2)*_Point;
 for(int i=PositionsTotal()-1;i>=0;i--)
 {
  ulong ticket=PositionGetTicket(i); if(ticket==0) continue;
  if((ulong)PositionGetInteger(POSITION_MAGIC)!=InpMagicNumber||PositionGetString(POSITION_SYMBOL)!=_Symbol) continue;
  ENUM_POSITION_TYPE ty=(ENUM_POSITION_TYPE)PositionGetInteger(POSITION_TYPE);
  double open=PositionGetDouble(POSITION_PRICE_OPEN), old=PositionGetDouble(POSITION_SL), tp=PositionGetDouble(POSITION_TP);
  double cur=ty==POSITION_TYPE_BUY?q.bid:q.ask, risk=old>0?MathAbs(open-old):atr*InpATRStopMultiplier;
  double profit=ty==POSITION_TYPE_BUY?cur-open:open-cur; if(risk<=0) continue;
  double next=old;
  if(InpUseBreakEven&&profit>=risk*InpBreakEvenAtR)
  {double be=open+(ty==POSITION_TYPE_BUY?1:-1)*_Point;
   if(ty==POSITION_TYPE_BUY&&(next==0||be>next))next=be;
   if(ty==POSITION_TYPE_SELL&&(next==0||be<next))next=be;}
  if(InpUseTrailingStop&&profit>=risk*InpTrailStartR)
  {double td=MathMax(atr*InpTrailATRMultiplier,mind),candidate=ty==POSITION_TYPE_BUY?cur-td:cur+td;
   if(ty==POSITION_TYPE_BUY&&(next==0||candidate>next))next=candidate;
   if(ty==POSITION_TYPE_SELL&&(next==0||candidate<next))next=candidate;}
  if(next<=0||MathAbs(next-old)<_Point)continue;
  if(ty==POSITION_TYPE_BUY){next=MathMin(next,q.bid-mind);if(old>0&&next<=old)continue;}
  else{next=MathMax(next,q.ask+mind);if(old>0&&next>=old)continue;}
  if(!trade.PositionModify(ticket,Px(next),tp))Print(EA_TAG," modify failed ticket=",ticket," ",trade.ResultRetcodeDescription());
 }
}
void Stats()
{
 statTrades=statWins=statLosses=statBuy=statSell=0;statNet=grossWin=grossLoss=buyNet=sellNet=0;
 if(!HistorySelect(0,TimeCurrent()))return;
 int n=HistoryDealsTotal();
 for(int i=0;i<n;i++)
 {
  ulong d=HistoryDealGetTicket(i);if(!d)continue;
  if((ulong)HistoryDealGetInteger(d,DEAL_MAGIC)!=InpMagicNumber||HistoryDealGetString(d,DEAL_SYMBOL)!=_Symbol)continue;
  ENUM_DEAL_ENTRY e=(ENUM_DEAL_ENTRY)HistoryDealGetInteger(d,DEAL_ENTRY);
  if(e!=DEAL_ENTRY_OUT&&e!=DEAL_ENTRY_OUT_BY)continue;
  double p=HistoryDealGetDouble(d,DEAL_PROFIT)+HistoryDealGetDouble(d,DEAL_SWAP)+HistoryDealGetDouble(d,DEAL_COMMISSION)+HistoryDealGetDouble(d,DEAL_FEE);
  statTrades++;statNet+=p;if(p>0){statWins++;grossWin+=p;}else if(p<0){statLosses++;grossLoss-=p;}
  long pid=HistoryDealGetInteger(d,DEAL_POSITION_ID);
  for(int j=0;j<n;j++){ulong od=HistoryDealGetTicket(j);if(!od||HistoryDealGetInteger(od,DEAL_POSITION_ID)!=pid||(ENUM_DEAL_ENTRY)HistoryDealGetInteger(od,DEAL_ENTRY)!=DEAL_ENTRY_IN)continue;
   ENUM_DEAL_TYPE ot=(ENUM_DEAL_TYPE)HistoryDealGetInteger(od,DEAL_TYPE);
   if(ot==DEAL_TYPE_BUY){statBuy++;buyNet+=p;}else if(ot==DEAL_TYPE_SELL){statSell++;sellNet+=p;}break;}
 }
}
void Panel()
{
 double wr=statTrades>0?100.0*statWins/statTrades:0, pf=grossLoss>0?grossWin/grossLoss:(grossWin>0?999:0),avg=statTrades>0?statNet/statTrades:0;
 Comment("FONIX ",EA_TAG," | EURUSD M5\n",InpRiskMode==FONIX_BALANCED?"BALANCED":"AGGRESSIVE"," | Demo only | ",InpEnableDemoOrders?"orders opted-in":"signal-only","\n",
 "Fixed lot 0.01 | positions ",OurPositions(),"/",MaxPositions(),"\n",
 "Trades ",statTrades," W ",statWins," L ",statLosses," WR ",DoubleToString(wr,1),"%\n",
 "Net ",DoubleToString(statNet,2)," PF ",DoubleToString(pf,2)," Avg ",DoubleToString(avg,2),"\n",
 "BUY ",statBuy," net ",DoubleToString(buyNet,2)," | SELL ",statSell," net ",DoubleToString(sellNet,2),"\n",
 "Runtime max DD ",DoubleToString(maxRuntimeDD,2),"% | ",statusText);
}
int OnInit()
{
 if(_Symbol!="EURUSD"||_Period!=PERIOD_M5||InpFixedLot!=0.01||InpATRStopMultiplier<=0||InpRewardRiskRatio<=0||InpMaxSpreadPoints<=0||InpDeviationPoints<0||InpBalancedMaxPositions<1||InpAggressiveMaxPositions<1||InpBalancedDailyLossPct<=0||InpAggressiveDailyLossPct<=0||InpAggressiveMaxDrawdownPct<=0||InpBreakEvenAtR<=0||InpTrailStartR<=0||InpTrailATRMultiplier<=0)
 {Print(EA_TAG,": invalid settings. Attach to EURUSD M5; fixed lot must be exactly 0.01.");return INIT_PARAMETERS_INCORRECT;}
 atrHandle=iATR(_Symbol,PERIOD_M5,14); if(atrHandle==INVALID_HANDLE){Print(EA_TAG,": ATR handle failed ",GetLastError());return INIT_FAILED;}
 if(!GlobalVariableCheck(DailyKey()))GlobalVariableSet(DailyKey(),AccountInfoDouble(ACCOUNT_EQUITY));
 dayStartEquity=GlobalVariableGet(DailyKey());equityPeak=AccountInfoDouble(ACCOUNT_EQUITY);
 trade.SetExpertMagicNumber(InpMagicNumber);trade.SetDeviationInPoints(InpDeviationPoints);trade.SetTypeFillingBySymbol(_Symbol);
 
 Stats();statusText=IsDemo()?"Ready; demo guard active":"Trading blocked: demo login required";Panel();return INIT_SUCCEEDED;
}
void OnDeinit(const int reason){if(atrHandle!=INVALID_HANDLE)IndicatorRelease(atrHandle); Comment("");}
void OnTradeTransaction(const MqlTradeTransaction &trans,const MqlTradeRequest &request,const MqlTradeResult &result){if(trans.type==TRADE_TRANSACTION_DEAL_ADD){Stats();Panel();}}
bool ReadStrategySignal(bool &buy,bool &sell,double &atr)
{
 buy=sell=false;MqlRates r[];ArraySetAsSeries(r,true);
 if(CopyRates(_Symbol,PERIOD_M5,1,35,r)!=35||!ReadATR(atr))return false;
 double resistance=-DBL_MAX,support=DBL_MAX;
 // Confirmed historical pivot levels only; the two bars on either side must exist.
 for(int i=3;i<30;i++)
 {
  if(r[i].high>r[i-1].high&&r[i].high>r[i-2].high&&r[i].high>=r[i+1].high&&r[i].high>=r[i+2].high)
    resistance=MathMax(resistance,r[i].high);
  if(r[i].low<r[i-1].low&&r[i].low<r[i-2].low&&r[i].low<=r[i+1].low&&r[i].low<=r[i+2].low)
    support=MathMin(support,r[i].low);
 }
 double tol=atr*0.20;
 // r[2] is the prior closed candle; r[1] is the breakout candle; r[0] is the retest candle.
 bool brokeUp=r[2].close<=resistance&&r[1].close>resistance;
 bool brokeDown=r[2].close>=support&&r[1].close<support;
 buy=brokeUp&&r[0].low<=resistance+tol&&r[0].close>resistance&&r[0].close>r[0].open;
 sell=brokeDown&&r[0].high>=support-tol&&r[0].close<support&&r[0].close<r[0].open;
 return true;
}
void OnTick()
{
 double eq=AccountInfoDouble(ACCOUNT_EQUITY);if(eq>equityPeak)equityPeak=eq;
 if(equityPeak>0){double dd=MathMax(0.0,(equityPeak-eq)/equityPeak*100.0);if(dd>maxRuntimeDD)maxRuntimeDD=dd;}
 ManagePositions();if(!NewBar())return;Stats();
 string why;if(!RiskAllowed(why)){statusText=why;Panel();return;}
 bool buy=false,sell=false;double atr=0;
 if(!ReadStrategySignal(buy,sell,atr)){statusText="Indicator data unavailable";Panel();return;}
 if(!buy&&!sell){statusText="No confirmed signal";Panel();return;}
 if(lastEntryBar==lastBar){statusText="Duplicate candle entry blocked";Panel();return;}
 if(!InpEnableDemoOrders){statusText=buy?"BUY signal; execution disabled":"SELL signal; execution disabled";Print(EA_TAG,": ",statusText);Panel();return;}
 if(!IsDemo()){statusText="Blocked: demo account required";Panel();return;}
 SendOrder(buy,atr);Panel();
}
