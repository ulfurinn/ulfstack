defmodule Ulfstack do
  @moduledoc """
  An Igniter installer that turns a fresh `phx.new --no-tailwind` project into
  the ulfstack setup. See `Mix.Tasks.Ulfstack.Install`.
  """

  @doc false
  def template(path), do: Application.app_dir(:ulfstack, Path.join("priv/templates", path))

  @doc false
  def render(path, assigns), do: EEx.eval_file(template(path), assigns: assigns)
end
