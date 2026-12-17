return {
  "lervag/vimtex",
  lazy = false,
  init = function()
    -- macOS は Skim、WSLg (Wayland) では xdotool に依存しない zathura_simple を使う
    vim.g.vimtex_view_method = vim.fn.has("mac") == 1 and "skim" or "zathura_simple"
    vim.g.vimtex_compiler_method = "latexmk"
  end,
}
