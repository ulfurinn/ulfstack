defmodule Ulfstack.Components do
  @moduledoc false
  # Replaces the daisyUI-styled components, layouts and home page.
  #
  # Each file is only replaced while it still looks like the phx.new original,
  # so running the installer again doesn't clobber later edits. One that is
  # left alone is reported: either it was edited, or phx.new has changed and
  # the marker below no longer matches it.

  # The stock home page, and its test.
  @home_sentence "Peace of mind from prototype to production"

  def install(igniter, ctx) do
    web_dir = web_dir(ctx)
    assigns = [web_module: inspect(ctx.web_module), app_title: app_title(ctx)]

    igniter
    |> replace_generated(
      Path.join(web_dir, "components/core_components.ex"),
      Ulfstack.render("web/core_components.ex.eex", assigns),
      "daisyUI"
    )
    |> replace_generated(
      Path.join(web_dir, "components/layouts.ex"),
      Ulfstack.render("web/layouts.ex.eex", assigns),
      "navbar"
    )
    |> replace_generated(
      Path.join(web_dir, "controllers/page_html/home.html.heex"),
      Ulfstack.render("web/home.html.heex.eex", assigns),
      @home_sentence
    )
    |> fix_home_test(ctx, assigns[:app_title])
    |> Igniter.update_file(Path.join(web_dir, "components/layouts/root.html.heex"), fn source ->
      Rewrite.Source.update(source, :content, &fix_root_layout(&1, assigns[:app_title]))
    end)
  end

  defp web_dir(ctx), do: Path.join("lib", Macro.underscore(ctx.web_module))

  defp app_title(ctx), do: inspect(ctx.app_module)

  # Drop the daisyUI fallback stylesheet and title the pages after the app.
  defp fix_root_layout(content, app_title) do
    content
    |> String.split("\n")
    |> Enum.reject(&String.contains?(&1, "default.css"))
    |> Enum.join("\n")
    |> String.replace(~s(suffix=" · Phoenix Framework"), ~s(suffix=" · #{app_title}"))
  end

  # The generated test looks for a sentence on the stock home page.
  defp fix_home_test(igniter, ctx, title) do
    path =
      Path.join([
        "test",
        Macro.underscore(ctx.web_module),
        "controllers/page_controller_test.exs"
      ])

    if Igniter.exists?(igniter, path) do
      Igniter.update_file(igniter, path, fn source ->
        Rewrite.Source.update(source, :content, &String.replace(&1, @home_sentence, title))
      end)
    else
      igniter
    end
  end

  defp replace_generated(igniter, path, contents, marker) do
    if Igniter.exists?(igniter, path) do
      igniter = Igniter.include_existing_file(igniter, path)
      current = igniter.rewrite |> Rewrite.source!(path) |> Rewrite.Source.get(:content)

      cond do
        String.contains?(current, marker) ->
          Igniter.update_file(igniter, path, &Rewrite.Source.update(&1, :content, contents))

        same?(current, contents) ->
          igniter

        true ->
          Igniter.add_notice(
            igniter,
            "ulfstack left #{path} alone: it isn't the stock phx.new file. " <>
              "If you haven't edited it, phx.new has changed and ulfstack needs an update."
          )
      end
    else
      Igniter.create_new_file(igniter, path, contents)
    end
  end

  # Apart from formatting.
  defp same?(a, b), do: String.replace(a, ~r/\s/, "") == String.replace(b, ~r/\s/, "")
end
