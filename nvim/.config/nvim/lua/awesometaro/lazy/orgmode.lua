-- ノートは Emacs の Org / Org-roam (~/memos) と共用する。
-- ファイル形式に影響する設定は emacs/.emacs と揃えておくこと。

-- 標準のスラッグ生成は ASCII 英数字以外を全て "_" にするため、日本語の
-- タイトルが "____" になってしまう。Emacs の org-roam と同様に日本語を残す。
local function title_to_slug(title)
  local chars = {}
  for _, ch in ipairs(vim.fn.split(vim.fn.tolower(title), "\\zs")) do
    local keep
    if #ch == 1 then
      keep = ch:match("%w") ~= nil
    else
      -- 0: 空白, 1: 句読点・記号, 3: 絵文字, それ以外: 文字
      local class = vim.fn.charclass(ch)
      keep = class == 2 or class > 3
    end
    table.insert(chars, keep and ch or "_")
  end
  local slug = table.concat(chars):gsub("_+", "_"):gsub("^_", ""):gsub("_$", "")
  return slug
end

-- リンクはテーマの関数名の色 + 下線で表示する
local function set_highlights()
  local fg = vim.api.nvim_get_hl(0, { name = "Function", link = false }).fg
  vim.api.nvim_set_hl(0, "@org.hyperlink", { fg = fg, underline = true })
  vim.api.nvim_set_hl(0, "@org.hyperlink.desc", { fg = fg, underline = true })
end

-- 標準では、選択範囲に一致するノードがないと選択画面がすぐ閉じてしまい、
-- ビジュアル選択から新規作成できない。新規作成できる画面では閉じないようにする。
local function keep_select_open_when_missing()
  local Select = require("org-roam.core.ui.select")
  local new = Select.new
  function Select:new(opts)
    if opts and opts.allow_select_missing then
      opts.cancel_on_no_init_matches = false
    end
    return new(self, opts)
  end
end

-- WSL では img-clip が保存やコピーを Windows の PowerShell に任せるため、
-- Linux のパスを渡すと nvim を起動したドライブから解釈されて失敗する
-- (例: /mnt/c で起動すると /home/... が C:\home\... になる)。ここで補う。
local function fix_img_clip_for_wsl()
  local clipboard = require("img-clip.clipboard")
  local fs = require("img-clip.fs")

  local function system(cmd)
    local out = vim.fn.system(cmd):gsub("\r", ""):gsub("%s+$", "")
    return vim.v.shell_error == 0 and out ~= "" and out or nil
  end

  -- クリップボードの画像は Windows 形式のパス (\\wsl.localhost\...) で保存させる
  local save_image = clipboard.save_image
  clipboard.save_image = function(file_path)
    return save_image(system({ "wslpath", "-w", file_path }) or file_path)
  end

  -- エクスプローラーでコピーしたファイルや「パスのコピー」の Windows パスを
  -- Linux のパスに変換して返す
  local get_content = clipboard.get_content
  clipboard.get_content = function()
    local files = system({
      "powershell.exe",
      "-NoProfile",
      "-Command",
      "[Console]::OutputEncoding = [Text.Encoding]::UTF8;"
        .. " Get-Clipboard -Format FileDropList | ForEach-Object { $_.FullName }",
    })
    local content = files and files:match("^[^\n]+") or get_content()
    if not content then
      return nil
    end
    local path = content:match('^%s*"?(.-)"?%s*$')
    if path:match("^%a:\\") or path:match("^\\\\") then
      return system({ "wslpath", "-u", path }) or content
    end
    return content
  end

  -- ファイルのコピーは PowerShell を通さず nvim で行う
  fs.copy_file = function(src, dest)
    return vim.uv.fs_copyfile(src, dest) and true or nil
  end
end

return {
  {
    "nvim-orgmode/orgmode",
    event = "VeryLazy",
    ft = { "org" },
    init = function()
      vim.api.nvim_create_autocmd("ColorScheme", { callback = set_highlights })
      set_highlights()
      vim.api.nvim_create_autocmd("FileType", {
        pattern = "org",
        callback = function()
          -- リンクは説明文だけを表示し、強調記号も隠す。
          -- カーソル行は編集できるように元の記法のまま表示される。
          vim.opt_local.conceallevel = 2
        end,
      })
    end,
    opts = {
      -- <leader>oe のエクスポート (LaTeX/PDF など) は Emacs をバッチで動かす。
      -- ~/.emacs は読み込まず、エクスポート専用の設定を使う。
      emacs_config = {
        config_path = vim.fn.stdpath("config") .. "/org-export.el",
      },
      org_agenda_files = { "~/memos/*.org", "~/memos/roam/daily/*.org" },
      org_default_notes_file = "~/memos/inbox.org",
      org_todo_keywords = { "TODO(t)", "DOING(i)", "|", "DONE(d)" },
      org_todo_keyword_faces = { DOING = ":foreground #ff966c :weight bold" },
      -- 開いたときに折りたたまない (Emacs の既定と同じ)
      org_startup_folded = "showeverything",
      org_log_done = "time",
      org_log_into_drawer = "LOGBOOK",
      org_hide_emphasis_markers = true,
      -- 見出しの深さに合わせて本文を字下げしない (Emacs の既定と同じ)
      org_adapt_indentation = false,
      -- 表示上だけ見出しの深さに合わせて字下げする (ファイルは変わらない)
      org_startup_indented = true,
      org_capture_templates = {
        t = {
          description = "Task",
          template = "* TODO %?\nSCHEDULED: %t\n:PROPERTIES:\n:CREATED: %U\n:END:",
          headline = "Tasks",
        },
        n = {
          description = "Note",
          template = "* %?\ncreated_at: %U",
          headline = "Notes",
        },
      },
    },
  },
  {
    "nvim-orgmode/org-bullets.nvim",
    ft = { "org" },
    dependencies = { "nvim-orgmode/orgmode" },
    opts = {
      symbols = {
        checkboxes = {
          half = { "-", "@org.checkbox.halfchecked" },
          done = { "✓", "@org.keyword.done" },
          todo = { " ", "@org.keyword.todo" },
        },
      },
    },
  },
  {
    "chipsenkbeil/org-roam.nvim",
    event = "VeryLazy",
    ft = { "org" },
    dependencies = { "nvim-orgmode/orgmode" },
    config = function()
      require("org-roam.utils").title_to_slug = title_to_slug
      keep_select_open_when_missing()
      require("org-roam").setup({
        directory = "~/memos/roam",
        extensions = {
          dailies = {
            directory = "daily",
            templates = {
              d = {
                description = "daily",
                template = "* %<%H:%M> %?\n:PROPERTIES:\n:CREATED: %U\n:TYPE: idea\n:STATUS: draft\n:END:",
                target = "%<%Y-%m-%d>.org",
              },
              t = {
                description = "task",
                template = "* TODO %?\nSCHEDULED: %t\n:PROPERTIES:\n:CREATED: %U\n:TYPE: task\n:END:",
                target = "%<%Y-%m-%d>.org",
              },
            },
          },
        },
      })
    end,
  },
  {
    -- クリップボードの画像を保存してリンクを挿入する。
    -- 保存先とリンクの形式は Emacs の org-download に合わせる。
    "HakonHarnes/img-clip.nvim",
    ft = { "org" },
    config = function(_, opts)
      require("img-clip").setup(opts)
      if vim.fn.has("wsl") == 1 then
        fix_img_clip_for_wsl()
      end
    end,
    opts = {
      filetypes = {
        org = {
          dir_path = "images",
          -- 開いている org ファイルのあるディレクトリを基準にする
          relative_to_current_file = true,
          prompt_for_file_name = false,
          -- コピーした画像ファイルは元の場所を指さず images/ に複製する
          copy_images = true,
          formats = { "jpeg", "jpg", "png", "gif", "webp", "svg", "bmp" },
          template = "#+attr_org: :width 400px\n[[file:./$FILE_PATH]]$CURSOR",
        },
      },
    },
    keys = {
      { "<leader>P", "<cmd>PasteImage<cr>", ft = "org", desc = "Paste image" },
    },
  },
  {
    -- 画像リンクの下に画像を表示する (Windows Terminal の Sixel)。
    "3rd/image.nvim",
    build = false,
    ft = { "org" },
    -- herdr の中では Sixel を表示できないので読み込まない
    cond = function()
      return vim.env.HERDR_ENV == nil
    end,
    opts = {
      backend = "sixel",
      processor = "magick_cli",
      integrations = {
        org = { enabled = true, only_render_image_at_cursor = false },
        markdown = { enabled = false },
        asciidoc = { enabled = false },
        typst = { enabled = false },
        neorg = { enabled = false },
        syslang = { enabled = false },
      },
    },
  },
}
