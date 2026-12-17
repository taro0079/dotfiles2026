-- blink.cmp 用の補完ソース
-- VimTeX 同梱の siunitx 候補は v2 相当で \qty などが無いため、v3 のコマンドを補う
local source = {}

local commands = {
  "qty",
  "qtylist",
  "qtyproduct",
  "qtyrange",
  "unit",
  "numproduct",
  "complexnum",
  "complexqty",
}

function source.new()
  return setmetatable({}, { __index = source })
end

function source:get_completions(ctx, callback)
  local vimtex = vim.b[ctx.bufnr].vimtex
  local is_cmd = ctx.line:sub(1, ctx.cursor[2]):match("\\%a*$")
  local items = {}
  if is_cmd and vimtex and vimtex.packages and vimtex.packages.siunitx then
    items = vim.tbl_map(function(name)
      return {
        label = name,
        kind = vim.lsp.protocol.CompletionItemKind.Function,
        labelDetails = { description = "siunitx" },
      }
    end, commands)
  end
  callback({ items = items, is_incomplete_forward = false, is_incomplete_backward = false })
end

return source
