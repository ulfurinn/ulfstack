defmodule Ulfstack.GeneratorsTest do
  use ExUnit.Case, async: true

  # The actions of Phoenix 1.8's phx.gen.live/show.ex.eex.
  @upstream """
        <:actions>
          <.button navigate={~p"<%= schema.route_prefix %>"}>
            <.icon name="hero-arrow-left" />
          </.button>
          <.button variant="primary" navigate={~p"<%= schema.route_prefix %>/edit"}>
            <.icon name="hero-pencil-square" /> Edit <%= schema.singular %>
          </.button>
        </:actions>
  """

  test "the back button says so" do
    assert Ulfstack.Generators.patch_template(@upstream) ==
             {:ok, String.replace(@upstream, ~s(<.icon name="hero-arrow-left" />), "Back")}
  end

  test "an unrecognised template is refused" do
    assert Ulfstack.Generators.patch_template("<.button>Back</.button>") == :error
  end

  test "a button whose icon comes with text is left alone" do
    assert Ulfstack.Generators.patch_template(
             ~s(<.button><.icon name="hero-arrow-left" /> All products</.button>\n)
           ) == :error
  end
end
