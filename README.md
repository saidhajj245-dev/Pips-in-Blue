# Pips in Blue AI

Mobile-first trading intelligence app built with Expo and React Native.

## Run locally

- npm install
- npx expo start

Use Expo Go to preview on Android or iOS.

## Current status

This is the initial mobile UI foundation. It intentionally displays no fabricated market prices, account balances, AI responses, or trading signals.

## Planned integrations

- Supabase Auth and database
- Supabase Edge Functions for server-side AI orchestration
- OpenAI, xAI (Grok), Anthropic (Claude), and Google Gemini APIs
- Verified broker/market-data integration
- MT5 execution bridge with server-side risk controls

## Security

Never commit API keys, Supabase secret keys, broker credentials, or .env files. Store all privileged credentials in server-side environment secrets. The Supabase publishable key may be used client-side only with correctly configured Row Level Security (RLS).

## Trading safety

Live order execution is not implemented in this initial foundation. Keep automated execution disabled until broker connectivity, order validation, position limits, and emergency-stop behavior have been independently tested.
