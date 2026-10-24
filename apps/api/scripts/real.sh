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
set -a
. ./.env.openai-test
. ./.env.whatsapp-test
set +a
export NODE_ENV=development HOST=127.0.0.1 PORT=3000
export DATABASE_URL="$SB_DB_URL"
export SUPABASE_URL="$SB_API_URL" SUPABASE_SECRET_KEY="$SB_SECRET_KEY"
export CORS_ORIGINS="${CORS_ORIGINS:-http://127.0.0.1:8765,http://localhost:8765}"
unset WHATSAPP_GRAPH_BASE_URL
echo "API on http://127.0.0.1:3000 · real WhatsApp (number $WHATSAPP_DISPLAY_PHONE) · declare https://<tunnel>/webhooks/whatsapp at Meta (verify token: WHATSAPP_VERIFY_TOKEN in .env.whatsapp-test)"
exec node dist/main.js
