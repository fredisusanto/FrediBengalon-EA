//+------------------------------------------------------------------+
//| Fredi Bengalon Cenli Strategy                                                |
//| Robot MT5 strategi 3EMA Expert (EMA 8 / 21 / 125)               |
//| Dibuat untuk Fredi Susanto - DEMO / BACKTEST SAJA                |
//|                                                                  |
//| Aturan inti (dari materi publik Ms. Cenli Yani, Didimax):        |
//|  BUY : harga di atas EMA125 (tren) dan EMA8 > EMA21 (momentum), |
//|        pullback/koreksi ke area EMA8-EMA21, lalu candle          |
//|        konfirmasi bullish CLOSE. Baru entry.                     |
//|  SELL: harga di bawah EMA125 dan EMA8 < EMA21, pullback ke area |
//|        EMA8-EMA21, lalu candle konfirmasi bearish CLOSE.         |
//|  Urutan wajib: Tren -> Pullback -> Konfirmasi -> Entry.          |
//|  Jangan entry hanya karena harga menyentuh EMA.                  |
//|                                                                  |
//| CATATAN JUJUR: klaim "winrate/akurasi 90%" adalah klaim promosi  |
//| pembuat materi, BUKAN hasil terverifikasi robot ini. Wajib       |
//| backtest + forward-test demo dulu. Trading berisiko rugi.        |
//+------------------------------------------------------------------+
#property copyright "Fredi Bengalon Cenli Strategy (demo)"
#property version   "1.00"
#property strict
#property description "3EMA Expert: EMA8/21/125, tren-pullback-konfirmasi-entry. Demo/backtest saja, akun real terkunci."

#include <Trade\Trade.mqh>

//--- Parameter strategi
input group "=== Strategi 3EMA ==="
input ENUM_TIMEFRAMES InpEntryTF        = PERIOD_H1;   // Timeframe entry (intraday H1, scalping M30)
input ENUM_TIMEFRAMES InpTrendTF        = PERIOD_H4;   // Timeframe tren (intraday H4, scalping H1)
input bool            InpUseTrendTF     = true;        // Pakai filter tren timeframe besar
input int             InpEmaFast        = 8;           // EMA cepat (entry/timing)
input int             InpEmaMomentum    = 21;          // EMA momentum
input int             InpEmaTrend       = 125;         // EMA tren
input int             InpAtrPeriod      = 14;          // Periode ATR (filter pullback & SL)
input double          InpPullbackAtr    = 0.35;        // Toleransi pullback ke EMA8/21 (x ATR)
input int             InpPullbackBars   = 3;           // Candle pullback dicek berapa bar terakhir
input double          InpMinBodyRatio   = 0.45;        // Rasio body minimum candle konfirmasi (0-1)
input bool            InpRequireRejection = false;     // Wajib wick rejection / engulfing
input bool            InpAllowBuy       = true;        // Izinkan BUY
input bool            InpAllowSell      = true;        // Izinkan SELL

//--- Parameter risiko
input group "=== Risiko & Lot ==="
input double          InpRiskPercent    = 0.5;         // Risiko per trade (% saldo, 0 = lot tetap)
input double          InpFixedLot       = 0.01;        // Lot tetap bila risiko % = 0
input double          InpMaxLot         = 0.10;        // Lot maksimum (pengaman demo)
input double          InpSlAtrMult      = 1.5;         // Stop Loss = ATR x ini (dari harga entry)
input double          InpTpRiskReward   = 1.5;         // Take Profit = jarak SL x ini (RR)
input int             InpSlBufferPoints = 30;          // Buffer SL di luar swing (points)
input bool            InpUseSwingSl     = true;        // SL di luar swing pullback bila lebih jauh dari ATR
input bool            InpUseBreakeven    = true;       // Geser SL ke breakeven
input double          InpBeTriggerR     = 1.0;         // Breakeven setelah profit = R x jarak SL
input bool            InpUseTrailing     = false;      // Trailing stop berbasis ATR
input double          InpTrailAtrMult   = 1.0;         // Jarak trailing = ATR x ini
input int             InpMaxPositions   = 1;           // Maksimum posisi robot ini di simbol ini
input double          InpMaxDailyLossPct = 2.0;        // Stop entry bila rugi hari ini >= % saldo awal hari

//--- Parameter filter
input group "=== Filter ==="
input int             InpMaxSpreadPoints = 35;         // Spread maksimum (points), 0 = nonaktif
input bool            InpUseTradingHours = true;       // Pakai jam trading (waktu server broker)
input int             InpStartHour       = 7;          // Jam mulai server (0-23)
input int             InpEndHour         = 23;         // Jam selesai server (eksklusif, 0-23)
input int             InpMagic           = 20261228;   // Magic number
input int             InpSlippagePoints  = 20;         // Deviasi harga maksimum (points)

CTrade   trade;
int      hEmaFastEntry, hEmaMomEntry, hEmaTrendEntry;
int      hEmaFastTrend, hEmaMomTrend, hEmaTrendTrend;
int      hAtr;
datetime lastBarTime = 0;
double   dayStartBalance = 0.0;
int      dayOfYear = -1;

//+------------------------------------------------------------------+
int OnInit()
{
   //--- KUNCI DEMO: akun real ditolak. Strategy Tester tetap boleh.
   bool isTester = (bool)MQLInfoInteger(MQL_TESTER);
   long tradeMode = AccountInfoInteger(ACCOUNT_TRADE_MODE);
   if(!isTester && tradeMode != ACCOUNT_TRADE_MODE_DEMO)
   {
      Print("CenliStrategy: akun REAL terkunci. Robot ini demo/backtest saja. EA dihentikan.");
      return(INIT_FAILED);
   }
   if(InpEmaFast <= 0 || InpEmaMomentum <= InpEmaFast || InpEmaTrend <= InpEmaMomentum)
   {
      Print("CenliStrategy: periode EMA harus naik, contoh 8 < 21 < 125.");
      return(INIT_PARAMETERS_INCORRECT);
   }

   hEmaFastEntry  = iMA(_Symbol, InpEntryTF, InpEmaFast,     0, MODE_EMA, PRICE_CLOSE);
   hEmaMomEntry   = iMA(_Symbol, InpEntryTF, InpEmaMomentum, 0, MODE_EMA, PRICE_CLOSE);
   hEmaTrendEntry = iMA(_Symbol, InpEntryTF, InpEmaTrend,    0, MODE_EMA, PRICE_CLOSE);
   hEmaFastTrend  = iMA(_Symbol, InpTrendTF, InpEmaFast,     0, MODE_EMA, PRICE_CLOSE);
   hEmaMomTrend   = iMA(_Symbol, InpTrendTF, InpEmaMomentum, 0, MODE_EMA, PRICE_CLOSE);
   hEmaTrendTrend = iMA(_Symbol, InpTrendTF, InpEmaTrend,    0, MODE_EMA, PRICE_CLOSE);
   hAtr           = iATR(_Symbol, InpEntryTF, InpAtrPeriod);
   if(hEmaFastEntry == INVALID_HANDLE || hEmaMomEntry == INVALID_HANDLE ||
      hEmaTrendEntry == INVALID_HANDLE || hEmaFastTrend == INVALID_HANDLE ||
      hEmaMomTrend == INVALID_HANDLE || hEmaTrendTrend == INVALID_HANDLE ||
      hAtr == INVALID_HANDLE)
   {
      Print("CenliStrategy: gagal membuat handle indikator, error ", GetLastError());
      return(INIT_FAILED);
   }

   trade.SetExpertMagicNumber(InpMagic);
   trade.SetDeviationInPoints(InpSlippagePoints);
   trade.SetTypeFillingBySymbol(_Symbol);
   dayStartBalance = AccountInfoDouble(ACCOUNT_BALANCE);
   Print("CenliStrategy aktif (demo/tester) di ", _Symbol,
         " entryTF=", EnumToString(InpEntryTF), " trendTF=", EnumToString(InpTrendTF));
   return(INIT_SUCCEEDED);
}

//+------------------------------------------------------------------+
void OnDeinit(const int reason)
{
   IndicatorRelease(hEmaFastEntry);
   IndicatorRelease(hEmaMomEntry);
   IndicatorRelease(hEmaTrendEntry);
   IndicatorRelease(hEmaFastTrend);
   IndicatorRelease(hEmaMomTrend);
   IndicatorRelease(hEmaTrendTrend);
   IndicatorRelease(hAtr);
}

//+------------------------------------------------------------------+
//| Ambil satu nilai indikator pada shift tertentu                   |
//+------------------------------------------------------------------+
bool GetValue(const int handle, const int shift, double &value)
{
   double buf[];
   if(CopyBuffer(handle, 0, shift, 1, buf) != 1)
      return(false);
   value = buf[0];
   return(value != EMPTY_VALUE && value > 0.0);
}

//+------------------------------------------------------------------+
bool IsNewBar()
{
   datetime t = iTime(_Symbol, InpEntryTF, 0);
   if(t == 0 || t == lastBarTime)
      return(false);
   lastBarTime = t;
   return(true);
}

//+------------------------------------------------------------------+
bool TradingHoursOk()
{
   if(!InpUseTradingHours)
      return(true);
   MqlDateTime dt;
   TimeToStruct(TimeCurrent(), dt);
   if(InpStartHour <= InpEndHour)
      return(dt.hour >= InpStartHour && dt.hour < InpEndHour);
   return(dt.hour >= InpStartHour || dt.hour < InpEndHour); // melewati tengah malam
}

//+------------------------------------------------------------------+
bool SpreadOk()
{
   if(InpMaxSpreadPoints <= 0)
      return(true);
   long spread = SymbolInfoInteger(_Symbol, SYMBOL_SPREAD);
   return(spread <= InpMaxSpreadPoints);
}

//+------------------------------------------------------------------+
int CountPositions()
{
   int count = 0;
   for(int i = PositionsTotal() - 1; i >= 0; i--)
   {
      ulong ticket = PositionGetTicket(i);
      if(ticket == 0)
         continue;
      if(PositionGetString(POSITION_SYMBOL) == _Symbol &&
         PositionGetInteger(POSITION_MAGIC) == InpMagic)
         count++;
   }
   return(count);
}

//+------------------------------------------------------------------+
//| Batas rugi harian: saldo+profit berjalan vs saldo awal hari      |
//+------------------------------------------------------------------+
bool DailyLossOk()
{
   MqlDateTime dt;
   TimeToStruct(TimeCurrent(), dt);
   if(dt.day_of_year != dayOfYear)
   {
      dayOfYear = dt.day_of_year;
      dayStartBalance = AccountInfoDouble(ACCOUNT_BALANCE);
   }
   if(InpMaxDailyLossPct <= 0 || dayStartBalance <= 0)
      return(true);
   double equity = AccountInfoDouble(ACCOUNT_EQUITY);
   double lossPct = (dayStartBalance - equity) / dayStartBalance * 100.0;
   return(lossPct < InpMaxDailyLossPct);
}

//+------------------------------------------------------------------+
//| Tren timeframe besar: +1 bullish, -1 bearish, 0 netral           |
//+------------------------------------------------------------------+
int TrendDirection()
{
   double ema8, ema21, ema125, close1;
   if(!GetValue(hEmaFastTrend, 1, ema8) || !GetValue(hEmaMomTrend, 1, ema21) ||
      !GetValue(hEmaTrendTrend, 1, ema125))
      return(0);
   close1 = iClose(_Symbol, InpTrendTF, 1);
   if(close1 <= 0)
      return(0);
   if(close1 > ema125 && ema8 > ema21)
      return(1);
   if(close1 < ema125 && ema8 < ema21)
      return(-1);
   return(0);
}

//+------------------------------------------------------------------+
//| Pullback: dalam N bar terakhir harga menyentuh area EMA8/EMA21   |
//| (toleransi ATR) tanpa menembus EMA125 melawan tren.              |
//+------------------------------------------------------------------+
bool PullbackTouched(const int direction, const double atr)
{
   double tol = atr * InpPullbackAtr;
   for(int shift = 1; shift <= InpPullbackBars; shift++)
   {
      double ema8, ema21, ema125;
      if(!GetValue(hEmaFastEntry, shift, ema8) ||
         !GetValue(hEmaMomEntry, shift, ema21) ||
         !GetValue(hEmaTrendEntry, shift, ema125))
         continue;
      double high  = iHigh(_Symbol, InpEntryTF, shift);
      double low   = iLow(_Symbol, InpEntryTF, shift);
      double close = iClose(_Symbol, InpEntryTF, shift);
      if(direction > 0)
      {
         bool touched = (low <= MathMax(ema8, ema21) + tol) &&
                        (low >= MathMin(ema8, ema21) - tol);
         if(touched && close > ema125)
            return(true);
      }
      else
      {
         bool touched = (high >= MathMin(ema8, ema21) - tol) &&
                        (high <= MathMax(ema8, ema21) + tol);
         if(touched && close < ema125)
            return(true);
      }
   }
   return(false);
}

//+------------------------------------------------------------------+
//| Candle konfirmasi pada bar 1 (sudah CLOSE):                      |
//| searah tren, body cukup besar, close kembali melewati EMA8.      |
//| Opsional: rejection wick atau engulfing.                         |
//+------------------------------------------------------------------+
bool ConfirmationCandle(const int direction, const double ema8)
{
   double open1  = iOpen(_Symbol, InpEntryTF, 1);
   double high1  = iHigh(_Symbol, InpEntryTF, 1);
   double low1   = iLow(_Symbol, InpEntryTF, 1);
   double close1 = iClose(_Symbol, InpEntryTF, 1);
   double open2  = iOpen(_Symbol, InpEntryTF, 2);
   double close2 = iClose(_Symbol, InpEntryTF, 2);
   double range  = high1 - low1;
   if(range <= 0)
      return(false);
   double bodyRatio = MathAbs(close1 - open1) / range;
   if(bodyRatio < InpMinBodyRatio)
      return(false);

   if(direction > 0)
   {
      if(close1 <= open1 || close1 <= ema8)
         return(false);
      if(InpRequireRejection)
      {
         double lowerWick = MathMin(open1, close1) - low1;
         bool rejection = (lowerWick >= MathAbs(close1 - open1) * 0.5);
         bool engulfing = (close2 < open2 && close1 > open2 && open1 < close2);
         if(!rejection && !engulfing)
            return(false);
      }
      return(true);
   }
   else
   {
      if(close1 >= open1 || close1 >= ema8)
         return(false);
      if(InpRequireRejection)
      {
         double upperWick = high1 - MathMax(open1, close1);
         bool rejection = (upperWick >= MathAbs(close1 - open1) * 0.5);
         bool engulfing = (close2 > open2 && close1 < open2 && open1 > close2);
         if(!rejection && !engulfing)
            return(false);
      }
      return(true);
   }
}

//+------------------------------------------------------------------+
//| Swing pullback untuk SL                                          |
//+------------------------------------------------------------------+
double SwingPrice(const int direction)
{
   double result = 0.0;
   for(int shift = 1; shift <= InpPullbackBars + 2; shift++)
   {
      if(direction > 0)
      {
         double low = iLow(_Symbol, InpEntryTF, shift);
         if(result == 0.0 || low < result)
            result = low;
      }
      else
      {
         double high = iHigh(_Symbol, InpEntryTF, shift);
         if(high > result)
            result = high;
      }
   }
   return(result);
}

//+------------------------------------------------------------------+
//| Hitung lot dari risiko % dan jarak SL                            |
//+------------------------------------------------------------------+
double CalcLot(const double slDistance)
{
   double minLot  = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MIN);
   double maxLot  = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MAX);
   double lotStep = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_STEP);
   if(lotStep <= 0)
      lotStep = 0.01;

   double lot = InpFixedLot;
   if(InpRiskPercent > 0 && slDistance > 0)
   {
      double tickValue = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_VALUE);
      double tickSize  = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_SIZE);
      if(tickValue > 0 && tickSize > 0)
      {
         double riskMoney = AccountInfoDouble(ACCOUNT_BALANCE) * InpRiskPercent / 100.0;
         double lossPerLot = slDistance / tickSize * tickValue;
         if(lossPerLot > 0)
            lot = riskMoney / lossPerLot;
      }
   }
   lot = MathMin(lot, InpMaxLot);
   lot = MathFloor(lot / lotStep) * lotStep;
   lot = MathMax(lot, minLot);
   lot = MathMin(lot, maxLot);
   return(NormalizeDouble(lot, 2));
}

//+------------------------------------------------------------------+
bool OpenTrade(const int direction, const double atr)
{
   double ask = SymbolInfoDouble(_Symbol, SYMBOL_ASK);
   double bid = SymbolInfoDouble(_Symbol, SYMBOL_BID);
   double price = (direction > 0 ? ask : bid);
   if(price <= 0)
      return(false);

   double slDistance = atr * InpSlAtrMult;
   double sl = (direction > 0 ? price - slDistance : price + slDistance);

   if(InpUseSwingSl)
   {
      double swing = SwingPrice(direction);
      double buffer = InpSlBufferPoints * _Point;
      if(direction > 0 && swing > 0)
         sl = MathMin(sl, swing - buffer);
      if(direction < 0 && swing > 0)
         sl = MathMax(sl, swing + buffer);
      slDistance = MathAbs(price - sl);
   }

   //--- Hormati jarak minimum broker (stops level)
   long stopsLevel = SymbolInfoInteger(_Symbol, SYMBOL_TRADE_STOPS_LEVEL);
   double minDistance = stopsLevel * _Point;
   if(slDistance < minDistance)
   {
      slDistance = minDistance;
      sl = (direction > 0 ? price - slDistance : price + slDistance);
   }

   double tpDistance = slDistance * InpTpRiskReward;
   double tp = (direction > 0 ? price + tpDistance : price - tpDistance);
   sl = NormalizeDouble(sl, _Digits);
   tp = NormalizeDouble(tp, _Digits);
   double lot = CalcLot(slDistance);

   bool ok = false;
   string comment = (direction > 0 ? "Cenli 3EMA BUY" : "Cenli 3EMA SELL");
   if(direction > 0)
      ok = trade.Buy(lot, _Symbol, 0.0, sl, tp, comment);
   else
      ok = trade.Sell(lot, _Symbol, 0.0, sl, tp, comment);

   if(ok)
      Print(comment, " lot=", DoubleToString(lot, 2),
            " harga=", DoubleToString(price, _Digits),
            " SL=", DoubleToString(sl, _Digits),
            " TP=", DoubleToString(tp, _Digits));
   else
      Print("CenliStrategy: order gagal, retcode=", trade.ResultRetcode(),
            " ", trade.ResultRetcodeDescription());
   return(ok);
}

//+------------------------------------------------------------------+
//| Breakeven + trailing untuk posisi robot ini                      |
//+------------------------------------------------------------------+
void ManagePositions(const double atr)
{
   if(!InpUseBreakeven && !InpUseTrailing)
      return;
   double bid = SymbolInfoDouble(_Symbol, SYMBOL_BID);
   double ask = SymbolInfoDouble(_Symbol, SYMBOL_ASK);
   long stopsLevel = SymbolInfoInteger(_Symbol, SYMBOL_TRADE_STOPS_LEVEL);
   double minDistance = stopsLevel * _Point;

   for(int i = PositionsTotal() - 1; i >= 0; i--)
   {
      ulong ticket = PositionGetTicket(i);
      if(ticket == 0)
         continue;
      if(PositionGetString(POSITION_SYMBOL) != _Symbol ||
         PositionGetInteger(POSITION_MAGIC) != InpMagic)
         continue;

      long   type      = PositionGetInteger(POSITION_TYPE);
      double openPrice = PositionGetDouble(POSITION_PRICE_OPEN);
      double curSl     = PositionGetDouble(POSITION_SL);
      double curTp     = PositionGetDouble(POSITION_TP);
      double newSl     = curSl;

      if(type == POSITION_TYPE_BUY)
      {
         double slDistance = (curSl > 0 && curSl < openPrice) ? (openPrice - curSl) : 0.0;
         if(InpUseBreakeven && slDistance > 0 &&
            bid - openPrice >= slDistance * InpBeTriggerR && curSl < openPrice)
            newSl = openPrice;
         if(InpUseTrailing && atr > 0)
         {
            double trailSl = bid - atr * InpTrailAtrMult;
            if(trailSl > newSl && bid - trailSl >= minDistance)
               newSl = trailSl;
         }
         if(newSl > curSl && bid - newSl >= minDistance)
            trade.PositionModify(ticket, NormalizeDouble(newSl, _Digits), curTp);
      }
      else if(type == POSITION_TYPE_SELL)
      {
         double slDistance = (curSl > 0 && curSl > openPrice) ? (curSl - openPrice) : 0.0;
         if(InpUseBreakeven && slDistance > 0 &&
            openPrice - ask >= slDistance * InpBeTriggerR && (curSl == 0 || curSl > openPrice))
            newSl = openPrice;
         if(InpUseTrailing && atr > 0)
         {
            double trailSl = ask + atr * InpTrailAtrMult;
            if((newSl == 0 || trailSl < newSl) && trailSl - ask >= minDistance)
               newSl = trailSl;
         }
         if(newSl > 0 && (curSl == 0 || newSl < curSl) && newSl - ask >= minDistance)
            trade.PositionModify(ticket, NormalizeDouble(newSl, _Digits), curTp);
      }
   }
}

//+------------------------------------------------------------------+
void OnTick()
{
   double atr;
   if(!GetValue(hAtr, 1, atr))
      return;
   ManagePositions(atr);

   if(!IsNewBar())
      return; // keputusan hanya sekali per candle entry, setelah candle konfirmasi CLOSE

   if(CountPositions() >= InpMaxPositions)
      return;
   if(!TradingHoursOk() || !SpreadOk() || !DailyLossOk())
      return;

   double ema8, ema21, ema125;
   if(!GetValue(hEmaFastEntry, 1, ema8) || !GetValue(hEmaMomEntry, 1, ema21) ||
      !GetValue(hEmaTrendEntry, 1, ema125))
      return;
   double close1 = iClose(_Symbol, InpEntryTF, 1);
   if(close1 <= 0)
      return;

   int trendTfDir = InpUseTrendTF ? TrendDirection() : 0;

   //--- BUY: tren naik, momentum naik, pullback, konfirmasi bullish
   if(InpAllowBuy && close1 > ema125 && ema8 > ema21 &&
      (!InpUseTrendTF || trendTfDir > 0) &&
      PullbackTouched(1, atr) && ConfirmationCandle(1, ema8))
   {
      OpenTrade(1, atr);
      return;
   }

   //--- SELL: tren turun, momentum turun, pullback, konfirmasi bearish
   if(InpAllowSell && close1 < ema125 && ema8 < ema21 &&
      (!InpUseTrendTF || trendTfDir < 0) &&
      PullbackTouched(-1, atr) && ConfirmationCandle(-1, ema8))
   {
      OpenTrade(-1, atr);
      return;
   }
}
//+------------------------------------------------------------------+
