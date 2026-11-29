defmodule Ulfstack.AssetsTest do
  use ExUnit.Case, async: true

  import Igniter.Test

  @app_js """
  import {LiveSocket} from "phoenix_live_view"
  import topbar from "../vendor/topbar"
  topbar.config({barColors: {0: "#29d"}})
  """

  test "imports topbar from npm instead of the vendored copy" do
    test_project(
      files: %{"assets/js/app.js" => @app_js, "assets/vendor/topbar.js" => "// vendored"}
    )
    |> Ulfstack.Assets.unvendor_topbar()
    |> assert_content_equals("assets/js/app.js", """
    import {LiveSocket} from "phoenix_live_view"
    import topbar from "topbar"
    topbar.config({barColors: {0: "#29d"}})
    """)
    |> assert_rms(["assets/vendor/topbar.js"])
  end

  test "keeps the vendored copy when app.js no longer imports it" do
    app_js = String.replace(@app_js, ~s(import topbar from "../vendor/topbar"\n), "")

    test_project(
      files: %{"assets/js/app.js" => app_js, "assets/vendor/topbar.js" => "// vendored"}
    )
    |> Ulfstack.Assets.unvendor_topbar()
    |> assert_unchanged("assets/js/app.js")
    |> assert_rms([])
  end
end
