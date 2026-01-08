local M = {}

M.defaults = {
  enabled = true,
  show_file = true,
  file_formatter = nil,
  symbols = {
    separator = " " .. ">" .. " ",
    icon = "",
  },
  exclude = {
    filetypes = {},
    buftypes = {},
  },
  events = {
    "BufEnter",
    "CursorMoved",
    "BufWinEnter",
    "BufWritePost",
  },
  icons = {
    File = "",
    Module = "",
    Namespace = "",
    Package = "",
    Class = "",
    Method = "m",
    Property = "",
    Field = "",
    Constructor = "",
    Enum = "",
    Interface = "",
    Function = "",
    Variable = "",
    Constant = "",
    String = "",
    Number = "",
    Boolean = "",
    Array = "",
    Object = "",
    Key = "",
    Null = "",
    EnumMember = "",
    Struct = "",
    Event = "",
    Operator = "",
    TypeParameter = "",
  },
}

M.options = {}

function M.setup(opts)
  M.options = vim.tbl_deep_extend("force", M.defaults, opts or {})
end

return M
