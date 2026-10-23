#!/bin/sh
# The whole local stack for the app in live mode: a fake WhatsApp (Graph) and the API, on the local Supabase, with the real
# OpenAI model through the test key (.env.openai-test). Needs `npx supabase start` and `npm run build`.
#   ./scripts/local.sh        then:  npm run sim -- text "Salam, bch7al l'bague soleil ?"   (same WHATSAPP_APP_SECRET)
set -e
cd "$(dirname "$0")/.."
eval "$(cd ../.. && npx supabase status -o env | sed 's/^/export SB_/')"
set -a
. ./.env.openai-test
set +a
export NODE_ENV=development HOST=127.0.0.1 PORT=3000
export DATABASE_URL="$SB_DB_URL"
export SUPABASE_URL="$SB_API_URL" SUPABASE_SECRET_KEY="$SB_SECRET_KEY"
export WHATSAPP_APP_SECRET=local-secret WHATSAPP_VERIFY_TOKEN=local-verify WHATSAPP_ACCESS_TOKEN=local-token
export WHATSAPP_GRAPH_BASE_URL=http://127.0.0.1:4010
export WHATSAPP_RATES_USD='{"marketing":0.05,"utility":0.01,"authentication":0.01}' USD_TO_DH=10
node scripts/fake-graph.ts &
trap 'kill $!' EXIT INT TERM
echo "API on http://127.0.0.1:3000 · fake WhatsApp on http://127.0.0.1:4010 · simulator: WHATSAPP_APP_SECRET=local-secret npm run sim -- text \"Salam\""
node dist/main.js
