defmodule Ulfstack.Release do
  @moduledoc false
  # A Docker image build on Alpine, and GitHub Actions to test the project and
  # build the image, with Renovate annotations to keep their versions current.
  #
  # Elixir and OTP are pinned to the versions running the installer; Renovate
  # takes it from there.

  @alpine_version "3.24.4"

  def install(igniter, ctx) do
    assigns = [
      app: ctx.app,
      elixir_version: System.version(),
      otp_version: otp_version(),
      alpine_version: @alpine_version,
      postgres: Igniter.Project.Deps.has_dep?(igniter, :postgrex)
    ]

    igniter
    |> create("Dockerfile", Ulfstack.render("release/Dockerfile.eex", assigns))
    |> create(".dockerignore", File.read!(Ulfstack.template("release/dockerignore")))
    |> create(
      ".github/workflows/test.yaml",
      Ulfstack.render("release/workflows/test.yaml.eex", assigns)
    )
    |> create(
      ".github/workflows/build.yaml",
      File.read!(Ulfstack.template("release/workflows/build.yaml"))
    )
    |> create(
      ".github/workflows/image.yaml",
      File.read!(Ulfstack.template("release/workflows/image.yaml"))
    )
    # Upstream's release module and rel/overlays (bin/server, bin/migrate).
    |> Igniter.add_task("phx.gen.release")
  end

  defp create(igniter, path, contents),
    do: Igniter.create_new_file(igniter, path, contents, on_exists: :skip)

  defp otp_version do
    [:code.root_dir(), "releases", :erlang.system_info(:otp_release), "OTP_VERSION"]
    |> Path.join()
    |> File.read!()
    |> String.trim()
  end
end
