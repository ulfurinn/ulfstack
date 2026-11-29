defmodule Ulfstack.DatabaseTest do
  use ExUnit.Case, async: true

  import Igniter.Test

  @repo_config """
  import Config

  config :test, Test.Repo,
    username: "postgres",
    password: "postgres",
    hostname: "localhost",
    database: "test_dev",
    pool_size: 10
  """

  defp content(igniter, path) do
    igniter.rewrite |> Rewrite.source!(path) |> Rewrite.Source.get(:content)
  end

  test "drops phx.new's default credentials from dev and test" do
    igniter =
      test_project(files: %{"config/dev.exs" => @repo_config, "config/test.exs" => @repo_config})
      |> Ulfstack.Database.install(%{app: :test, repo: Test.Repo})

    for path <- ["config/dev.exs", "config/test.exs"] do
      config = content(igniter, path)
      refute config =~ "username:"
      refute config =~ "password:"
      assert config =~ ~s(hostname: "localhost")
      assert config =~ ~s(database: "test_dev")
    end
  end

  test "leaves credentials that aren't the defaults alone" do
    custom = String.replace(@repo_config, ~s(password: "postgres"), ~s(password: "secret"))

    igniter =
      test_project(files: %{"config/dev.exs" => custom})
      |> Ulfstack.Database.install(%{app: :test, repo: Test.Repo})

    assert content(igniter, "config/dev.exs") =~ ~s(password: "secret")
  end
end
