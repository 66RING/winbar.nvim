local config = require("winbar.config")
local api = vim.api
local fn = vim.fn

local status_web_devicons_ok, web_devicons = pcall(require, 'nvim-web-devicons')

---@class Winbar
---@field update function Update the winbar for current window
---@field toggle function Toggle winbar on/off
---@field setup function Setup the winbar plugin with user options
---@field define_highlights function Define winbar highlight groups
local M = {}

local winbar_sep = "%#WinBarSeparator#"
local winbar_file = "%#WinBarFile#"
local winbar_symbol = "%#WinBarSymbol#"
local winbar_empty = "%#WinBarEmpty#"

-- Debounce timer
local update_debounce_timer = nil
local debounce_ms = 0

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

---@param kind number The LSP SymbolKind number
---@return string icon The icon for the symbol kind
---@return string hl The highlight group for the icon
local function get_icon(kind)
  local kind_name = kind_names[kind]
  if not kind_name then
    return "", ""
  end

  local icons = config.options.icons
  local icon_highlights = config.options.icon_highlights

  local icon = icons[kind_name] or ""
  local hl = icon_highlights and icon_highlights[kind_name] or ""

  return icon, hl
end

---Check if winbar should be displayed for current buffer
---@return boolean show Whether to show the winbar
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

  local clients = vim.lsp.get_active_clients({ bufnr = bufnr })
  if #clients == 0 then
    return false
  end

  return true
end

---Get formatted file name with icon
---@return string filename The formatted filename or path
local function get_file_name()
  local bufnr = api.nvim_get_current_buf()
  local filepath = api.nvim_buf_get_name(bufnr)

  if config.options.file_formatter then
    return config.options.file_formatter(filepath)
  end

  local display_path
  if config.options.show_file_path then
    -- Show relative path if possible, otherwise full path
    local path_str = fn.fnamemodify(filepath, ":~:.")
    -- Split path and join with separator highlight
    local parts = vim.split(path_str, "/", { plain = true })
    local sep = config.options.symbols.separator
    local sep_hl = winbar_sep .. sep

    display_path = table.concat(parts, sep_hl .. winbar_file)
  else
    -- Show only filename
    display_path = fn.fnamemodify(filepath, ":t")
  end

  if status_web_devicons_ok then
    local filename = fn.fnamemodify(filepath, ":t")
    local icon, icon_hl = web_devicons.get_icon(filename)
    if icon ~= "" and icon ~= nil and icon_hl ~= "" and icon_hl ~= nil then
      return " " .. "%#" .. icon_hl .. "#" .. icon .. "%*" .. winbar_file .. " " .. display_path
    else
      return " " .. icon .. " " .. display_path
    end
  end

  return display_path
end

---Get symbol hierarchy containing cursor position
---@param params table LSP document symbol params with position
---@param result table LSP document symbol result (hierarchical)
---@return table symbols List of parent symbols containing cursor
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

---Get LSP document symbols for current buffer (async callback)
---@param callback function Callback function(symbols)
local function get_lsp_symbols(callback)
  local bufnr = api.nvim_get_current_buf()
  local params = {
    textDocument = vim.lsp.util.make_text_document_params(bufnr),
    position = { line = api.nvim_win_get_cursor(0)[1] - 1, character = 0 },
  }

  local clients = vim.lsp.get_active_clients({ bufnr = bufnr })
  if #clients == 0 then
    callback({})
    return
  end

  vim.lsp.buf_request(bufnr, "textDocument/documentSymbol", params, function(err, result, ctx)
    if err or not result then
      callback({})
      return
    end

    -- Handle different response formats
    local symbols
    if result[1] and result[1].result then
      symbols = get_symbol_at_cursor(params, result[1].result)
    elseif type(result) == "table" then
      symbols = get_symbol_at_cursor(params, result)
    else
      symbols = {}
    end

    callback(symbols)
  end)
end

---Create clickable winbar item for a symbol
---@param text string The display text for the item
---@param symbol table LSP symbol with range information
---@param index number Unique index for this symbol
---@return string item Clickable winbar item expression
local function create_clickable_item(text, symbol, index)
  if not symbol or not symbol.range then
    return text
  end

  local start_line = symbol.range.start.line + 1
  local start_col = symbol.range.start.character + 1

  local func_name = "goto_symbol_" .. index
  M[func_name] = function()
    api.nvim_win_set_cursor(0, { start_line, start_col - 1 })
  end

  return "%" .. start_line .. "@v:lua.require'winbar'." .. func_name .. "@" .. text
end

---Build the winbar expression string
---@param symbols table List of symbols to display
---@return string winbar_value The complete winbar expression
local function build_winbar(symbols)
  local items = {}

  if config.options.show_file then
    local filename = get_file_name()
    table.insert(items, winbar_file .. filename)
  end

  if #symbols > 0 then
    local symbol_items = {}
    for i, symbol in ipairs(symbols) do
      local icon, icon_hl = get_icon(symbol.kind)
      local name = symbol.name or ""

      -- Build text with icon highlight
      -- icon uses its own highlight, name uses WinBarSymbol highlight
      local text = ""
      if icon ~= "" and icon_hl ~= "" then
        text = "%#" .. icon_hl .. "#" .. icon .. "%*" .. winbar_symbol .. " " .. name
      elseif icon ~= "" then
        text = icon .. " " .. name
      else
        text = name
      end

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

---Update winbar for current window
function M.update()
  if not config.options.enabled then
    api.nvim_set_option_value("winbar", nil, { scope = "local" })
    return
  end

  if not should_show() then
    api.nvim_set_option_value("winbar", nil, { scope = "local" })
    return
  end

  -- Cancel existing debounce timer
  if update_debounce_timer then
    local ok = pcall(function()
      update_debounce_timer:stop()
      update_debounce_timer:close()
    end)
    update_debounce_timer = nil
  end

  -- Create new debounce timer
  update_debounce_timer = vim.defer_fn(function()
    update_debounce_timer = nil

    -- Show file path immediately
    local items = {}
    if config.options.show_file then
      local filename = get_file_name()
      table.insert(items, winbar_file .. filename)
    end
    api.nvim_set_option_value("winbar", table.concat(items, ""), { scope = "local" })

    -- Get symbols asynchronously
    get_lsp_symbols(function(symbols)
      local winbar_value = build_winbar(symbols)
      api.nvim_set_option_value("winbar", winbar_value, { scope = "local" })
    end)
  end, debounce_ms)
end

---Toggle winbar on/off
---@return boolean enabled New enabled state
function M.toggle()
  config.options.enabled = not config.options.enabled

  -- Update all windows
  for _, win in ipairs(api.nvim_list_wins()) do
    local buf = api.nvim_win_get_buf(win)
    if config.options.enabled then
      -- Re-enable winbar for buffers that should show it
      local clients = vim.lsp.get_active_clients({ bufnr = buf })
      if #clients > 0 then
        api.nvim_win_call(win, function()
          M.update()
        end)
      end
    else
      -- Disable winbar
      api.nvim_win_set_option(win, "winbar", "")
    end
  end

  return config.options.enabled
end

---Setup winbar plugin with user configuration
---@param opts table|nil User configuration options
function M.setup(opts)
  config.setup(opts)

  api.nvim_create_autocmd("LspAttach", {
    callback = function(event)
      local bufnr = event.buf
      local client = vim.lsp.get_client_by_id(event.data.client_id)

      if client and client.server_capabilities.documentSymbolProvider then
        api.nvim_create_autocmd(config.options.events, {
          buffer = bufnr,
          callback = function()
            M.update()
          end,
          desc = "Update winbar for buffer " .. bufnr,
        })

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

  M.define_highlights()
end

---Define default winbar highlight groups
function M.define_highlights()
  local hl = api.nvim_set_hl
  local hl_group = config.options.highlights

  hl(0, "WinBarFile", { link = hl_group.file, default = true })
  hl(0, "WinBarSymbol", { link = hl_group.symbol, default = true })
  hl(0, "WinBarSeparator", { link = hl_group.separator, default = true })
  hl(0, "WinBarEmpty", { link = hl_group.empty, default = true })
end

return M
