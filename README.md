# Pips in Blue AI

Mobile-first trading intelligence app built with Expo and React Native.

## Run the mobile preview

- `npm install`
- `npx expo start`
- Open the project in Expo Go on Android or iOS.

## Repository status

The mobile dashboard is an initial UI foundation. It does not yet contain a live broker connection, live market feed, AI orchestration, or remote trading controls. Never treat placeholder UI status as a successful connection.

## MT5 Expert Advisor prototype

The repository includes `mt5/PipsInBlue_Scalper.mq5`, a demo-first MT5 Expert Advisor prototype.

Current prototype behavior:
- EMA(9/21) cross on a closed M1 candle with an RSI filter.
- ATR-based stop loss and risk/reward take profit.
- Risk-based position sizing using symbol tick values.
- Spread ceiling, one position per symbol/magic instance, and daily equity-loss guard.
- No martingale, grid recovery, or order stacking.
- Live accounts are blocked by default (`AllowLiveTrading=false`).

This is a basic automated scalping prototype, **not HFT**. It is not yet compiled, backtested, forward-tested, or connected to the mobile app/backend. It trades the chart symbol to which it is attached; attach separate instances to separate charts only after testing and reviewing aggregate account exposure. Broker symbol specifications, execution rules, spreads, commissions, and minimum stop distances vary.

### Safe test procedure

1. Install MetaTrader 5 desktop and open MetaEditor.
2. Copy `mt5/PipsInBlue_Scalper.mq5` into the terminal's `MQL5/Experts` folder.
3. Compile in MetaEditor and resolve any compiler messages.
4. Test in Strategy Tester, then on a demo account.
5. Check every instrument's point size, spread, tick value, lot step, stops level, commission, and slippage.
6. Keep `AllowLiveTrading=false` until independent testing and risk review are complete.

Do not run this prototype on a live account. Small account balances may be below a broker's minimum volume or margin requirements, in which case the EA skips trades.

## Planned integrations

- Supabase Auth and database
- Supabase Edge Functions for server-side AI orchestration
- OpenAI, xAI (Grok), Anthropic (Claude), and Google Gemini APIs
- Verified broker/market-data integration
- Authenticated MT5-to-backend bridge with server-side risk controls
- Mobile account status, Start/Stop and emergency controls

## Security

Never commit API keys, Supabase secret keys, broker credentials, or `.env` files. Store privileged credentials only in server-side secrets. The Supabase publishable key may be used client-side only with correctly configured Row Level Security (RLS). Do not send an MT5 trading password to the mobile app or expose it in logs.

## Important

Automated trading can lose money rapidly. No strategy is guaranteed profitable. This repository is a development prototype, not a finished or production-ready trading service.
