//+------------------------------------------------------------------+
//| Pips in Blue AI - Demo-first MT5 scalping Expert Advisor          |
//| Attach one instance to each symbol chart you want to trade.       |
//| Default: demo accounts only. No martingale or grid recovery.      |
//+------------------------------------------------------------------+
#property strict
#property version   "0.1.0"
#property description "Demo-first EMA/RSI/ATR scalper with spread and daily-loss guards."

#include <Trade/Trade.mqh>

input bool            AllowLiveTrading       = false;   // Must be explicitly enabled for live accounts
input ENUM_TIMEFRAMES SignalTimeframe        = PERIOD_M1;
input int             FastEMAPeriod           = 9;
input int             SlowEMAPeriod           = 21;
input int             RSIPeriod               = 7;
input double          BuyRSIMin               = 52.0;
input double          SellRSIMax              = 48.0;
input int             ATRPeriod               = 14;
input double          ATRStopMultiplier       = 1.5;
input double          RewardRiskRatio         = 1.2;
input double          RiskPercent             = 0.25;    // Risk per trade as % of equity
input double          MaxDailyLossPercent     = 2.0;     // Stop opening trades after this daily equity loss
input int             MaxSpreadPoints         = 30;      // Broker points, tune per instrument
input ulong           MagicNumber             = 6120601;
input int             DeviationPoints         = 10;

CTrade trade;
int fastHandle = INVALID_HANDLE;
int slowHandle = INVALID_HANDLE;
int rsiHandle  = INVALID_HANDLE;
int atrHandle  = INVALID_HANDLE;
datetime lastBarTime = 0;
int trackedDay = -1;
double dayStartEquity = 0.0;

int VolumeDigits(double step)
{
   int digits = 0;
   while(digits < 8 && MathAbs(step - NormalizeDouble(step, digits)) > 1e-10)
      digits++;
   return digits;
}

bool IsNewBar()
{
   datetime current = iTime(_Symbol, SignalTimeframe, 0);
   if(current == 0 || current == lastBarTime) return false;
   lastBarTime = current;
   return true;
}

void RefreshDailyBaseline()
{
   MqlDateTime now;
   TimeToStruct(TimeCurrent(), now);
   if(now.day_of_year != trackedDay)
   {
      trackedDay = now.day_of_year;
      dayStartEquity = AccountInfoDouble(ACCOUNT_EQUITY);
   }
}

bool DailyLossLimitReached()
{
   RefreshDailyBaseline();
   if(dayStartEquity <= 0.0) return true;
   double equity = AccountInfoDouble(ACCOUNT_EQUITY);
   double lossPct = 100.0 * (dayStartEquity - equity) / dayStartEquity;
   return lossPct >= MaxDailyLossPercent;
}

double CalculateVolume(double entry, double stop)
{
   double equity = AccountInfoDouble(ACCOUNT_EQUITY);
   double riskMoney = equity * RiskPercent / 100.0;
   double tickSize = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_SIZE);
   double tickValue = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_VALUE);
   double step = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_STEP);
   double minVol = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MIN);
   double maxVol = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MAX);

   if(tickSize <= 0 || tickValue <= 0 || step <= 0) return 0.0;
   double lossPerLot = (MathAbs(entry - stop) / tickSize) * tickValue;
   if(lossPerLot <= 0) return 0.0;

   double volume = riskMoney / lossPerLot;
   volume = MathFloor(volume / step) * step;
   volume = MathMin(volume, maxVol);

   // Do not round up to broker minimum if that would exceed the chosen risk.
   if(volume < minVol) return 0.0;
   return NormalizeDouble(volume, VolumeDigits(step));
}

bool ReadSignal(bool &buySignal, bool &sellSignal, double &atrValue)
{
   buySignal = false;
   sellSignal = false;
   double fast[], slow[], rsi[], atr[];
   ArrayResize(fast, 3);
   ArrayResize(slow, 3);
   ArrayResize(rsi, 3);
   ArrayResize(atr, 3);
   ArraySetAsSeries(fast, true);
   ArraySetAsSeries(slow, true);
   ArraySetAsSeries(rsi, true);
   ArraySetAsSeries(atr, true);

   if(CopyBuffer(fastHandle, 0, 0, 3, fast) < 3) return false;
   if(CopyBuffer(slowHandle, 0, 0, 3, slow) < 3) return false;
   if(CopyBuffer(rsiHandle, 0, 0, 3, rsi) < 3) return false;
   if(CopyBuffer(atrHandle, 0, 0, 3, atr) < 3) return false;

   atrValue = atr[1];
   // Use closed candles: [2] is the prior closed bar, [1] the latest closed bar.
   buySignal  = (fast[2] <= slow[2] && fast[1] > slow[1] && rsi[1] >= BuyRSIMin);
   sellSignal = (fast[2] >= slow[2] && fast[1] < slow[1] && rsi[1] <= SellRSIMax);
   return true;
}

int OnInit()
{
   if(FastEMAPeriod <= 0 || SlowEMAPeriod <= FastEMAPeriod ||
      RSIPeriod <= 0 || ATRPeriod <= 0 || RiskPercent <= 0 ||
      MaxDailyLossPercent <= 0 || ATRStopMultiplier <= 0 || RewardRiskRatio <= 0)
      return INIT_PARAMETERS_INCORRECT;

   fastHandle = iMA(_Symbol, SignalTimeframe, FastEMAPeriod, 0, MODE_EMA, PRICE_CLOSE);
   slowHandle = iMA(_Symbol, SignalTimeframe, SlowEMAPeriod, 0, MODE_EMA, PRICE_CLOSE);
   rsiHandle  = iRSI(_Symbol, SignalTimeframe, RSIPeriod, PRICE_CLOSE);
   atrHandle  = iATR(_Symbol, SignalTimeframe, ATRPeriod);

   if(fastHandle == INVALID_HANDLE || slowHandle == INVALID_HANDLE ||
      rsiHandle == INVALID_HANDLE || atrHandle == INVALID_HANDLE)
      return INIT_FAILED;

   trade.SetExpertMagicNumber(MagicNumber);
   trade.SetDeviationInPoints(DeviationPoints);
   trade.SetTypeFillingBySymbol(_Symbol);
   RefreshDailyBaseline();

   if(!AllowLiveTrading && AccountInfoInteger(ACCOUNT_TRADE_MODE) == ACCOUNT_TRADE_MODE_REAL)
      Print("Pips in Blue: LIVE ACCOUNT DETECTED. Trading is blocked because AllowLiveTrading=false.");

   Print("Pips in Blue scalper initialized on ", _Symbol,
         ". Demo-first mode. This is not HFT and has not been forward-tested.");
   return INIT_SUCCEEDED;
}

void OnDeinit(const int reason)
{
   if(fastHandle != INVALID_HANDLE) IndicatorRelease(fastHandle);
   if(slowHandle != INVALID_HANDLE) IndicatorRelease(slowHandle);
   if(rsiHandle  != INVALID_HANDLE) IndicatorRelease(rsiHandle);
   if(atrHandle  != INVALID_HANDLE) IndicatorRelease(atrHandle);
}

void OnTick()
{
   if(!TerminalInfoInteger(TERMINAL_CONNECTED) ||
      !MQLInfoInteger(MQL_TRADE_ALLOWED) ||
      !TerminalInfoInteger(TERMINAL_TRADE_ALLOWED))
      return;

   long accountMode = AccountInfoInteger(ACCOUNT_TRADE_MODE);
   if(accountMode == ACCOUNT_TRADE_MODE_REAL && !AllowLiveTrading)
      return;

   if(!IsNewBar()) return;
   if(DailyLossLimitReached()) return;
   if(PositionSelect(_Symbol)) return; // One position per symbol; no stacking.

   MqlTick tick;
   if(!SymbolInfoTick(_Symbol, tick)) return;
   double point = SymbolInfoDouble(_Symbol, SYMBOL_POINT);
   if(point <= 0) return;
   int spreadPoints = (int)MathRound((tick.ask - tick.bid) / point);
   if(spreadPoints > MaxSpreadPoints) return;

   bool buySignal, sellSignal;
   double atrValue;
   if(!ReadSignal(buySignal, sellSignal, atrValue) || atrValue <= 0) return;
   if(!buySignal && !sellSignal) return;

   int stopsLevel = (int)SymbolInfoInteger(_Symbol, SYMBOL_TRADE_STOPS_LEVEL);
   double minStop = (stopsLevel + 2) * point;
   double stopDistance = MathMax(atrValue * ATRStopMultiplier, minStop);
   int digits = (int)SymbolInfoInteger(_Symbol, SYMBOL_DIGITS);

   if(buySignal)
   {
      double entry = tick.ask;
      double sl = NormalizeDouble(entry - stopDistance, digits);
      double tp = NormalizeDouble(entry + stopDistance * RewardRiskRatio, digits);
      double volume = CalculateVolume(entry, sl);
      if(volume <= 0) { Print("Trade skipped: calculated volume is below broker minimum."); return; }
      if(!trade.Buy(volume, _Symbol, 0.0, sl, tp, "PipsInBlue EMA-RSI scalp"))
         Print("Buy rejected: ", trade.ResultRetcode(), " ", trade.ResultRetcodeDescription());
   }
   else if(sellSignal)
   {
      double entry = tick.bid;
      double sl = NormalizeDouble(entry + stopDistance, digits);
      double tp = NormalizeDouble(entry - stopDistance * RewardRiskRatio, digits);
      double volume = CalculateVolume(entry, sl);
      if(volume <= 0) { Print("Trade skipped: calculated volume is below broker minimum."); return; }
      if(!trade.Sell(volume, _Symbol, 0.0, sl, tp, "PipsInBlue EMA-RSI scalp"))
         Print("Sell rejected: ", trade.ResultRetcode(), " ", trade.ResultRetcodeDescription());
   }
}
