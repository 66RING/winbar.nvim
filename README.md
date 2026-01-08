# WinBar.nvim

A simple Neovim winbar plugin that displays LSP symbol hierarchy information, similar to VSCode's breadcrumbs navigation.

## Features

- Display LSP symbol hierarchy (Class, Method, Function, etc.)
- Show current file name
- Clickable breadcrumbs for navigation
- Customizable icons and separators
- Automatic updates as you move through code
- Lightweight and fast

## Requirements

- Neovim 0.8+ (with LSP support)
- An LSP server configured for your filetypes

## Installation

Using [packer.nvim](https://github.com/wbthomason/packer.nvim):

```lua
use {
  'yourusername/winbar.nvim',
  config = function()
    require('winbar').setup()
  end
}
```

Using [vim-plug](https://github.com/junegunn/vim-plug):

```vim
Plug 'yourusername/winbar.nvim'
lua << EOF
  require('winbar').setup()
EOF
```

## Configuration

Default configuration:

```lua
require('winbar').setup({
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
  events = {
    "BufEnter",
    "CursorMoved",
    "BufWinEnter",
    "BufWritePost",
  },
  icons = {
    File = " ",
    Module = " ",
    Namespace = " ",
    Package = " ",
    Class = " ",
    Method = " ",
    Property = " ",
    Field = " ",
    Constructor = " ",
    Enum = " ",
    Interface = " ",
    Function = " ",
    Variable = " ",
    Constant = " ",
    String = " ",
    Number = " ",
    Boolean = " ",
    Array = " ",
    Object = " ",
    Key = " ",
    Null = " ",
    EnumMember = " ",
    Struct = " ",
    Event = " ",
    Operator = " ",
    TypeParameter = " ",
  },
})
```

### Options

- `enabled` (boolean): Enable/disable the plugin
- `show_file` (boolean): Show the filename/path in the winbar
- `show_file_path` (boolean): Show full relative path instead of just filename
- `file_formatter` (function|nil): Custom function to format the filename
- `symbols.separator` (string): Separator between symbols
- `symbols.icon` (string): Icon prefix for symbols
- `exclude.filetypes` (table): Filetypes to exclude
- `exclude.buftypes` (table): Buftypes to exclude (e.g., `"nofile"`, `"terminal"`)
- `events` (table): Autocommand events that trigger updates
- `icons` (table): Custom icons for each symbol kind
- `icon_highlights` (table): Highlight groups for each icon kind
- `highlights.file` (string): Highlight group for file name
- `highlights.symbol` (string): Highlight group for symbols
- `highlights.separator` (string): Highlight group for separator

### Example: Using nvim-web-devicons

```lua
local devicons = require('nvim-web-devicons')

require('winbar').setup({
  file_formatter = function(filepath)
    local filename = vim.fn.fnamemodify(filepath, ':t')
    local icon, _ = devicons.get_icon(filename)
    return icon .. ' ' .. filename
  end,
})
```

### Example: Using nvim-cmp icons

```lua
local cmp_kinds = {
  Text = '',
  Method = '',
  Function = '',
  Constructor = '',
  Field = '',
  Variable = '',
  Class = '',
  Interface = '',
  Module = '',
  Property = '',
  Unit = '',
  Value = '',
  Enum = '',
  Keyword = '',
  Snippet = '',
  Color = '',
  File = '',
  Reference = '',
  Folder = '',
  EnumMember = '',
  Constant = '',
  Struct = '',
  Event = '',
  Operator = '',
  TypeParameter = '',
}

require('winbar').setup({
  icons = cmp_kinds,
  symbols = {
    separator = '  ',
  },
})
```

### Example: Exclude certain filetypes

```lua
require('winbar').setup({
  exclude = {
    filetypes = { 'NvimTree', 'neo-tree', 'dashboard', 'alpha' },
    buftypes = { 'nofile', 'terminal', 'prompt' },
  },
})
```

### Example: Show file path instead of filename

```lua
require('winbar').setup({
  show_file_path = true,  -- Show relative path with separators: "lua > winbar > init.lua"
})
```

Note: Path separators (`/`) are replaced with the configured `symbols.separator`.

## How it works

The plugin uses the LSP `textDocument/documentSymbol` request to get the symbol hierarchy of the current file. It then determines which symbols contain the cursor position and displays them as breadcrumbs in the winbar.

The winbar updates automatically when:
- You enter a buffer
- You move the cursor
- You save a file

You can customize the events that trigger updates in the configuration.

## Clickable Navigation

Click on any symbol in the winbar to jump to its definition in the file.

## Debugging

If the winbar is not showing, run the following command to debug:

```vim
:WinbarDebug
```

This will show:
- Current file path
- File type
- Active LSP clients
- Number of symbols found
- List of symbols with their kinds

**Common issues:**
1. **No LSP clients**: Make sure you have an LSP server configured for your file type
2. **No symbols found**: Some LSP servers don't support documentSymbol, or the file has no symbols
3. **File type excluded**: Check if your file type is in the exclude list

## Customizing Highlights

You can customize the highlight groups:

```lua
vim.api.nvim_set_hl(0, "WinBarFile", { link = "WinBar", default = true })
vim.api.nvim_set_hl(0, "WinBarSymbol", { link = "WinBar", default = true })
vim.api.nvim_set_hl(0, "WinBarSeparator", { link = "Comment", default = true })
vim.api.nvim_set_hl(0, "WinBarEmpty", { link = "WinBar", default = true })
```

## License

MIT
