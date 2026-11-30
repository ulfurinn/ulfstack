#!/usr/bin/env bash
# Generates a throwaway Phoenix app with the installer, then compiles it,
# builds its assets, runs a generated LiveView resource's tests, and builds
# the Docker image when Docker is available.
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

if grep -q 'username: "postgres"' config/dev.exs config/test.exs; then
  echo "default postgres credentials were not removed" >&2
  exit 1
fi

for file in components/core_components.ex components/layouts.ex controllers/page_html/home.html.heex; do
  if grep -qE 'daisyUI|navbar|Peace of mind' "lib/ulfstack_e2e_web/$file"; then
    echo "the stock $file was not replaced" >&2
    exit 1
  fi
done

mix compile --warnings-as-errors
mix assets.build
mix phx.gen.live Catalog Product products name:string price:integer
perl -0pi -e 's|(get "/", PageController, :home\n)|$1    live "/products", ProductLive.Index, :index\n    live "/products/new", ProductLive.Form, :new\n    live "/products/:id", ProductLive.Show, :show\n    live "/products/:id/edit", ProductLive.Form, :edit\n|' \
  lib/ulfstack_e2e_web/router.ex
if ! grep -q "Back" lib/ulfstack_e2e_web/live/product_live/show.ex; then
  echo "the back button of the generated show page has no text" >&2
  exit 1
fi
grep -q "use UlfstackE2e.Schema" lib/ulfstack_e2e/catalog/product.ex
mix test
MIX_ENV=test mix ecto.drop

# The image builds and its release boots (runtime.exs wants these set).
if command -v docker >/dev/null; then
  docker build -t ulfstack-e2e:test .
  docker run --rm -e DATABASE_URL=ecto://u:p@localhost/db -e SECRET_KEY_BASE="$(openssl rand -hex 32)" \
    ulfstack-e2e:test /app/bin/ulfstack_e2e eval 'IO.puts(:crypto.strong_rand_bytes(1) |> byte_size())'
  docker rmi ulfstack-e2e:test
fi

echo "e2e OK: $workdir/ulfstack_e2e"
