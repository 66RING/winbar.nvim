local M = {}

M.defaults = {
  enabled = true,
  show_file = true,
  show_file_path = true,
  file_formatter = nil,
  symbols = {
    separator = " > ",
    icon = "",
  },
  exclude = {
    filetypes = {},
    buftypes = {},
  },
  highlights = {
    file = "WinBar",
    symbol = "WinBar",
    separator = "Comment",
    empty = "WinBar",
  },
  events = {
    "BufEnter",
    "CursorMoved",
    "BufWinEnter",
    "BufWritePost",
  },
  icons = {
    File ='',
    Module ='',
    Namespace ='',
    Package ='',
    Class ='',
    Method ='',
    Property ='',
    Field ='',
    Constructor ='',
    Enum ='',
    Interface ='',
    Function ='󰡱',
    Variable ='',
    Constant ='',
    String ='󰅳',
    Number ='󰎠',
    Boolean ='',
    Array ='󰅨',
    Object ='',
    Key ='',
    Null ='󰟢',
    EnumMember ='',
    Struct ='',
    Event ='',
    Operator ='',
    TypeParameter ='',
  },
  icon_highlights = {
    File = 'Tag',
    Module = 'Exception',
    Namespace = 'Include',
    Package = 'Label',
    Class = 'Include',
    Method = 'Function',
    Property = '@property',
    Field = '@field',
    Constructor = '@constructor',
    Enum = '@number',
    Interface = 'Type',
    Function = 'Function',
    Variable = '@variable',
    Constant = 'Constant',
    String = 'String',
    Number = 'Number',
    Boolean = 'Boolean',
    Array = 'Type',
    Object = 'Type',
    Key = 'Constant',
    Null = 'Constant',
    EnumMember = 'Number',
    Struct = 'Type',
    Event = 'Constant',
    Operator = 'Operator',
    TypeParameter = 'Type',
  },
}

M.options = {}

function M.setup(opts)
  M.options = vim.tbl_deep_extend("force", M.defaults, opts or {})
end

return M
