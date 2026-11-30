defmodule Mix.Tasks.Ulfstack.Install.Docs do
  @moduledoc false

  def short_doc do
    "Turns a fresh `phx.new --no-tailwind` project into the ulfstack setup"
  end

  def example do
    "mix igniter.new my_app --with phx.new --with-args=\"--no-tailwind\" --install ulfstack@github:ulfurinn/ulfstack"
  end

  def long_doc do
    """
    #{short_doc()}

    * Replaces the `esbuild` Hex package with a pnpm-managed esbuild + Sass
      build script (`assets/build.mjs`) and wires it into the dev watcher and
      the `assets.*` aliases.
    * Replaces the daisyUI-styled core components, layouts and home page with
      plain markup and a small cascade-layered stylesheet, and gives the back
      button of the generated show pages a text.
    * Makes UUIDv7 primary keys and microsecond UTC timestamps the default,
      through a `MyApp.Schema` macro, the repo's migration defaults, the
      generator config and an override of the `phx.gen.schema` template.
    * Drops phx.new's default `postgres`/`postgres` credentials from the dev
      and test repo config, so the database is reached as the current user.
    * Adds a Dockerfile, GitHub Actions to test and build a multi-platform
      image, and a Renovate config that keeps their versions current.

    The project must be generated with `--no-tailwind` (and without
    `--no-esbuild`, whose `assets/js/app.js` this keeps).

    ## Example

    ```sh
    #{example()}
    ```
    """
  end
end

if Code.ensure_loaded?(Igniter) do
  defmodule Mix.Tasks.Ulfstack.Install do
    @shortdoc "#{__MODULE__.Docs.short_doc()}"

    @moduledoc __MODULE__.Docs.long_doc()

    use Igniter.Mix.Task

    alias Igniter.Code.Common
    alias Igniter.Project.TaskAliases

    @pnpm_deps ~w(topbar)
    @pnpm_dev_deps ~w(esbuild esbuild-sass-plugin sass)

    @impl Igniter.Mix.Task
    def info(_argv, _composing_task) do
      %Igniter.Mix.Task.Info{
        group: :ulfstack,
        example: __MODULE__.Docs.example(),
        only: [:dev],
        dep_opts: [runtime: false]
      }
    end

    @impl Igniter.Mix.Task
    def igniter(igniter) do
      cond do
        Igniter.Project.Deps.has_dep?(igniter, :tailwind) ->
          Igniter.add_issue(
            igniter,
            "ulfstack expects a project generated with `phx.new --no-tailwind`."
          )

        not Igniter.exists?(igniter, "assets/js/app.js") ->
          Igniter.add_issue(
            igniter,
            "ulfstack expects assets/js/app.js from `phx.new`; don't pass --no-esbuild."
          )

        true ->
          ctx = context(igniter)

          igniter
          |> Ulfstack.Assets.install(ctx)
          |> Ulfstack.Components.install(ctx)
          |> Ulfstack.Generators.install()
          |> Ulfstack.Schema.install(ctx)
          |> Ulfstack.Database.install(ctx)
          |> Ulfstack.Release.install(ctx)
          |> Igniter.add_task("cmd", ["--cd", "assets", "pnpm", "add" | @pnpm_deps])
          |> Igniter.add_task("cmd", [
            "--cd",
            "assets",
            "pnpm",
            "add",
            "--save-dev" | @pnpm_dev_deps
          ])
          |> Igniter.add_notice("""
          ulfstack: run `mix setup` to install the JS packages and build the assets.
          """)
      end
    end

    defp context(igniter) do
      app_module = Igniter.Project.Module.module_name_prefix(igniter)

      %{
        app: Igniter.Project.Application.app_name(igniter),
        app_module: app_module,
        web_module: Igniter.Libs.Phoenix.web_module(igniter),
        repo: Module.concat(app_module, Repo)
      }
    end

    # Shared helpers for the install steps.

    @doc false
    def set_alias(igniter, name, value) do
      quoted = Sourceror.parse_string!(inspect(value))

      igniter
      |> TaskAliases.add_alias(name, value)
      |> TaskAliases.modify_existing_alias(name, &{:ok, Common.replace_code(&1, quoted)})
    end
  end
else
  defmodule Mix.Tasks.Ulfstack.Install do
    @shortdoc "#{__MODULE__.Docs.short_doc()} | Install `igniter` to use"

    @moduledoc __MODULE__.Docs.long_doc()

    use Mix.Task

    def run(_argv) do
      Mix.shell().error("""
      The task 'ulfstack.install' requires igniter. Please install igniter and try again.

      For more information, see: https://hexdocs.pm/igniter/readme.html#installation
      """)

      exit({:shutdown, 1})
    end
  end
end
