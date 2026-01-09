# WinBar.nvim

A simple Neovim winbar plugin that displays LSP symbol hierarchy information, similar to VSCode's breadcrumbs navigation.

<img width="888" height="433" alt="image" src="https://github.com/user-attachments/assets/7acc03c9-ca9e-4b99-acfa-85a9365c5a9a" />

## Features

- Display LSP symbol hierarchy (Class, Method, Function, etc.)
- Show current file name
- **Clickable** breadcrumbs for navigation
- **Customizable** icons and separators


## Requirements

- Neovim 0.8+ (with LSP support)
- An LSP server configured for your filetypes


## Installation

Using [packer.nvim](https://github.com/wbthomason/packer.nvim):

```lua
use {
  '66RING/winbar.nvim',
  config = function()
    require('winbar').setup({
      symbols = {
        separator = " » ",
      },
      highlights = {
        file = "StatusLine",
        symbol = "StatusLine",
        separator = "Conceal",
        empty = "StatusLine",
      },
    })
  end
}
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
  },
  exclude = {
    filetypes = {},
    buftypes = {},
  },
  highlights = {
    file = "WinBar",
    symbol = "WinBar",
    separator = "WinBar",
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
})
```

## Toggle Winbar

You can toggle the winbar on/off:

```vim
:lua require('winbar').toggle()
```

Or create a key mapping:

```lua
vim.keymap.set('n', '<leader>w', ':lua require("winbar").toggle()<CR>')
```

## License

MIT
