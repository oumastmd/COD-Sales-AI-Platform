#!/bin/sh
# Puts the test photos (tools/validation/photos) on the variants of the jewelry test catalog (other products stay without photo), in the LOCAL stack only.
set -e
cd "$(dirname "$0")/../.."
eval "$(npx supabase status -o env | sed 's/^/export SB_/')"
case "$SB_DB_URL" in *@127.0.0.1:*|*@localhost:*) ;; *) echo "Refusing: not local" >&2; exit 1 ;; esac
C=$(docker ps --filter name=supabase_db_ --format '{{.Names}}' | head -n 1)
D=tools/validation/photos
docker exec "$C" psql -U postgres -At -F'|' -c "select p.shop_id,p.id,v.id,p.name from variants v join products p on p.id=v.product_id" | while IFS='|' read -r shop pid vid name; do
  case "$name" in "Bague Soleil") f=bague;; "Collier Étoile") f=collier;; "Bracelet Chaîne Fine") f=bracelet;; "Boucles Perle") f=boucles;; *) continue;; esac
  obj="$shop/$pid/$vid.jpg"
  code=$(curl -s -o /dev/null -w "%{http_code}" -X POST "$SB_API_URL/storage/v1/object/product-media/$obj" -H "Authorization: Bearer $SB_SECRET_KEY" -H "apikey: $SB_SECRET_KEY" -H "Content-Type: image/jpeg" -H "x-upsert: true" --data-binary "@$D/$f.jpg")
  [ "$code" = 200 ] || { echo "upload failed ($code) for $name" >&2; exit 1; }
  docker exec "$C" psql -U postgres -qc "update variants set photo_path='$obj' where id='$vid'"
done
echo "Photos added."
