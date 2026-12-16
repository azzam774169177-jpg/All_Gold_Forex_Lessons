//+------------------------------------------------------------------+
//| MultiTimeframe.mqh                                               |
//| Closed-bar MTF context with explicit history readiness.          |
//+------------------------------------------------------------------+
#ifndef AGFL_MULTI_TIMEFRAME_MQH
#define AGFL_MULTI_TIMEFRAME_MQH

struct AGFL_MTF_STATE
  {
   int d1,h4,h1,m30,m15,m5,m1;
   int higher_bias,mid_bias,entry_bias;
   bool ready;
   string reason;
  };

double AGFL_TF_SMA(MqlRates &r[],int start,int count)
  {
   double sum=0.0;
   for(int i=start;i<start+count;i++) sum+=r[i].close;
   return sum/(double)count;
  }

int AGFL_ReadTFBias(ENUM_TIMEFRAMES tf,bool &valid)
  {
   valid=false;
   MqlRates rr[];
   ArraySetAsSeries(rr,true);
   int got=CopyRates(_Symbol,tf,0,80,rr);
   if(got<60) return 0;
   valid=true;

   double fast=AGFL_TF_SMA(rr,1,20);
   double slow=AGFL_TF_SMA(rr,1,50);
   double oldFast=AGFL_TF_SMA(rr,6,20);
   double close1=rr[1].close;

   if(close1>fast && fast>slow && fast>oldFast) return 1;
   if(close1<fast && fast<slow && fast<oldFast) return -1;
   return 0; // valid neutral, distinct from missing history
  }

bool AGFL_GetMTFState(AGFL_MTF_STATE &s)
  {
   bool v1=false,v2=false,v3=false,v4=false,v5=false,v6=false,v7=false;
   s.ready=false;
   s.d1=AGFL_ReadTFBias(PERIOD_D1,v1);
   s.h4=AGFL_ReadTFBias(PERIOD_H4,v2);
   s.h1=AGFL_ReadTFBias(PERIOD_H1,v3);
   s.m30=AGFL_ReadTFBias(PERIOD_M30,v4);
   s.m15=AGFL_ReadTFBias(PERIOD_M15,v5);
   s.m5=AGFL_ReadTFBias(PERIOD_M5,v6);
   s.m1=AGFL_ReadTFBias(PERIOD_M1,v7);

   if(!v1 || !v2 || !v3 || !v4 || !v5 || !v6 || !v7)
     {
      s.higher_bias=0; s.mid_bias=0; s.entry_bias=0;
      s.reason="WAIT: insufficient history on one or more timeframes";
      return false;
     }

   int up=0,dn=0;
   if(s.d1>0) up++; else if(s.d1<0) dn++;
   if(s.h4>0) up++; else if(s.h4<0) dn++;
   if(s.h1>0) up++; else if(s.h1<0) dn++;
   s.higher_bias=0;
   if(up>=2 && dn==0) s.higher_bias=1;
   else if(dn>=2 && up==0) s.higher_bias=-1;

   up=0; dn=0;
   if(s.m30>0) up++; else if(s.m30<0) dn++;
   if(s.m15>0) up++; else if(s.m15<0) dn++;
   s.mid_bias=0;
   if(up>=1 && dn==0) s.mid_bias=1;
   else if(dn>=1 && up==0) s.mid_bias=-1;

   s.entry_bias=0;
   if(s.m5!=0 && s.m5==s.m1) s.entry_bias=s.m5;
   s.ready=(s.higher_bias!=0 && s.mid_bias==s.higher_bias &&
            s.entry_bias==s.higher_bias);

   if(!s.ready) s.reason="WAIT: MTF alignment incomplete or conflicting";
   else s.reason=(s.higher_bias>0 ? "MTF BUY alignment" : "MTF SELL alignment");
   return s.ready;
  }

#endif
//+------------------------------------------------------------------+
