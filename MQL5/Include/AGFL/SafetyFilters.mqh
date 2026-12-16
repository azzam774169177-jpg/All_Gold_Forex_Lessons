//+------------------------------------------------------------------+
//| SafetyFilters.mqh                                                |
//| Demo/account/data validation. No spread filter or execution.     |
//+------------------------------------------------------------------+
#ifndef AGFL_SAFETY_FILTERS_MQH
#define AGFL_SAFETY_FILTERS_MQH

bool AGFL_ValidateDemoAccount(const long expectedLogin,
                              const string expectedServer,
                              const string expectedSymbol)
  {
   if(AccountInfoInteger(ACCOUNT_LOGIN)!=expectedLogin) return false;
   if(AccountInfoString(ACCOUNT_SERVER)!=expectedServer) return false;
   if(_Symbol!=expectedSymbol) return false;
   if(AccountInfoInteger(ACCOUNT_TRADE_MODE)!=ACCOUNT_TRADE_MODE_DEMO) return false;
   return true;
  }

bool AGFL_DataGate(const ENUM_TIMEFRAMES tf,string &reason)
  {
   MqlTick tick;
   if(!SymbolInfoTick(_Symbol,tick))
     { reason="WAIT: no current tick"; return false; }
   if(tick.bid<=0.0 || tick.ask<=tick.bid)
     { reason="WAIT: invalid bid/ask"; return false; }

   long quoteTimeMsc=tick.time_msc;
   long nowMsc=(long)TimeCurrent()*1000;
   if(quoteTimeMsc>0 && nowMsc-quoteTimeMsc>15000)
     { reason="WAIT: stale quote"; return false; }

   MqlRates rates[];
   ArraySetAsSeries(rates,true);
   int copied=CopyRates(_Symbol,tf,0,40,rates);
   if(copied<30)
     { reason="WAIT: insufficient price history"; return false; }

   reason="DATA OK";
   return true;
  }

#endif
//+------------------------------------------------------------------+
