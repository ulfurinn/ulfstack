defmodule Ulfstack.Components do
  @moduledoc false
  # Replaces the daisyUI-styled components, layouts and home page.
  #
  # Each file is only replaced while it still looks like the phx.new original,
  # so running the installer again doesn't clobber later edits.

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
      "phoenixframework.org"
    )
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

  defp replace_generated(igniter, path, contents, marker) do
    if Igniter.exists?(igniter, path) do
      igniter
      |> Igniter.include_existing_file(path)
      |> Igniter.update_file(path, fn source ->
        if String.contains?(Rewrite.Source.get(source, :content), marker) do
          Rewrite.Source.update(source, :content, contents)
        else
          source
        end
      end)
    else
      Igniter.create_new_file(igniter, path, contents)
    end
  end
end
