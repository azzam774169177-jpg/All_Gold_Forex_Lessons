//+------------------------------------------------------------------+
//| StrategyEngines.mqh                                              |
//| 18 rule-based research engines. Analysis only; no order functions|
//+------------------------------------------------------------------+
#ifndef AGFL_STRATEGY_ENGINES_MQH
#define AGFL_STRATEGY_ENGINES_MQH

#define AGFL_ENGINE_COUNT 18

double AGFL_Range(MqlRates &r[],int i)
  { return MathMax(r[i].high-r[i].low,_Point); }
double AGFL_Body(MqlRates &r[],int i)
  { return MathAbs(r[i].close-r[i].open); }
bool AGFL_Bull(MqlRates &r[],int i)
  { return r[i].close>r[i].open; }
bool AGFL_Bear(MqlRates &r[],int i)
  { return r[i].close<r[i].open; }

double AGFL_Highest(MqlRates &r[],int from,int count)
  {
   double v=-DBL_MAX;
   for(int i=from;i<from+count;i++) v=MathMax(v,r[i].high);
   return v;
  }
double AGFL_Lowest(MqlRates &r[],int from,int count)
  {
   double v=DBL_MAX;
   for(int i=from;i<from+count;i++) v=MathMin(v,r[i].low);
   return v;
  }
double AGFL_SMA(MqlRates &r[],int from,int count)
  {
   double s=0.0;
   for(int i=from;i<from+count;i++) s+=r[i].close;
   return s/count;
  }
double AGFL_ATR(MqlRates &r[],int from,int count)
  {
   double s=0.0;
   for(int i=from;i<from+count;i++)
     {
      double prev=r[i+1].close;
      double tr=MathMax(r[i].high-r[i].low,
                 MathMax(MathAbs(r[i].high-prev),MathAbs(r[i].low-prev)));
      s+=tr;
     }
   return s/count;
  }
double AGFL_VWAP(MqlRates &r[],int from,int count)
  {
   double pv=0.0,vol=0.0;
   for(int i=from;i<from+count;i++)
     {
      double tp=(r[i].high+r[i].low+r[i].close)/3.0;
      double v=(double)MathMax((long)1,r[i].tick_volume);
      pv+=tp*v; vol+=v;
     }
   return (vol>0.0 ? pv/vol : r[from].close);
  }

// Returns -1 SELL, 0 WAIT/no setup, +1 BUY.
// Rates must be series arrays: [0] forming bar, [1] last closed bar.
int AGFL_EvaluateEngine(const int id,MqlRates &r[],const int n)
  {
   if(n<40 || id<1 || id>AGFL_ENGINE_COUNT) return 0;
   double c=r[1].close, o=r[1].open;
   double hi=AGFL_Highest(r,2,20), lo=AGFL_Lowest(r,2,20);
   double atr=AGFL_ATR(r,1,14);
   if(atr<=_Point) return 0;

   switch(id)
     {
      case 1: // Trend continuation: aligned short/long means + directional close
        {
         double fast=AGFL_SMA(r,1,8),slow=AGFL_SMA(r,1,26);
         if(fast>slow && AGFL_Bull(r,1) && c>r[2].close) return 1;
         if(fast<slow && AGFL_Bear(r,1) && c<r[2].close) return -1;
         break;
        }
      case 2: // Breakout + retest of recent range
        {
         double level=AGFL_Highest(r,3,12);
         if(r[2].close>level && r[1].low<=level+atr*0.15 && c>level && AGFL_Bull(r,1)) return 1;
         level=AGFL_Lowest(r,3,12);
         if(r[2].close<level && r[1].high>=level-atr*0.15 && c<level && AGFL_Bear(r,1)) return -1;
         break;
        }
      case 3: // Liquidity sweep and close back inside
        {
         double priorLow=AGFL_Lowest(r,3,12),priorHigh=AGFL_Highest(r,3,12);
         bool equalLows=AGFL_EqualLows(r,3,20,atr*0.08);
         bool equalHighs=AGFL_EqualHighs(r,3,20,atr*0.08);
         if((r[2].low<priorLow || (equalLows && r[2].low<AGFL_Lowest(r,3,20))) &&
            c>priorLow && AGFL_Bull(r,1)) return 1;
         if((r[2].high>priorHigh || (equalHighs && r[2].high>AGFL_Highest(r,3,20))) &&
            c<priorHigh && AGFL_Bear(r,1)) return -1;
         break;
        }
      case 4: // Structure break with displacement
        {
         double body=AGFL_Body(r,1);
         if(c>AGFL_Highest(r,2,8) && AGFL_Bull(r,1) && body>atr*0.55) return 1;
         if(c<AGFL_Lowest(r,2,8) && AGFL_Bear(r,1) && body>atr*0.55) return -1;
         break;
        }
      case 5: // Order-block proxy retest: prior opposite candle then reclaim
        {
         if(AGFL_Bear(r,3) && r[1].low<=r[3].high && c>r[3].high && AGFL_Bull(r,1)) return 1;
         if(AGFL_Bull(r,3) && r[1].high>=r[3].low && c<r[3].low && AGFL_Bear(r,1)) return -1;
         break;
        }
      case 6: // Three-candle fair-value-gap retracement
        {
         if(r[3].high<r[1].low && r[2].close>r[2].open && c>r[3].high && c<r[1].low+atr*0.25) return 1;
         if(r[3].low>r[1].high && r[2].close<r[2].open && c<r[3].low && c>r[1].high-atr*0.25) return -1;
         break;
        }
      case 7: // OB/FVG overlap proxy
        {
         bool bullGap=(r[4].high<r[2].low);
         bool bearGap=(r[4].low>r[2].high);
         if(bullGap && AGFL_Bear(r,3) && r[1].low<=r[3].high && c>r[3].high) return 1;
         if(bearGap && AGFL_Bull(r,3) && r[1].high>=r[3].low && c<r[3].low) return -1;
         break;
        }
      case 8: // Recent intraday range breakout; session boundaries need broker-time calibration
        {
         double rh=AGFL_Highest(r,2,30),rl=AGFL_Lowest(r,2,30);
         if(c>rh && AGFL_Bull(r,1) && AGFL_Body(r,1)>atr*0.4) return 1;
         if(c<rl && AGFL_Bear(r,1) && AGFL_Body(r,1)>atr*0.4) return -1;
         break;
        }
      case 9: // London-session momentum window (server-time dependent)
        {
         MqlDateTime tm; TimeToStruct(r[1].time,tm);
         if(tm.hour>=8 && tm.hour<11)
           {
            if(AGFL_Bull(r,1) && c>AGFL_Highest(r,2,10)) return 1;
            if(AGFL_Bear(r,1) && c<AGFL_Lowest(r,2,10)) return -1;
           }
         break;
        }
      case 10: // New York-session momentum window (server-time dependent)
        {
         MqlDateTime tm; TimeToStruct(r[1].time,tm);
         if(tm.hour>=13 && tm.hour<17)
           {
            if(AGFL_Bull(r,1) && c>AGFL_Highest(r,2,10)) return 1;
            if(AGFL_Bear(r,1) && c<AGFL_Lowest(r,2,10)) return -1;
           }
         break;
        }
      case 11: // VWAP mean reversion proxy; only when range is compressed
        {
         double vw=AGFL_VWAP(r,1,24);
         double range=AGFL_Highest(r,1,20)-AGFL_Lowest(r,1,20);
         double rsi=AGFL_CalcRSI(r,1,14);
         double bbMid=0.0,bbUpper=0.0,bbLower=0.0;
         AGFL_Bollinger(r,1,20,2.0,bbMid,bbUpper,bbLower);
         if(range<atr*12.0 && rsi<38.0 && r[1].low<MathMin(vw,bbLower+atr*0.15) &&
            c>vw && AGFL_Bull(r,1)) return 1;
         if(range<atr*12.0 && rsi>62.0 && r[1].high>MathMax(vw,bbUpper-atr*0.15) &&
            c<vw && AGFL_Bear(r,1)) return -1;
         break;
        }
      case 12: // Volatility expansion with directional close
        {
         double oldAtr=AGFL_ATR(r,15,14);
         if(atr>oldAtr*1.25 && AGFL_Bull(r,1) && AGFL_Body(r,1)>atr*0.5) return 1;
         if(atr>oldAtr*1.25 && AGFL_Bear(r,1) && AGFL_Body(r,1)>atr*0.5) return -1;
         break;
        }
      case 13: // Tick-volume confirmation against recent average
        {
         double avg=0.0;
         for(int i=2;i<22;i++) avg+=(double)r[i].tick_volume;
         avg/=20.0;
         if((double)r[1].tick_volume>avg*1.3 && AGFL_Bull(r,1) && c>r[2].high) return 1;
         if((double)r[1].tick_volume>avg*1.3 && AGFL_Bear(r,1) && c<r[2].low) return -1;
         break;
        }
      case 14: // SMT divergence requires a second correlated symbol; unavailable in single-symbol build
         return 0;
      case 15: // USD/yield macro context requires external validated feeds; unavailable here
         return 0;
      case 16: // Exhaustion reversal after extended directional run and rejection
        {
         int up=0,dn=0;
         for(int i=2;i<9;i++) { if(AGFL_Bull(r,i)) up++; if(AGFL_Bear(r,i)) dn++; }
         double rsi=AGFL_CalcRSI(r,1,14);
         if(up>=5 && rsi>68.0 && r[1].high>AGFL_Highest(r,2,8) &&
            AGFL_Bear(r,1) && AGFL_Body(r,1)>atr*0.35) return -1;
         if(dn>=5 && rsi<32.0 && r[1].low<AGFL_Lowest(r,2,8) &&
            AGFL_Bull(r,1) && AGFL_Body(r,1)>atr*0.35) return 1;
         break;
        }
      case 17: // False breakout trap: close back within prior range
        {
         double top=AGFL_Highest(r,3,12),bottom=AGFL_Lowest(r,3,12);
         if(r[2].high>top && c<top && AGFL_Bear(r,1)) return -1;
         if(r[2].low<bottom && c>bottom && AGFL_Bull(r,1)) return 1;
         break;
        }
      case 18: // Pullback continuation: trend filter plus retrace and reclaim
        {
         double fast=AGFL_SMA(r,2,8),slow=AGFL_SMA(r,2,26);
         if(fast>slow && r[1].low<=fast && c>fast && AGFL_Bull(r,1)) return 1;
         if(fast<slow && r[1].high>=fast && c<fast && AGFL_Bear(r,1)) return -1;
         break;
        }
     }
   return 0;
  }
#endif
//+------------------------------------------------------------------+
