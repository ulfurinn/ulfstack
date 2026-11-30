# ulfstack

An [Igniter](https://hexdocs.pm/igniter) installer that turns a fresh
`phx.new --no-tailwind` project into my usual setup. It runs on top of the
stock generator, so new projects track Phoenix mainline; only the pieces
below are changed.

## Usage

Needs the `phx_new` and `igniter_new` archives and pnpm.

```sh
mix igniter.new my_app --with phx.new --with-args="--no-tailwind" \
  --install ulfstack@github:ulfurinn/ulfstack
cd my_app
mix setup
```

The package isn't on Hex; Igniter fetches it from GitHub. To pin a branch,
tag or commit, add it after a second `@`
(`ulfstack@github:ulfurinn/ulfstack@<ref>`). To try a local checkout, use
`ulfstack@path:/path/to/ulfstack`. SSH URLs such as `git@github.com:…` don't
work: Igniter splits the spec on `@`.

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
- Replaces the vendored `assets/vendor/topbar.js` with the `topbar` npm
  package (the same library), so Renovate keeps it current.
- Adds a starter stylesheet in `assets/css`, built on cascade layers
  (`reset, base, layout, components, utilities`). Its typographic defaults
  (`base/typography.scss`) follow Stu Robson's
  [Taming Typography](https://css-tricks.com/taming-typography-modern-css-reset/):
  a fluid type scale in container units, trimmed half-leading, balanced and
  pretty wrapping, restrained hyphenation, hanging punctuation, underline and
  numeral tuning, and real sub/superscript glyphs.

**Components**

- Replaces `core_components.ex`, `layouts.ex` and the home page with plain
  markup and semantic class names. The component API stays the same as
  upstream's, so the `phx.gen.*` generators keep working.
- Removes the daisyUI fallback `default.css`.
- Overrides the `phx.gen.live` and `phx.gen.html` show templates so that the
  back button says "Back". No icon set is bundled, and upstream's button holds
  only an icon. Built from the installed Phoenix's templates, like the schema
  override below.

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

**Release and CI**

- Runs `phx.gen.release` for upstream's release module and `rel/overlays`.
- Adds a multi-stage `Dockerfile` that builds on `hexpm/elixir` Alpine and
  runs on plain Alpine, pinned to the Elixir and OTP versions running the
  installer, plus `.dockerignore`.
- Adds `.github/workflows/test.yaml` (compile with warnings as errors, format
  check, asset build, tests; with a Postgres service for Postgres projects)
  and `build.yaml`, which on pushes to `main` runs the tests, builds the image
  natively on amd64 and arm64 runners, and pushes a multi-platform image to
  GHCR. Add your deploy job at the end of `build.yaml`. `image.yaml` builds
  the image (without pushing) on pull requests that touch the Dockerfile,
  lockfiles or `rel/`, so a bump that doesn't build fails its PR instead of
  `main`.
- Adds `renovate.json`: Hex updates in one PR, GitHub Action digests pinned,
  the pnpm lockfile deduped, npm updates held for a day to match pnpm's
  `minimumReleaseAge`, and Elixir and OTP bumped together, as soon as they're
  released, in the Dockerfile and the test workflow through `# renovate:`
  annotations. Alpine updates come separately and a week late, because
  `hexpm/elixir` images for a new Alpine release take a while to appear.

## Development

```sh
mix test             # unit tests
scripts/e2e.sh       # generates an app, builds it, runs a generated resource's tests, builds the image
```

`scripts/e2e.sh` needs a Postgres server that the current user can reach
without a password.

## License and credits

MIT; see [LICENSE](LICENSE).

- The core components, layouts and `.dockerignore` templates are adapted from
  [Phoenix](https://github.com/phoenixframework/phoenix)'s generators
  (MIT, © Chris McCord), and the generator overrides are derived at install
  time from the installed Phoenix's own templates.
- `assets/css/base/reset.scss` is adapted from Josh Comeau's
  [CSS reset](https://www.joshwcomeau.com/css/custom-css-reset/).
- `assets/css/base/typography.scss` follows Stu Robson's
  [Taming Typography](https://css-tricks.com/taming-typography-modern-css-reset/).
