defmodule Ulfstack.ComponentsTest do
  use ExUnit.Case, async: true

  import Igniter.Test

  @home "lib/test_web/controllers/page_html/home.html.heex"
  @home_test "test/test_web/controllers/page_controller_test.exs"

  # The sentence the stock home page shows and its test looks for.
  @stock_home """
  <Layouts.flash_group flash={@flash} />
  <p>
    Peace of mind from prototype to production.
  </p>
  """

  @stock_test """
  defmodule TestWeb.PageControllerTest do
    use TestWeb.ConnCase

    test "GET /", %{conn: conn} do
      conn = get(conn, ~p"/")
      assert html_response(conn, 200) =~ "Peace of mind from prototype to production"
    end
  end
  """

  @replaced_home Ulfstack.render("web/home.html.heex.eex",
                   app_title: "Test",
                   web_module: "TestWeb"
                 )

  defp install(files) do
    test_project(
      files:
        Map.merge(%{"lib/test_web/components/layouts/root.html.heex" => "<html></html>\n"}, files)
    )
    |> Ulfstack.Components.install(%{web_module: TestWeb, app_module: Test})
  end

  defp content(igniter, path),
    do: igniter.rewrite |> Rewrite.source!(path) |> Rewrite.Source.get(:content)

  test "replaces the stock home page, and what its test looks for" do
    igniter = install(%{@home => @stock_home, @home_test => @stock_test})

    assert content(igniter, @home) == @replaced_home
    assert content(igniter, @home_test) =~ ~s(html_response(conn, 200\) =~ "Test")
    refute content(igniter, @home_test) =~ "Peace of mind"
  end

  test "leaves an edited home page alone, and says so" do
    igniter = install(%{@home => "<h1>Mine</h1>\n", @home_test => "# mine\n"})

    assert content(igniter, @home) == "<h1>Mine</h1>\n"
    assert Enum.any?(igniter.notices, &(&1 =~ @home))
  end

  test "says nothing about a file it has already replaced" do
    igniter = install(%{@home => @replaced_home})

    refute Enum.any?(igniter.notices, &(&1 =~ @home))
  end
end
