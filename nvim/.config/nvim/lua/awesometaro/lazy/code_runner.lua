-- quickrun 風に、開いているファイルをそのまま実行する
return {
  "CRAG666/code_runner.nvim",
  cmd = { "RunCode", "RunFile", "RunClose" },
  keys = {
    { "<leader>x", "<cmd>w<CR><cmd>RunFile<CR>", desc = "CodeRunner: 現在のファイルを実行" },
    { "<leader>X", "<cmd>RunClose<CR>", desc = "CodeRunner: 実行結果を閉じる" },
  },
  opts = {
    mode = "term",
    focus = false,
    startinsert = false,
    term = {
      position = "bot",
      size = 12,
    },
    filetype = {
      -- uv run: 親ディレクトリの pyproject.toml/.venv や PEP 723 のインライン依存を自動で使う
      python = "cd $dir && PYTHONUNBUFFERED=1 uv run $fileName",
    },
  },
}
