defmodule Ulfstack.Generators do
  @moduledoc false
  # Text instead of an icon on the generated pages' back button: no icon set
  # is bundled, so the button would be empty. The other generated buttons have
  # text next to their icons.

  @templates ["phx.gen.live/show.ex.eex", "phx.gen.html/show.html.heex.eex"]

  def install(igniter), do: Enum.reduce(@templates, igniter, &override(&2, &1))

  # As in Ulfstack.Schema, the override is derived from the installed Phoenix's
  # own template, so it tracks upstream.
  defp override(igniter, template) do
    target = Path.join("priv/templates", template)

    with false <- Igniter.exists?(igniter, target),
         {:ok, upstream} <-
           File.read(Application.app_dir(:phoenix, Path.join("priv/templates", template))),
         {:ok, contents} <- patch_template(upstream) do
      Igniter.create_new_file(igniter, target, contents)
    else
      true ->
        igniter

      _ ->
        Igniter.add_warning(igniter, """
        ulfstack: couldn't derive #{target} from Phoenix's template; check that \
        the back button on generated show pages isn't empty.
        """)
    end
  end

  # Alone on its line, so alone in its button.
  @icon ~r/^(\s*)<\.icon name="hero-arrow-left" \/>$/m

  @doc false
  def patch_template(upstream) do
    if Regex.match?(@icon, upstream),
      do: {:ok, Regex.replace(@icon, upstream, "\\1Back")},
      else: :error
  end
end
