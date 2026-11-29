defmodule Ulfstack.SchemaTest do
  use ExUnit.Case, async: true

  # The relevant part of Phoenix 1.8's phx.gen.schema/schema.ex.eex.
  @upstream """
  defmodule <%= inspect schema.module %> do
    use Ecto.Schema
    import Ecto.Changeset
  <%= if schema.prefix do %>
    @schema_prefix :<%= schema.prefix %><% end %><%= if schema.binary_id do %>
    @primary_key {:<%= primary_key %>, :binary_id, autogenerate: true}
    @foreign_key_type :binary_id<% else %><%= if schema.opts[:primary_key] do %>
    @primary_key {:<%= schema.opts[:primary_key] %>, :id, autogenerate: true}<% end %><% end %>
    schema <%= inspect schema.table %> do
    end
  end
  """

  defp render(template, binary_id, primary_key) do
    schema = %{
      module: Shop.Product,
      binary_id: binary_id,
      prefix: nil,
      opts: [],
      table: "products"
    }

    EEx.eval_string(template, schema: schema, primary_key: primary_key)
  end

  test "binary_id schemas use the app's schema macro" do
    {:ok, template} = Ulfstack.Schema.patch_template(@upstream, Shop.Schema)
    code = render(template, true, :id)

    assert code =~ "use Shop.Schema"
    refute code =~ "@primary_key"
    refute code =~ "@foreign_key_type"
  end

  test "a custom primary key name keeps a UUIDv7 key" do
    {:ok, template} = Ulfstack.Schema.patch_template(@upstream, Shop.Schema)
    code = render(template, true, "uid")

    assert code =~ "use Shop.Schema"
    assert code =~ "@primary_key {:uid, Ecto.UUID, autogenerate: [version: 7]}"
  end

  test "integer-key schemas stay on Ecto.Schema" do
    {:ok, template} = Ulfstack.Schema.patch_template(@upstream, Shop.Schema)
    assert render(template, false, :id) =~ "use Ecto.Schema"
  end

  test "an unrecognised template is refused" do
    assert Ulfstack.Schema.patch_template("defmodule X do\nend\n", Shop.Schema) == :error
  end
end
