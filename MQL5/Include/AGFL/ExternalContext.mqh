//+------------------------------------------------------------------+
//| ExternalContext.mqh                                              |
//| Optional symbol-relative SMT and USD/yield context. No news feed. |
//+------------------------------------------------------------------+
#ifndef AGFL_EXTERNAL_CONTEXT_MQH
#define AGFL_EXTERNAL_CONTEXT_MQH

bool AGFL_LoadReference(const string symbol,ENUM_TIMEFRAMES tf,MqlRates &r[])
  {
   if(StringLen(symbol)<1) return false;
   if(!SymbolSelect(symbol,true)) return false;
   ArraySetAsSeries(r,true);
   return (CopyRates(symbol,tf,0,40,r)>=30);
  }

// Positive correlation assumed: +1 bullish SMT for gold, -1 bearish SMT.
// Reference must be a user-selected, positively correlated instrument.
int AGFL_EvaluateSMT(const string referenceSymbol)
  {
   MqlRates gold[],ref[];
   if(!AGFL_LoadReference(_Symbol,PERIOD_M15,gold)) return 0;
   if(!AGFL_LoadReference(referenceSymbol,PERIOD_M15,ref)) return 0;
   double goldHigh=-DBL_MAX,goldLow=DBL_MAX;
   double refHigh=-DBL_MAX,refLow=DBL_MAX;
   for(int i=2;i<22;i++)
     {
      goldHigh=MathMax(goldHigh,gold[i].high);
      goldLow=MathMin(goldLow,gold[i].low);
      refHigh=MathMax(refHigh,ref[i].high);
      refLow=MathMin(refLow,ref[i].low);
     }
   bool goldHH=(gold[1].high>goldHigh);
   bool refHH=(ref[1].high>refHigh);
   bool goldLL=(gold[1].low<goldLow);
   bool refLL=(ref[1].low<refLow);
   if(goldHH && !refHH) return -1;
   if(goldLL && !refLL) return 1;
   return 0;
  }

int AGFL_ReferenceTrend(const string symbol)
  {
   MqlRates r[];
   if(!AGFL_LoadReference(symbol,PERIOD_H1,r)) return 0;
   double oldClose=r[21].close;
   if(oldClose<=0.0) return 0;
   double change=(r[1].close-oldClose)/oldClose;
   if(change>0.001) return 1;
   if(change< -0.001) return -1;
   return 0;
  }

// Both references are interpreted as inverse gold context.
// Returns +1 bullish gold context, -1 bearish, 0 neutral/unavailable/conflicting.
int AGFL_EvaluateUsdYieldContext(const string usdSymbol,const string yieldSymbol)
  {
   if(StringLen(usdSymbol)<1 || StringLen(yieldSymbol)<1) return 0;
   int usd=AGFL_ReferenceTrend(usdSymbol);
   int yieldTrend=AGFL_ReferenceTrend(yieldSymbol);
   if(usd==0 || yieldTrend==0 || usd!=yieldTrend) return 0;
   return -usd;
  }

#endif
//+------------------------------------------------------------------+
