# temp.nvim

[![Neovim](https://img.shields.io/badge/Neovim-0.7+-57A143?style=flat-square&logo=neovim&logoColor=white)](https://neovim.io)
[![Lua](https://img.shields.io/badge/Lua-2C2D72?style=flat-square&logo=lua&logoColor=white)](https://www.lua.org)
[![CI](https://github.com/adnair2024/temp.nvim/actions/workflows/ci.yml/badge.svg)](https://github.com/adnair2024/temp.nvim/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue?style=flat-square)](https://opensource.org/licenses/MIT)

Minimal Neovim plugin for inserting templates and frontmatter into new buffers.

## Requirements

- Neovim >= 0.7.0

## Installation

### lazy.nvim

```lua
{
  "adnair2024/temp.nvim",
  cmd = "Temp",
  config = function()
    require("temp").setup()
  end,
}
```

Or for local development:

```lua
{
  dir = "~/Projects/temp.nvim",
  cmd = "Temp",
  config = function()
    require("temp").setup()
  end,
}
```

### packer.nvim

```lua
use {
  "adnair2024/temp.nvim",
  config = function()
    require("temp").setup()
  end,
}
```

## Usage

Run `:Temp` inside any buffer:

```vim
:Temp
```

`temp.nvim` selects a template based on the current buffer:
- Files inside a `blog/`, `content/post/` or `content/posts/` directory use `hugo_post`.
- Other files use the template named after their `&filetype` (e.g. `python`, `markdown`).
- A buffer with no filetype uses `markdown`.

If there's no template for the filetype, `:Temp` says so and inserts nothing.

You can also pass a template name directly with tab completion:

```vim
:Temp hugo_post
:Temp python
:Temp markdown
```

When invoked, `vim.ui.input` prompts for a title (prefilled with the filename, with hyphens turned into spaces). Press `<Enter>` to insert the rendered template at the top of the buffer, or `<Esc>` to cancel. In a new, empty buffer the template replaces the blank line instead of pushing it down.

### Keymap

```lua
vim.keymap.set("n", "<leader>tp", "<cmd>Temp<CR>", { desc = "Insert template" })
```

## Configuration

`setup()` takes an optional table. Everything is optional:

```lua
require("temp").setup({
  -- Name for {{author}}. Defaults to git's user.name, then $USER.
  author = "Ash",

  -- Add templates, or override built-in ones by name.
  -- A template is a string or a list of lines.
  templates = {
    go = {
      "// {{title}}",
      "package main",
      "",
      "func main() {}",
    },
    markdown = [[
---
title: "{{title}}"
date: {{date}}
---
]],
  },
})
```

A template named after a filetype is used automatically for that filetype, so the `go` template above fills new Go files with plain `:Temp`.

## Built-in Templates

- **`markdown`**: YAML frontmatter (`title`, `date`, `draft: true`, `tags: []`) and title heading.
- **`hugo_post`**: TOML frontmatter (`date`, `draft = false`, `title`, `type = 'post'`) and title heading.
- **`python`**: File header docstring (author, date, description) and boilerplate `main()` entrypoint.

### Variables

Templates replace the following placeholders upon insertion:

- `{{title}}`: Title entered at the prompt.
- `{{date}}`: Current date (`YYYY-MM-DD`).
- `{{timestamp}}`: Current ISO 8601 timestamp with your local timezone offset (e.g. `2026-12-22T18:41:00-06:00`).
- `{{author}}`: The `author` option, else git's `user.name`, else `$USER`.

## Development

Format with [StyLua](https://github.com/JohnnyMorganz/StyLua) and run the tests headless from the repo root:

```sh
stylua .
nvim --headless -u NONE -c "luafile tests/run.lua"
```

## License

MIT
