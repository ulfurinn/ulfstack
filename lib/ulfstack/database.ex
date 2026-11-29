defmodule Ulfstack.Database do
  @moduledoc false
  # Drops phx.new's `username: "postgres", password: "postgres"` from the dev
  # and test repo config, so the local database is reached as the current
  # user. Credentials other than those defaults are left alone.

  alias Igniter.Code.{Common, Function, Keyword}

  @files ~w(config/dev.exs config/test.exs)
  @defaults [username: "postgres", password: "postgres"]

  def install(igniter, ctx) do
    Enum.reduce(@files, igniter, fn file, igniter ->
      if Igniter.exists?(igniter, file) do
        Igniter.update_elixir_file(igniter, file, &drop_defaults(&1, ctx))
      else
        igniter
      end
    end)
  end

  defp drop_defaults(zipper, ctx) do
    with {:ok, zipper} <-
           Function.move_to_function_call(
             zipper,
             :config,
             3,
             &Function.argument_equals?(&1, 1, ctx.repo)
           ),
         {:ok, zipper} <- Function.move_to_nth_argument(zipper, 2) do
      {:ok, Enum.reduce(@defaults, zipper, &drop_default/2)}
    else
      _ -> {:ok, zipper}
    end
  end

  defp drop_default({key, default}, zipper) do
    with {:ok, value} <- Keyword.get_key(zipper, key),
         true <- Common.nodes_equal?(value, default),
         {:ok, zipper} <- Keyword.remove_keyword_key(zipper, key) do
      zipper
    else
      _ -> zipper
    end
  end
end
