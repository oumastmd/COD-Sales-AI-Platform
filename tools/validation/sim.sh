#!/bin/sh
# A simulated customer writes to the blank shop's real number id.  tools/validation/sim.sh <from> <profile name> <text|voice|image|...> [args]
# The API must run with FAKE_GRAPH=1 (apps/api/scripts/real.sh). The app secret is read from .env.whatsapp-test, never printed.
set -e
cd "$(dirname "$0")/../../apps/api"
FROM="$1"; NAME="$2"; shift 2
export WHATSAPP_APP_SECRET="$(sed -n 's/^WHATSAPP_APP_SECRET=//p' .env.whatsapp-test)"
SIM_PHONE_NUMBER_ID=1005362919333493 SIM_FROM="$FROM" SIM_NAME="$NAME" node scripts/simulate.ts "$@"
