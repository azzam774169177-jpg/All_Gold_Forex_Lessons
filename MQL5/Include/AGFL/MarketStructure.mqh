//+------------------------------------------------------------------+
//| MarketStructure.mqh                                              |
//| Confirmed swing levels, BOS and liquidity-sweep confirmation.    |
//+------------------------------------------------------------------+
#ifndef AGFL_MARKET_STRUCTURE_MQH
#define AGFL_MARKET_STRUCTURE_MQH

bool AGFL_FindLastSwingHigh(MqlRates &r[],int n,int &index,double &level)
  {
   index=-1; level=0.0;
   int limit=n-3;
   if(limit>80) limit=80;
   for(int i=3;i<limit;i++)
     {
      if(r[i].high>r[i-1].high && r[i].high>r[i-2].high &&
         r[i].high>r[i+1].high && r[i].high>r[i+2].high)
        { index=i; level=r[i].high; return true; }
     }
   return false;
  }

bool AGFL_FindLastSwingLow(MqlRates &r[],int n,int &index,double &level)
  {
   index=-1; level=0.0;
   int limit=n-3;
   if(limit>80) limit=80;
   for(int i=3;i<limit;i++)
     {
      if(r[i].low<r[i-1].low && r[i].low<r[i-2].low &&
         r[i].low<r[i+1].low && r[i].low<r[i+2].low)
        { index=i; level=r[i].low; return true; }
     }
   return false;
  }

// Returns +1 bullish BOS, -1 bearish BOS, +2 bullish sweep,
// -2 bearish sweep, 0 when no confirmed structure event exists.
int AGFL_GetStructureSignal(MqlRates &r[],int n)
  {
   if(n<20) return 0;
   int hiIndex=-1,loIndex=-1;
   double swingHigh=0.0,swingLow=0.0;
   bool hasHigh=AGFL_FindLastSwingHigh(r,n,hiIndex,swingHigh);
   bool hasLow=AGFL_FindLastSwingLow(r,n,loIndex,swingLow);
   if(!hasHigh || !hasLow) return 0;

   double body=MathAbs(r[1].close-r[1].open);
   double range=MathMax(r[1].high-r[1].low,_Point);
   bool bullish=(r[1].close>r[1].open);
   bool bearish=(r[1].close<r[1].open);

   if(r[1].close>swingHigh && bullish && body/range>=0.55) return 1;
   if(r[1].close<swingLow && bearish && body/range>=0.55) return -1;
   if(r[1].low<swingLow && r[1].close>swingLow && bullish) return 2;
   if(r[1].high>swingHigh && r[1].close<swingHigh && bearish) return -2;
   return 0;
  }

#endif
//+------------------------------------------------------------------+
