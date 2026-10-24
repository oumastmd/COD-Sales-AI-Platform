#!/bin/sh
# Resets the LOCAL database to a blank shop (no demo data): the migrations, then supabase/seed-blank.sql.
#   SELLER_EMAIL=... SELLER_PASSWORD=... tools/db/reset-blank.sh        (optional: SELLER_NAME, SHOP_NAME)
# Refuses to run on anything but the local database. Never touches a hosted Supabase project.
set -e
cd "$(dirname "$0")/../.."
: "${SELLER_EMAIL:?SELLER_EMAIL is required}"
: "${SELLER_PASSWORD:?SELLER_PASSWORD is required}"

eval "$(npx supabase status -o env | sed 's/^/export SB_/')"
case "$SB_DB_URL" in
  *@127.0.0.1:*|*@localhost:*) ;;
  *) echo "Refusing to reset: the database is not local ($SB_DB_URL)" >&2; exit 1 ;;
esac

npx supabase db reset --no-seed
CONTAINER=$(docker ps --filter "name=supabase_db_" --format '{{.Names}}' | head -n 1)
[ -n "$CONTAINER" ] || { echo "The local Supabase database container is not running" >&2; exit 1; }
docker exec -i "$CONTAINER" psql -U postgres -v ON_ERROR_STOP=1 -q \
  -v "seller_email=$SELLER_EMAIL" -v "seller_password=$SELLER_PASSWORD" \
  -v "seller_name=${SELLER_NAME:-Vendeuse}" -v "shop_name=${SHOP_NAME:-Ma boutique}" < supabase/seed-blank.sql
echo "Blank shop ready for $SELLER_EMAIL (no demo data)."
