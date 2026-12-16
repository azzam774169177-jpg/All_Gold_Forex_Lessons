//+------------------------------------------------------------------+
//| All_Gold_Forex_Lessons.mq5                                       |
//| v0.20 - Demo-locked, analysis-only multi-engine research EA.     |
//+------------------------------------------------------------------+
#property strict
#property version   "0.20"
#property description "Demo-locked 18-engine analysis. Trading execution disabled."

#define ALLOWED_LOGIN 43515910
#define ALLOWED_SERVER "Weltrade-Demo"
#define ALLOWED_SYMBOL "XAUUSD_i"
#define EXECUTION_ENABLED false

input bool InpEnableDiagnostics = true;

enum Decision
  {
   DECISION_WAIT = 0,
   DECISION_BUY  = 1,
   DECISION_SELL = -1
  };

#include <AGFL/StrategyEngines.mqh>

datetime g_last_bar=0;

bool ValidateEnvironment()
  {
   long login=AccountInfoInteger(ACCOUNT_LOGIN);
   string server=AccountInfoString(ACCOUNT_SERVER);
   string symbol=_Symbol;

   if(login!=ALLOWED_LOGIN)
     { Print("SAFETY BLOCK: wrong account. Expected ",ALLOWED_LOGIN,", got ",login); return false; }
   if(server!=ALLOWED_SERVER)
     { Print("SAFETY BLOCK: wrong server. Expected ",ALLOWED_SERVER,", got ",server); return false; }
   if(symbol!=ALLOWED_SYMBOL)
     { Print("SAFETY BLOCK: wrong symbol. Expected ",ALLOWED_SYMBOL,", got ",symbol); return false; }
   if(AccountInfoInteger(ACCOUNT_TRADE_MODE)!=ACCOUNT_TRADE_MODE_DEMO)
     { Print("SAFETY BLOCK: non-demo account."); return false; }
   return true;
  }

Decision CentralBrain()
  {
   MqlRates rates[];
   ArraySetAsSeries(rates,true);
   int copied=CopyRates(_Symbol,PERIOD_M1,0,100,rates);
   if(copied<60)
     {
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

   // Conservative research gate: at least 3 aligned engines, a structural
   // confirmation, and no more than one opposing engine. Still no execution.
   if(buyVotes>=3 && structuralBuy && sellVotes<=1)
     {
      if(InpEnableDiagnostics)
         Print("CENTRAL BRAIN: BUY research signal | buy=",buyVotes,
               " sell=",sellVotes," engines=",buyList);
      return DECISION_BUY;
     }
   if(sellVotes>=3 && structuralSell && buyVotes<=1)
     {
      if(InpEnableDiagnostics)
         Print("CENTRAL BRAIN: SELL research signal | sell=",sellVotes,
               " buy=",buyVotes," engines=",sellList);
      return DECISION_SELL;
     }

   if(InpEnableDiagnostics)
      Print("CENTRAL BRAIN: WAIT | BUY=",buyVotes," SELL=",sellVotes,
            " | structural confirmation required");
   return DECISION_WAIT;
  }

int OnInit()
  {
   Print("All_Gold_Forex_Lessons v0.20 initializing.");
   if(!ValidateEnvironment()) return INIT_FAILED;
   if(EXECUTION_ENABLED)
     {
      Print("FATAL: execution must remain disabled in this research build.");
      return INIT_FAILED;
     }
   Print("Safety checks passed. 18 analysis engines loaded; execution disabled.");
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
            " | mode=ANALYSIS_ONLY | execution=DISABLED");
  }
//+------------------------------------------------------------------+
