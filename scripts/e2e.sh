#!/usr/bin/env bash
# Generates a throwaway Phoenix app with the installer, then compiles it,
# builds its assets and runs a generated LiveView resource's tests.
#
#   scripts/e2e.sh [workdir]
#
# Needs the phx_new and igniter_new archives, pnpm, and a Postgres server the
# current user can reach without a password.
set -euo pipefail

ulfstack=$(cd "$(dirname "$0")/.." && pwd)
workdir=${1:-$(mktemp -d)}
mkdir -p "$workdir"
cd "$workdir"
rm -rf ulfstack_e2e

mix igniter.new ulfstack_e2e --with phx.new --with-args="--no-tailwind" \
  --install "ulfstack@path:$ulfstack" --yes
cd ulfstack_e2e

# Use the local Postgres user instead of phx.new's postgres/postgres.
sed -i.bak '/username: "postgres",/d; /password: "postgres",/d' config/dev.exs config/test.exs
rm config/*.bak

mix compile --warnings-as-errors
mix assets.build
mix phx.gen.live Catalog Product products name:string price:integer
perl -0pi -e 's|(get "/", PageController, :home\n)|$1    live "/products", ProductLive.Index, :index\n    live "/products/new", ProductLive.Form, :new\n    live "/products/:id", ProductLive.Show, :show\n    live "/products/:id/edit", ProductLive.Form, :edit\n|' \
  lib/ulfstack_e2e_web/router.ex
grep -q "use UlfstackE2e.Schema" lib/ulfstack_e2e/catalog/product.ex
mix test
MIX_ENV=test mix ecto.drop

echo "e2e OK: $workdir/ulfstack_e2e"
