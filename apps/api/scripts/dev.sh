#!/bin/sh
# Rebuild with tsc on change (esbuild/tsx do not emit the decorator metadata NestJS needs) and restart the server.
set -e
cd "$(dirname "$0")/.."
npx tsc -p tsconfig.build.json
npx tsc -p tsconfig.build.json --watch --preserveWatchOutput --pretty &
trap 'kill $!' EXIT INT TERM
node --watch dist/main.js
