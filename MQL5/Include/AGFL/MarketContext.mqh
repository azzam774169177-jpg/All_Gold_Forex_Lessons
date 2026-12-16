//+------------------------------------------------------------------+
//| MarketContext.mqh                                                |
//| Reusable quantitative and range-context tools.                   |
//+------------------------------------------------------------------+
#ifndef AGFL_MARKET_CONTEXT_MQH
#define AGFL_MARKET_CONTEXT_MQH

double AGFL_CalcRSI(MqlRates &r[],int from,int period)
  {
   if(period<2) return 50.0;
   double gains=0.0,losses=0.0;
   for(int i=from;i<from+period;i++)
     {
      double d=r[i].close-r[i+1].close;
      if(d>0.0) gains+=d;
      else losses-=d;
     }
   if(losses<=0.0) return 100.0;
   double rs=(gains/period)/(losses/period);
   return 100.0-(100.0/(1.0+rs));
  }

bool AGFL_Bollinger(MqlRates &r[],int from,int period,double deviations,
                    double &middle,double &upper,double &lower)
  {
   if(period<2) return false;
   middle=0.0;
   for(int i=from;i<from+period;i++) middle+=r[i].close;
   middle/=(double)period;
   double variance=0.0;
   for(int i=from;i<from+period;i++)
     {
      double d=r[i].close-middle;
      variance+=d*d;
     }
   double sd=MathSqrt(variance/(double)period);
   upper=middle+deviations*sd;
   lower=middle-deviations*sd;
   return true;
  }

bool AGFL_EqualHighs(MqlRates &r[],int from,int count,double tolerance)
  {
   if(count<3) return false;
   double highest=-DBL_MAX,second=-DBL_MAX;
   for(int i=from;i<from+count;i++)
     {
      double v=r[i].high;
      if(v>highest) { second=highest; highest=v; }
      else if(v>second) second=v;
     }
   return (second>-DBL_MAX && MathAbs(highest-second)<=tolerance);
  }

bool AGFL_EqualLows(MqlRates &r[],int from,int count,double tolerance)
  {
   if(count<3) return false;
   double lowest=DBL_MAX,second=DBL_MAX;
   for(int i=from;i<from+count;i++)
     {
      double v=r[i].low;
      if(v<lowest) { second=lowest; lowest=v; }
      else if(v<second) second=v;
     }
   return (second<DBL_MAX && MathAbs(second-lowest)<=tolerance);
  }

double AGFL_RangePosition(MqlRates &r[],int from,int count)
  {
   double high=-DBL_MAX,low=DBL_MAX;
   for(int i=from;i<from+count;i++)
     {
      high=MathMax(high,r[i].high);
      low=MathMin(low,r[i].low);
     }
   double width=high-low;
   if(width<=_Point) return 0.5;
   return (r[1].close-low)/width;
  }

bool AGFL_PreviousDayLevels(double &dayHigh,double &dayLow)
  {
   dayHigh=iHigh(_Symbol,PERIOD_D1,1);
   dayLow=iLow(_Symbol,PERIOD_D1,1);
   return (dayHigh>dayLow && dayLow>0.0);
  }

#endif
//+------------------------------------------------------------------+
