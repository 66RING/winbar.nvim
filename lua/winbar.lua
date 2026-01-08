local config = require("winbar.config")
local api = vim.api
local fn = vim.fn

local status_web_devicons_ok, web_devicons = pcall(require, 'nvim-web-devicons')

local M = {}

local winbar_sep = "%#WinBarSeparator#"
local winbar_file = "%#WinBarFile#"
local winbar_symbol = "%#WinBarSymbol#"
local winbar_empty = "%#WinBarEmpty#"

local SymbolKind = {
  File = 1,
  Module = 2,
  Namespace = 3,
  Package = 4,
  Class = 5,
  Method = 6,
  Property = 7,
  Field = 8,
  Constructor = 9,
  Enum = 10,
  Interface = 11,
  Function = 12,
  Variable = 13,
  Constant = 14,
  String = 15,
  Number = 16,
  Boolean = 17,
  Array = 18,
  Object = 19,
  Key = 20,
  Null = 21,
  EnumMember = 22,
  Struct = 23,
  Event = 24,
  Operator = 25,
  TypeParameter = 26,
}

local kind_names = {
  [1] = "File",
  [2] = "Module",
  [3] = "Namespace",
  [4] = "Package",
  [5] = "Class",
  [6] = "Method",
  [7] = "Property",
  [8] = "Field",
  [9] = "Constructor",
  [10] = "Enum",
  [11] = "Interface",
  [12] = "Function",
  [13] = "Variable",
  [14] = "Constant",
  [15] = "String",
  [16] = "Number",
  [17] = "Boolean",
  [18] = "Array",
  [19] = "Object",
  [20] = "Key",
  [21] = "Null",
  [22] = "EnumMember",
  [23] = "Struct",
  [24] = "Event",
  [25] = "Operator",
  [26] = "TypeParameter",
}

local function get_icon(kind)
  local kind_name = kind_names[kind]
  if not kind_name then
    return ""
  end

  -- -- 默认 LSP 符号图标集
  -- local default_icons = {
  --   File = " ",
  --   Module = " ",
  --   Namespace = " ",
  --   Package = " ",
  --   Class = " ",
  --   Method = " ",
  --   Property = " ",
  --   Field = " ",
  --   Constructor = " ",
  --   Enum = " ",
  --   Interface = " ",
  --   Function = " ",
  --   Variable = " ",
  --   Constant = " ",
  --   String = " ",
  --   Number = " ",
  --   Boolean = " ",
  --   Array = " ",
  --   Object = " ",
  --   Key = " ",
  --   Null = " ",
  --   EnumMember = " ",
  --   Struct = " ",
  --   Event = " ",
  --   Operator = " ",
  --   TypeParameter = " ",
  -- }

  local icons = config.options.icons
  local icon = icons[kind_name]

  -- -- 如果配置的图标为空，使用默认图标集
  -- if not icon or icon == "" then
  --   icon = default_icons[kind_name] or ""
  -- end

  return icon
end

local function should_show()
  local bufnr = api.nvim_get_current_buf()
  local filetype = api.nvim_buf_get_option(bufnr, "filetype")
  local buftype = api.nvim_buf_get_option(bufnr, "buftype")

  for _, ft in ipairs(config.options.exclude.filetypes) do
    if filetype == ft then
      return false
    end
  end

  for _, bt in ipairs(config.options.exclude.buftypes) do
    if buftype == bt then
      return false
    end
  end

  -- 只在有 LSP 客户端时显示
  local clients = vim.lsp.get_active_clients({ bufnr = bufnr })
  if #clients == 0 then
    return false
  end

  return true
end

local function get_file_name()
  local bufnr = api.nvim_get_current_buf()
  local filepath = api.nvim_buf_get_name(bufnr)
  local filename = fn.fnamemodify(filepath, ":t")

  if config.options.file_formatter then
    return config.options.file_formatter(filepath)
  end

  if status_web_devicons_ok then
    local icon, icon_highlight = web_devicons.get_icon(filename)
    if icon then
      return icon .. " " .. filename
    end
  end

  return filename
end

local function get_symbol_at_cursor(params, result)
  if not result or vim.tbl_isempty(result) then
    return {}
  end

  local cursor_line = params.position.line
  local symbols = {}
  local current = result

  while true do
    local found = false
    for _, symbol in ipairs(current) do
      local range = symbol.range or symbol.selectionRange
      if range then
        local start_line = range.start.line
        local end_line = range["end"].line

        if start_line <= cursor_line and end_line >= cursor_line then
          table.insert(symbols, symbol)

          if symbol.children then
            current = symbol.children
            found = true
            break
          else
            return symbols
          end
        end
      end
    end

    if not found then
      break
    end
  end

  return symbols
end

local function get_lsp_symbols()
  local bufnr = api.nvim_get_current_buf()
  local params = {
    textDocument = vim.lsp.util.make_text_document_params(bufnr),
    position = { line = api.nvim_win_get_cursor(0)[1] - 1, character = 0 },
  }

  local clients = vim.lsp.get_active_clients({ bufnr = bufnr })
  if #clients == 0 then
    return {}
  end

  local results, err = vim.lsp.buf_request_sync(bufnr, "textDocument/documentSymbol", params, 1000)

  if not results or vim.tbl_isempty(results) then
    return {}
  end

  for client_id, result in pairs(results) do
    if result and result.result then
      if result.result[1] and result.result[1].result then
        return get_symbol_at_cursor(params, result.result[1].result)
      else
        return get_symbol_at_cursor(params, result.result)
      end
    end
  end

  return {}
end

local function create_clickable_item(text, symbol, index)
  if not symbol or not symbol.range then
    return text
  end

  local start_line = symbol.range.start.line + 1
  local start_col = symbol.range.start.character + 1

  return "%" .. index .. "@v:lua.require'winbar'.goto_symbol@" .. text
end

function M.goto_symbol(line, col, _)
  api.nvim_win_set_cursor(0, { line, col - 1 })
end

local function build_winbar()
  local items = {}

  if config.options.show_file then
    local filename = get_file_name()
    table.insert(items, winbar_file .. filename)
  end

  local symbols = get_lsp_symbols()

  if #symbols > 0 then
    local symbol_items = {}
    for i, symbol in ipairs(symbols) do
      local icon = get_icon(symbol.kind)
      local name = symbol.name or ""
      local text = icon .. " " .. name

      local clickable = create_clickable_item(text, symbol, i)
      table.insert(symbol_items, winbar_symbol .. clickable)
    end

    if #symbol_items > 0 then
      if config.options.show_file and #items > 0 then
        table.insert(items, winbar_sep .. config.options.symbols.separator)
      end
      for _, item in ipairs(symbol_items) do
        table.insert(items, item)
        if _ < #symbol_items then
          table.insert(items, winbar_sep .. config.options.symbols.separator)
        end
      end
    end
  end

  if #items == 0 then
    return ""
  end

  return table.concat(items, "")
end

function M.update()
  if not config.options.enabled then
    api.nvim_set_option_value("winbar", nil, { scope = "local" })
    return
  end

  if not should_show() then
    api.nvim_set_option_value("winbar", nil, { scope = "local" })
    return
  end

  local winbar_value = build_winbar()
  api.nvim_set_option_value("winbar", winbar_value, { scope = "local" })
end

function M.setup(opts)
  config.setup(opts)

  -- 监听 LSP attach 事件
  api.nvim_create_autocmd("LspAttach", {
    callback = function(event)
      local bufnr = event.buf
      local client = vim.lsp.get_client_by_id(event.data.client_id)

      if client and client.server_capabilities.documentSymbolProvider then
        -- 为这个 buffer 创建更新 autocmd
        api.nvim_create_autocmd(config.options.events, {
          buffer = bufnr,
          callback = function()
            M.update()
          end,
          desc = "Update winbar for buffer " .. bufnr,
        })

        -- 立即更新一次
        vim.schedule(function()
          M.update()
        end)
      end
    end,
    desc = "Setup winbar for LSP buffers",
  })

  api.nvim_create_autocmd("ColorScheme", {
    callback = function()
      M.define_highlights()
    end,
    desc = "Define winbar highlights",
  })

  api.nvim_create_user_command("WinbarDebug", M.debug, { desc = "Debug winbar" })

  M.define_highlights()
end

function M.define_highlights()
  local hl = api.nvim_set_hl

  hl(0, "WinBarFile", { link = "WinBar", default = true })
  hl(0, "WinBarSymbol", { link = "WinBar", default = true })
  hl(0, "WinBarSeparator", { link = "Comment", default = true })
  hl(0, "WinBarEmpty", { link = "WinBar", default = true })
end

function M.debug()
  local bufnr = api.nvim_get_current_buf()
  local filepath = api.nvim_buf_get_name(bufnr)
  local filetype = api.nvim_buf_get_option(bufnr, "filetype")
  local clients = vim.lsp.get_active_clients({ bufnr = bufnr })

  print("=== WinBar Debug ===")
  print("File: " .. filepath)
  print("Filetype: " .. filetype)
  print("LSP Clients: " .. #clients)

  if #clients > 0 then
    for _, client in ipairs(clients) do
      print("  - " .. client.name)
    end
  end

  local symbols = get_lsp_symbols()
  print("Symbols found: " .. #symbols)
  for i, symbol in ipairs(symbols) do
    print("  " .. i .. ": " .. (symbol.name or "") .. " (kind: " .. (symbol.kind or "?") .. ")")
  end
end

return M
