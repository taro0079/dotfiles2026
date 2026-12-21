return {
  {
    -- nvim-cmp 用ソース (cmp-vimtex, cmp-spell) を blink.cmp で使うための互換レイヤー
    "saghen/blink.compat",
    version = "2.*",
    lazy = true,
    opts = {},
  },
  {
    "saghen/blink.cmp",
    -- リリースタグを使うと、ビルド済みのあいまい検索バイナリが自動で取得される
    version = "1.*",
    dependencies = {
      "L3MON4D3/LuaSnip",
      "saghen/blink.compat",
      "micangl/cmp-vimtex",
      "f3fora/cmp-spell",
    },
    ---@module "blink.cmp"
    ---@type blink.cmp.Config
    opts = {
      -- org-roam のノード選択画面では補完を出さない (<CR> が候補の確定に奪われるため)
      enabled = function()
        return vim.bo.filetype ~= "org-roam-select"
      end,
      keymap = {
        preset = "default",
        ["<Tab>"] = { "select_next", "snippet_forward", "fallback" },
        ["<S-Tab>"] = { "select_prev", "snippet_backward", "fallback" },
        -- 未選択なら先頭の候補を確定する
        ["<CR>"] = { "select_and_accept", "fallback" },
        ["<C-k>"] = false, -- digraph 入力を残す
      },
      snippets = { preset = "luasnip" },
      completion = {
        -- 最初の <Tab> で先頭の候補を選び、選択中の候補をバッファに仮挿入する
        list = { selection = { preselect = false, auto_insert = true } },
        accept = { auto_brackets = { enabled = false } },
        documentation = { auto_show = true },
      },
      sources = {
        default = { "lsp", "path", "snippets", "spell", "buffer" },
        per_filetype = {
          lua = { inherit_defaults = true, "lazydev" },
          org = { inherit_defaults = true, "orgmode" },
          tex = { "vimtex", "siunitx_v3", "lsp", "path", "snippets", "buffer" },
        },
        providers = {
          lazydev = {
            name = "LazyDev",
            module = "lazydev.integrations.blink",
            score_offset = 100,
          },
          orgmode = {
            name = "Orgmode",
            module = "orgmode.org.autocompletion.blink",
          },
          spell = {
            name = "spell",
            module = "blink.compat.source",
            -- LSP や buffer の候補より下に出す
            score_offset = -20,
            max_items = 5,
          },
          vimtex = {
            name = "vimtex",
            module = "blink.compat.source",
          },
          siunitx_v3 = {
            name = "siunitx",
            module = "utils.blink_siunitx",
          },
        },
      },
      -- 打ち間違いの許容 (既定: 4 文字につき 1 個) は Rust 実装でのみ有効
      fuzzy = { implementation = "prefer_rust_with_warning" },
      cmdline = { enabled = false },
    },
  },
}
