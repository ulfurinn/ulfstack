# ulfstack

An [Igniter](https://hexdocs.pm/igniter) installer that turns a fresh
`phx.new --no-tailwind` project into my usual setup. It runs on top of the
stock generator, so new projects track Phoenix mainline; only the pieces
below are changed.

## Usage

Needs the `phx_new` and `igniter_new` archives and pnpm.

```sh
mix igniter.new my_app --with phx.new --with-args="--no-tailwind" \
  --install ulfstack@path:$HOME/projects/ulfstack
cd my_app
mix setup
```

The package isn't on Hex; Igniter can also fetch it from git, optionally
pinned to a branch, tag or commit after a second `@`:

```sh
--install ulfstack@github:OWNER/ulfstack            # GitHub, over HTTPS
--install ulfstack@github:OWNER/ulfstack@v0.1.0     # pinned
--install ulfstack@git:https://example.com/ulfstack.git@main
```

SSH URLs such as `git@github.com:…` don't work: Igniter splits the spec on
`@`. For a private GitHub repo, use the HTTPS forms with git credentials
configured (e.g. `gh auth setup-git`).

Other `phx.new` flags (`--database sqlite3`, `--no-mailer`, …) go into
`--with-args`. Don't pass `--no-esbuild`: the installer keeps the
`assets/js/app.js` it generates. The project keeps `ulfstack` as a dev-only
dependency; drop it from `mix.exs` once installed if you like.

## What it changes

**Assets**

- Removes the `esbuild` Hex package and its config.
- Adds `assets/build.mjs`, which runs esbuild with Sass through
  `esbuild-sass-plugin`, plus `package.json` and `pnpm-workspace.yaml`. The
  installer runs `pnpm add` for the latest esbuild, Sass and the plugin.
- Points the dev watcher and the `assets.setup`, `assets.build` and
  `assets.deploy` aliases at pnpm and the build script.
- Adds a starter stylesheet in `assets/css`, built on cascade layers
  (`reset, base, layout, components, utilities`).

**Components**

- Replaces `core_components.ex`, `layouts.ex` and the home page with plain
  markup and semantic class names. The component API stays the same as
  upstream's, so the `phx.gen.*` generators keep working.
- Removes the daisyUI fallback `default.css`.

**Schemas**

- Adds `MyApp.Schema`. `use MyApp.Schema` sets UUIDv7 primary keys generated
  by the app (Ecto's own `Ecto.UUID`, no Uniq), UUID foreign keys, and
  `:utc_datetime_usec` timestamps.
- Sets the repo's `migration_primary_key`, `migration_foreign_key` and
  `migration_timestamps` defaults to match, and sets the generators to
  `binary_id: true, timestamp_type: :utc_datetime_usec`.
- Adds `priv/templates/phx.gen.schema/schema.ex.eex`, built from the installed
  Phoenix's own template, so generated schemas `use MyApp.Schema`. If a future
  Phoenix template no longer matches, the installer warns and leaves the
  generator alone.

**Database**

- Drops phx.new's default `username: "postgres", password: "postgres"` from
  the dev and test repo config, so the local database is reached as the
  current user. Other credentials are left alone.

## Development

```sh
mix test             # unit tests
scripts/e2e.sh       # generates an app, builds it and runs a generated resource's tests
```

`scripts/e2e.sh` needs a Postgres server that the current user can reach
without a password.
