//+------------------------------------------------------------------+
//| All_Gold_Forex_Lessons.mq5                                       |
//| v0.31 - Demo-locked MTF research EA; no news filter, no orders.  |
//+------------------------------------------------------------------+
#property strict
#property version   "0.32"
#property description "Demo-only multi-timeframe research. News module excluded. Execution disabled."

#define ALLOWED_LOGIN 43515910
#define ALLOWED_SERVER "Weltrade-Demo"
#define ALLOWED_SYMBOL "XAUUSD_i"
#define EXECUTION_ENABLED false

input bool InpEnableDiagnostics = true;
input string InpSMTReferenceSymbol = ""; // positively correlated symbol; optional
input string InpUSDIndexSymbol = "";      // optional broker symbol
input string InpYieldSymbol = "";          // optional broker symbol

enum Decision
  {
   DECISION_WAIT = 0,
   DECISION_BUY  = 1,
   DECISION_SELL = -1
  };

#include <AGFL/MarketContext.mqh>
#include <AGFL/StrategyEngines.mqh>
#include <AGFL/MultiTimeframe.mqh>
#include <AGFL/SafetyFilters.mqh>
#include <AGFL/MarketStructure.mqh>
#include <AGFL/TradePlan.mqh>
#include <AGFL/ExternalContext.mqh>
#include <AGFL/MarketContext.mqh>

datetime g_last_bar=0;

bool ValidateEnvironment()
  {
   if(!AGFL_ValidateDemoAccount(ALLOWED_LOGIN,ALLOWED_SERVER,ALLOWED_SYMBOL))
     {
      Print("SAFETY BLOCK: account/server/symbol/demo validation failed.");
      Print("Expected login=",ALLOWED_LOGIN," server=",ALLOWED_SERVER,
            " symbol=",ALLOWED_SYMBOL," | actual login=",
            AccountInfoInteger(ACCOUNT_LOGIN)," server=",
            AccountInfoString(ACCOUNT_SERVER)," symbol=",_Symbol,
            " trade_mode=",AccountInfoInteger(ACCOUNT_TRADE_MODE));
      return false;
     }
   return true;
  }

Decision CentralBrain()
  {
   string gateReason="";
   if(!AGFL_DataGate(PERIOD_M1,gateReason))
     {
      if(InpEnableDiagnostics) Print("CENTRAL BRAIN: ",gateReason);
      return DECISION_WAIT;
     }

   AGFL_MTF_STATE mtf;
   if(!AGFL_GetMTFState(mtf))
     {
      if(InpEnableDiagnostics)
         Print("CENTRAL BRAIN: ",mtf.reason,
               " | D1=",mtf.d1," H4=",mtf.h4," H1=",mtf.h1,
               " M30=",mtf.m30," M15=",mtf.m15,
               " M5=",mtf.m5," M1=",mtf.m1);
      return DECISION_WAIT;
     }

   MqlRates rates[];
   ArraySetAsSeries(rates,true);
   int copied=CopyRates(_Symbol,PERIOD_M1,0,100,rates);
   if(copied<60)
     {
      if(InpEnableDiagnostics)
         Print("CENTRAL BRAIN: WAIT - insufficient M1 history: ",copied);
      return DECISION_WAIT;
     }

   int buyVotes=0,sellVotes=0;
   bool structuralBuy=false,structuralSell=false;
   string buyList="",sellList="";

   for(int id=1;id<=AGFL_ENGINE_COUNT;id++)
     {
      int signal=AGFL_EvaluateEngine(id,rates,copied);
      if(signal>0)
        {
         buyVotes++;
         buyList+=IntegerToString(id)+",";
         if(id==2 || id==3 || id==4 || id==18) structuralBuy=true;
        }
      else if(signal<0)
        {
         sellVotes++;
         sellList+=IntegerToString(id)+",";
         if(id==2 || id==3 || id==4 || id==18) structuralSell=true;
        }
     }

   // Optional external context: never blocks analysis when symbols are not configured.
   int smtSignal=AGFL_EvaluateSMT(InpSMTReferenceSymbol);
   if(smtSignal>0) { buyVotes++; buyList+="14,"; }
   else if(smtSignal<0) { sellVotes++; sellList+="14,"; }

   int macroSignal=AGFL_EvaluateUsdYieldContext(InpUSDIndexSymbol,InpYieldSymbol);
   if(macroSignal>0) { buyVotes++; buyList+="15,"; }
   else if(macroSignal<0) { sellVotes++; sellList+="15,"; }

   // Add independent confirmed swing/BOS/sweep evidence to engine structure votes.
   int structureSignal=AGFL_GetStructureSignal(rates,copied);
   if(structureSignal==1 || structureSignal==2) structuralBuy=true;
   if(structureSignal==-1 || structureSignal==-2) structuralSell=true;

   // Central brain requires engine agreement, structural confirmation,
   // and alignment across higher, middle and entry timeframes.
   if(mtf.higher_bias>0 && mtf.mid_bias>0 && mtf.entry_bias>0 &&
      buyVotes>=3 && structuralBuy && sellVotes<=1)
     {
      double quality=AGFL_SignalQuality(1,buyVotes,sellVotes,structureSignal,mtf);
      AGFL_TRADE_PLAN plan;
      bool planReady=AGFL_BuildTradePlan(1,rates,copied,quality,plan);
      if(InpEnableDiagnostics)
        {
         Print("CENTRAL BRAIN: BUY research signal | quality=",DoubleToString(quality,1),
               " | buy=",buyVotes," sell=",sellVotes," engines=",buyList,
               " | MTF D1/H4/H1=",mtf.d1,"/",mtf.h4,"/",mtf.h1,
               " M30/M15=",mtf.m30,"/",mtf.m15," M5/M1=",mtf.m5,"/",mtf.m1);
         if(planReady)
            Print("TRADE PLAN ONLY | entry=",DoubleToString(plan.entry,_Digits),
                  " SL=",DoubleToString(plan.stop_loss,_Digits),
                  " TP=",DoubleToString(plan.take_profit,_Digits),
                  " R=",DoubleToString(plan.risk_distance,_Digits),
                  " | ",plan.reason," | ",plan.invalidation);
         else Print("TRADE PLAN: unavailable; no execution.");
        }
      return DECISION_BUY;
     }

   if(mtf.higher_bias<0 && mtf.mid_bias<0 && mtf.entry_bias<0 &&
      sellVotes>=3 && structuralSell && buyVotes<=1)
     {
      double quality=AGFL_SignalQuality(-1,buyVotes,sellVotes,structureSignal,mtf);
      AGFL_TRADE_PLAN plan;
      bool planReady=AGFL_BuildTradePlan(-1,rates,copied,quality,plan);
      if(InpEnableDiagnostics)
        {
         Print("CENTRAL BRAIN: SELL research signal | quality=",DoubleToString(quality,1),
               " | sell=",sellVotes," buy=",buyVotes," engines=",sellList,
               " | MTF D1/H4/H1=",mtf.d1,"/",mtf.h4,"/",mtf.h1,
               " M30/M15=",mtf.m30,"/",mtf.m15," M5/M1=",mtf.m5,"/",mtf.m1);
         if(planReady)
            Print("TRADE PLAN ONLY | entry=",DoubleToString(plan.entry,_Digits),
                  " SL=",DoubleToString(plan.stop_loss,_Digits),
                  " TP=",DoubleToString(plan.take_profit,_Digits),
                  " R=",DoubleToString(plan.risk_distance,_Digits),
                  " | ",plan.reason," | ",plan.invalidation);
         else Print("TRADE PLAN: unavailable; no execution.");
        }
      return DECISION_SELL;
     }

   if(InpEnableDiagnostics)
      Print("CENTRAL BRAIN: WAIT | BUY=",buyVotes," SELL=",sellVotes,
            " | MTF=",mtf.higher_bias,"/",mtf.mid_bias,"/",mtf.entry_bias,
            " | SMT=",smtSignal," macro=",macroSignal,
            " | structure=",structureSignal,
            " | structural confirmation or engine agreement missing");
   return DECISION_WAIT;
  }

int OnInit()
  {
   Print("All_Gold_Forex_Lessons v0.32 initializing.");
   if(!ValidateEnvironment()) return INIT_FAILED;
   if(EXECUTION_ENABLED)
     {
      Print("FATAL: execution must remain disabled in this research build.");
      return INIT_FAILED;
     }
   Print("Safety checks passed. 18 engines + D1/H4/H1/M30/M15/M5/M1 context loaded.");
   Print("News filter intentionally excluded from demo build.");
   Print("Analysis-only mode. No orders will be sent.");
   return INIT_SUCCEEDED;
  }

void OnTick()
  {
   if(!ValidateEnvironment()) return;
   datetime bar=iTime(_Symbol,PERIOD_M1,0);
   if(bar<=0 || bar==g_last_bar) return;
   g_last_bar=bar;
   Decision decision=CentralBrain();
   if(InpEnableDiagnostics)
      Print("Final research decision: ",EnumToString((Decision)decision),
            " | mode=ANALYSIS_ONLY | news=EXCLUDED | execution=DISABLED");
  }
//+------------------------------------------------------------------+
