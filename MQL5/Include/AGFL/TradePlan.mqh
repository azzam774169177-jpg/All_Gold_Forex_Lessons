//+------------------------------------------------------------------+
//| TradePlan.mqh                                                    |
//| Research-only signal quality and technical plan. No trading APIs. |
//+------------------------------------------------------------------+
#ifndef AGFL_TRADE_PLAN_MQH
#define AGFL_TRADE_PLAN_MQH

struct AGFL_TRADE_PLAN
  {
   int direction;
   double entry;
   double stop_loss;
   double take_profit;
   double risk_distance;
   double reward_distance;
   double quality_score;
   string invalidation;
   string reason;
  };

double AGFL_ClampScore(double v)
  {
   if(v<0.0) return 0.0;
   if(v>100.0) return 100.0;
   return v;
  }

double AGFL_SignalQuality(int direction,int buyVotes,int sellVotes,
                          int structureSignal,AGFL_MTF_STATE &mtf)
  {
   int aligned=(direction>0 ? buyVotes : sellVotes);
   int opposite=(direction>0 ? sellVotes : buyVotes);
   double score=35.0;
   score+=MathMin(25.0,(double)aligned*5.0);
   score-=MathMin(20.0,(double)opposite*8.0);
   if(mtf.higher_bias==direction) score+=12.0;
   if(mtf.mid_bias==direction) score+=10.0;
   if(mtf.entry_bias==direction) score+=10.0;
   if((direction>0 && (structureSignal==1 || structureSignal==2)) ||
      (direction<0 && (structureSignal==-1 || structureSignal==-2))) score+=8.0;
   return AGFL_ClampScore(score);
  }

// Creates a technical research plan only. No volume sizing and no order placement.
// Default target is 2R for comparison in the demo tester; calibrate before live use.
bool AGFL_BuildTradePlan(int direction,MqlRates &r[],int n,
                         double quality,AGFL_TRADE_PLAN &p)
  {
   if((direction!=1 && direction!=-1) || n<40) return false;
   double atr=0.0;
   for(int i=1;i<=14;i++)
     {
      double prev=r[i+1].close;
      double tr=MathMax(r[i].high-r[i].low,
                 MathMax(MathAbs(r[i].high-prev),MathAbs(r[i].low-prev)));
      atr+=tr;
     }
   atr/=14.0;
   if(atr<=_Point) return false;

   p.direction=direction;
   p.entry=r[1].close;
   p.quality_score=quality;
   double swing=0.0;
   int idx=-1;
   bool hasSwing=(direction>0 ?
      AGFL_FindLastSwingLow(r,n,idx,swing) :
      AGFL_FindLastSwingHigh(r,n,idx,swing));

   if(direction>0)
     {
      p.stop_loss=(hasSwing && swing<p.entry ? swing-atr*0.15 : p.entry-atr*1.5);
      if(p.stop_loss>=p.entry) return false;
      p.invalidation="M1 close below confirmed swing low / technical stop";
     }
   else
     {
      p.stop_loss=(hasSwing && swing>p.entry ? swing+atr*0.15 : p.entry+atr*1.5);
      if(p.stop_loss<=p.entry) return false;
      p.invalidation="M1 close above confirmed swing high / technical stop";
     }

   p.risk_distance=MathAbs(p.entry-p.stop_loss);
   if(p.risk_distance<2.0*_Point) return false;
   p.take_profit=p.entry+(double)direction*p.risk_distance*2.0;
   p.reward_distance=MathAbs(p.take_profit-p.entry);
   p.reason="Research plan only: technical invalidation, fixed 2R comparison target";
   return true;
  }

#endif
//+------------------------------------------------------------------+
