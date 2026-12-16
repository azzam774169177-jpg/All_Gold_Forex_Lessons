//+------------------------------------------------------------------+
//| All_Gold_Forex_Lessons.mq5                                       |
//| v0.1 - Analysis-only scaffold; no orders are sent.               |
//+------------------------------------------------------------------+
#property strict
#property version   "0.10"
#property description "Demo-locked analysis scaffold. Trading execution disabled."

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

bool ValidateEnvironment()
  {
   long login = AccountInfoInteger(ACCOUNT_LOGIN);
   string server = AccountInfoString(ACCOUNT_SERVER);
   string symbol = _Symbol;

   if(login != ALLOWED_LOGIN)
     {
      Print("SAFETY BLOCK: account login mismatch. Expected ",
            ALLOWED_LOGIN, ", got ", login);
      return false;
     }

   if(server != ALLOWED_SERVER)
     {
      Print("SAFETY BLOCK: server mismatch. Expected ",
            ALLOWED_SERVER, ", got ", server);
      return false;
     }

   if(symbol != ALLOWED_SYMBOL)
     {
      Print("SAFETY BLOCK: symbol mismatch. Expected ",
            ALLOWED_SYMBOL, ", got ", symbol);
      return false;
     }

   if(AccountInfoInteger(ACCOUNT_TRADE_MODE) != ACCOUNT_TRADE_MODE_DEMO)
     {
      Print("SAFETY BLOCK: non-demo account detected.");
      return false;
     }

   return true;
  }

Decision CentralBrain()
  {
   // TODO: integrate validated outputs from the 18 independent engines.
   // Until the engines and test suite are implemented, WAIT is mandatory.
   return DECISION_WAIT;
  }

int OnInit()
  {
   Print("All_Gold_Forex_Lessons v0.10 initializing.");
   if(!ValidateEnvironment())
      return INIT_FAILED;

   if(EXECUTION_ENABLED)
     {
      Print("FATAL CONFIGURATION: execution must remain disabled in this scaffold.");
      return INIT_FAILED;
     }

   Print("Safety checks passed. Analysis-only mode; no trade execution.");
   return INIT_SUCCEEDED;
  }

void OnTick()
  {
   if(!ValidateEnvironment())
      return;

   Decision decision = CentralBrain();

   if(InpEnableDiagnostics)
      Print("Central decision: ", EnumToString((Decision)decision),
            " | execution=DISABLED");
  }
//+------------------------------------------------------------------+
