#!/bin/sh
# The API for the real-conditions validation: the REAL WhatsApp (Meta test number, no fake Graph) and the REAL OpenAI model, on the
# LOCAL Supabase. Loads .env.openai-test and .env.whatsapp-test (committed on purpose); apps/api/.env is NOT loaded, so a hosted
# project can never be reached by mistake. Needs `npx supabase start` and `npm run build`. Then expose the port:
#   cloudflared tunnel --url http://127.0.0.1:3000     and declare https://<tunnel>/webhooks/whatsapp at Meta.
set -e
cd "$(dirname "$0")/.."
eval "$(cd ../.. && npx supabase status -o env | sed 's/^/export SB_/')"
case "$SB_DB_URL" in
  *@127.0.0.1:*|*@localhost:*) ;;
  *) echo "Refusing to start: the database is not local" >&2; exit 1 ;;
esac
export NODE_ENV=development HOST=127.0.0.1 PORT=3000
export DATABASE_URL="$SB_DB_URL"
export SUPABASE_URL="$SB_API_URL" SUPABASE_SECRET_KEY="$SB_SECRET_KEY"
export CORS_ORIGINS="${CORS_ORIGINS:-http://127.0.0.1:8765,http://localhost:8765}"
unset WHATSAPP_GRAPH_BASE_URL
# One place for the 24 h token: the one in apps/api/.env (the file the owner renews) wins over the committed .env.whatsapp-test.
env_token=$(sed -n 's/^WHATSAPP_ACCESS_TOKEN=//p' .env 2>/dev/null | head -n 1)
[ -n "$env_token" ] && export WHATSAPP_ACCESS_TOKEN="$env_token"
# SIMULATED_META=1: the same shop and real model, but the messages the shop sends go to a fake Graph API (Meta refuses numbers
# outside its allowed list), so simulated customers (`npm run sim`, SIM_PHONE_NUMBER_ID=1005362919333493) can be played freely.
if [ "${SIMULATED_META:-}" = "1" ]; then
  FAKE_GRAPH_TOKEN=sim-token node scripts/fake-graph.ts &
  trap 'kill $!' EXIT INT TERM
  export WHATSAPP_GRAPH_BASE_URL=http://127.0.0.1:4010 WHATSAPP_ACCESS_TOKEN=sim-token
  echo "SIMULATED META: nothing leaves for the real WhatsApp"
  node --env-file=.env.openai-test --env-file=.env.whatsapp-test dist/main.js
  exit $?
fi
# FAKE_GRAPH=1: simulated customers (npm run sim, signed with the app secret of .env.whatsapp-test) and a fake Meta that accepts every
# send; the real OpenAI model still answers. Without it, the real WhatsApp.
if [ "${FAKE_GRAPH:-}" = "1" ]; then
  FAKE_GRAPH_TOKEN="$(sed -n 's/^WHATSAPP_ACCESS_TOKEN=//p' .env.whatsapp-test)" node scripts/fake-graph.ts &
  trap 'kill $!' EXIT INT TERM
  export WHATSAPP_GRAPH_BASE_URL=http://127.0.0.1:4010
  echo "FAKE Meta on 4010 (simulated customers: SIM_PHONE_NUMBER_ID=1005362919333493 npm run sim -- text \"Salam\")"
  sleep 1
  node --env-file=.env.openai-test --env-file=.env.whatsapp-test dist/main.js
  exit $?
fi
echo "API on http://127.0.0.1:3000 · real WhatsApp (number the Meta test number) · declare https://<tunnel>/webhooks/whatsapp at Meta (verify token: WHATSAPP_VERIFY_TOKEN in .env.whatsapp-test)"
exec node --env-file=.env.openai-test --env-file=.env.whatsapp-test dist/main.js
