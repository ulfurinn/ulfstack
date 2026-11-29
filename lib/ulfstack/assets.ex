defmodule Ulfstack.Assets do
  @moduledoc false
  # Swaps the esbuild Hex package for a pnpm-managed build script, with
  # Renovate set up to keep the npm and Hex packages current.

  alias Igniter.Project.Config

  @files ~w(
    build.mjs
    package.json
    pnpm-workspace.yaml
    css/app.scss
    css/layers.scss
    css/utils.scss
    css/base/_index.scss
    css/base/reset.scss
    css/base/tokens.scss
    css/base/typography.scss
    css/base/flow.scss
    css/components/_index.scss
    css/components/button.scss
    css/components/connection.scss
    css/components/flash.scss
    css/components/form.scss
    css/components/layout.scss
    css/components/table.scss
  )

  def install(igniter, ctx) do
    igniter
    |> Igniter.Project.Deps.remove_dep(:esbuild)
    |> Config.remove_application_configuration("config.exs", :esbuild)
    |> Config.configure("dev.exs", ctx.app, [endpoint(ctx), :watchers], {:code, watchers()})
    |> Mix.Tasks.Ulfstack.Install.set_alias(:"assets.setup", ["cmd --cd assets pnpm install"])
    |> Mix.Tasks.Ulfstack.Install.set_alias(:"assets.build", [
      "compile",
      "cmd --cd assets node build.mjs"
    ])
    |> Mix.Tasks.Ulfstack.Install.set_alias(:"assets.deploy", [
      "compile",
      "cmd --cd assets node build.mjs --deploy",
      "phx.digest"
    ])
    |> copy_files()
    |> Igniter.create_new_file("renovate.json", File.read!(Ulfstack.template("renovate.json")),
      on_exists: :skip
    )
    |> Igniter.rm("priv/static/assets/default.css")
    |> unvendor_topbar()
  end

  @app_js "assets/js/app.js"
  @vendored_topbar_import ~s(import topbar from "../vendor/topbar")

  # phx.new vendors topbar; import it from npm (the same package, kept current
  # by Renovate) instead. The installer queues `pnpm add topbar`.
  @doc false
  def unvendor_topbar(igniter) do
    igniter = Igniter.include_existing_file(igniter, @app_js)

    app_js =
      igniter.rewrite |> Rewrite.source!(@app_js) |> Rewrite.Source.get(:content)

    if String.contains?(app_js, @vendored_topbar_import) do
      igniter
      |> Igniter.update_file(@app_js, fn source ->
        Rewrite.Source.update(
          source,
          :content,
          String.replace(app_js, @vendored_topbar_import, ~s(import topbar from "topbar"))
        )
      end)
      |> Igniter.rm("assets/vendor/topbar.js")
    else
      igniter
    end
  end

  defp endpoint(ctx), do: Module.concat(ctx.web_module, Endpoint)

  defp watchers do
    Sourceror.parse_string!("""
    [
      node: [
        "build.mjs",
        "--watch",
        cd: Path.expand("../assets", __DIR__),
        env: %{
          "NODE_PATH" => Enum.join([Path.expand("../deps", __DIR__), Mix.Project.build_path()], ":")
        }
      ]
    ]
    """)
  end

  defp copy_files(igniter) do
    Enum.reduce(@files, igniter, fn file, igniter ->
      Igniter.create_new_file(
        igniter,
        Path.join("assets", file),
        File.read!(Ulfstack.template(Path.join("assets", file))),
        on_exists: :skip
      )
    end)
  end
end
