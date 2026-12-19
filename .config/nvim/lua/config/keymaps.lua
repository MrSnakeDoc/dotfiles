-- Keymaps are automatically loaded on the VeryLazy event
-- Default keymaps that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/keymaps.lua
-- Add any additional keymaps here
local map = LazyVim.safe_keymap_set

map("n", "i", "a", { desc = "Replace i by a" })
map("n", "gK", vim.lsp.buf.hover, {
  desc = "LSP hover documentation",
})
map("n", "a", "i", { desc = "Replace a by i" })
map("n", "<A-j>", ":m .+1<CR>==", { desc = "Move line down" })
map("n", "<A-k>", ":m .-2<CR>==", { desc = "Move line up" })
map({ "n", "t" }, "<A-`>", function()
  Snacks.terminal.focus(nil, { cwd = LazyVim.root() })
end, { desc = "Terminal Toggle" })
map({ "n", "t" }, "<leader>`", function()
  Snacks.terminal.focus(nil, {
    cwd = LazyVim.root(),
    win = {
      style = "float",
    },
  })
end, { desc = "Floating Terminal" })
map("n", "xx", '"_dd', { desc = "Delete line without yanking" })
map("v", "x", '"_d', { desc = "Delete selection without yanking" })
map("n", "<leader>aa", "ggVG", { desc = "Select full buffer" })
map("n", "<leader>al", "<cmd>LspRestart<CR>", { desc = "Restart LSP" })

-- Symbols movements
local enabled_languages = {
  go = true,
  rust = true,
  python = true,
  c = true,
  cpp = true,
  javascript = true,
  typescript = true,
}

local language_queries = {
  go = [[
    [
      (type_declaration)
      (function_declaration)
      (method_declaration)
    ] @symbol
  ]],

  rust = [[
    [
      (struct_item)
      (enum_item)
      (trait_item)
      (function_item)
    ] @symbol
  ]],

  python = [[
    [
      (class_definition)
      (function_definition)
    ] @symbol
  ]],

  c = [[
    [
      (function_definition)
      (struct_specifier)
      (enum_specifier)
    ] @symbol
  ]],

  cpp = [[
    [
      (function_definition)
      (class_specifier)
      (struct_specifier)
      (enum_specifier)
    ] @symbol
  ]],

  javascript = [[
    [
      (function_declaration)

      (lexical_declaration
        (variable_declarator
          value: (arrow_function)))

      (lexical_declaration
        (variable_declarator
          value: (function_expression)))

      (class_declaration)
    ] @symbol
  ]],

  typescript = [[
    [
      (function_declaration)

      (lexical_declaration
        (variable_declarator
          value: (arrow_function)))

      (lexical_declaration
        (variable_declarator
          value: (function_expression)))

      (class_declaration)

      (interface_declaration)
    ] @symbol
  ]],
}

local function get_symbols()
  local ft = vim.bo.filetype

  if not enabled_languages[ft] then
    return {}
  end

  local query_text = language_queries[ft]

  if not query_text then
    return {}
  end

  local ok, parser = pcall(vim.treesitter.get_parser, 0, ft)

  if not ok or not parser then
    return {}
  end

  local tree = parser:parse()[1]

  if not tree then
    return {}
  end

  local root = tree:root()

  local ok_query, query = pcall(vim.treesitter.query.parse, ft, query_text)

  if not ok_query or not query then
    return {}
  end

  local symbols = {}

  for _, node in query:iter_captures(root, 0) do
    local row = node:start()

    table.insert(symbols, {
      line = row + 1,
    })
  end

  table.sort(symbols, function(a, b)
    return a.line < b.line
  end)

  return symbols
end

local function jump_next_symbol()
  local current = vim.api.nvim_win_get_cursor(0)[1]

  for _, symbol in ipairs(get_symbols()) do
    if symbol.line > current then
      vim.api.nvim_win_set_cursor(0, { symbol.line, 0 })
      return
    end
  end
end

local function jump_prev_symbol()
  local current = vim.api.nvim_win_get_cursor(0)[1]

  local previous

  for _, symbol in ipairs(get_symbols()) do
    if symbol.line < current then
      previous = symbol
    else
      break
    end
  end

  if previous then
    vim.api.nvim_win_set_cursor(0, { previous.line, 0 })
  end
end

map("n", "]s", jump_next_symbol, {
  desc = "Next symbol",
})

map("n", "[s", jump_prev_symbol, {
  desc = "Previous symbol",
})

map("n", "<Tab>", ">>", { desc = "Indent line" })
map("n", "<S-Tab>", "<<", { desc = "Outdent line" })

map("v", "<Tab>", ">gv", { desc = "Indent selection" })
map("v", "<S-Tab>", "<gv", { desc = "Outdent selection" })

map("n", "<leader>yf", function()
  local root = vim.fs.root(0, ".git")
  local file = vim.api.nvim_buf_get_name(0)

  if root and file ~= "" then
    local relative = vim.fs.relpath(root, file)
    if relative then
      file = relative
    end
  end

  vim.fn.setreg("+", file)
  vim.notify("Copied: " .. file)
end, { desc = "Yank file path relative to repo" })

local auto_register = string.byte("a")

map("n", "<leader>yr", function()
  local reg = string.char(auto_register)

  auto_register = auto_register + 1

  if auto_register > string.byte("z") then
    auto_register = string.byte("a")
  end

  vim.notify('Using register "' .. reg)

  vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes('"' .. reg, true, false, true), "n", false)
end, { desc = "Use next auto register" })

-- Buffers
map("n", "<leader>ba", function()
  Snacks.bufdelete.all()
end, { desc = "Delete All Buffers" })

map("n", "<leader>bf", function()
  Snacks.picker.explorer({
    cwd = vim.fn.getcwd(),
    auto_close = true,
    hidden = true,
    ignored = true,
    layout = {
      preset = "default",
      preview = true,
    },
  })
end, { desc = "Open file" })

map("n", "<leader>bn", function()
  vim.cmd.enew()
end, { desc = "New buffer" })

map("n", "<leader>bs", function()
  local buf = vim.api.nvim_get_current_buf()
  local name = vim.api.nvim_buf_get_name(buf)

  Snacks.picker.explorer({
    title = "Save as",
    cwd = name ~= "" and vim.fs.dirname(name) or vim.fn.getcwd(),
    hidden = true,
    ignored = true,
    layout = {
      preset = "default",
      preview = true,
    },
    actions = {
      save_as = function(picker, item)
        local dir = picker:cwd()

        if item and item.file then
          dir = item.dir and item.file or vim.fs.dirname(item.file)
        end

        picker:close()

        vim.schedule(function()
          Snacks.input({
            prompt = "Filename",
            default = name ~= "" and vim.fs.basename(name) or "",
          }, function(filename)
            if not filename or vim.trim(filename) == "" then
              return
            end

            if not vim.api.nvim_buf_is_valid(buf) then
              return
            end

            local path = vim.fs.normalize(vim.fs.joinpath(dir, filename))

            -- Prevent accidental file overwrites
            if path ~= name and vim.uv.fs_stat(path) then
              vim.notify("Destination already exists: " .. path, vim.log.levels.ERROR)
              return
            end

            -- Rename and save the original buffer
            vim.api.nvim_buf_call(buf, function()
              if path ~= name then
                vim.api.nvim_buf_set_name(buf, path)
              end

              vim.cmd.write()
            end)
          end)
        end)
      end,
    },
    win = {
      input = {
        keys = {
          ["<C-s>"] = { "save_as", mode = { "n", "i" } },
        },
      },
      list = {
        keys = {
          ["<C-s>"] = "save_as",
        },
      },
    },
  })
end, { desc = "Save buffer as" })

-- File delete
map("n", "<leader>fd", function()
  Snacks.picker.explorer({
    title = "Delete file",
    cwd = vim.fn.getcwd(),
    hidden = true,
    ignored = true,
    layout = {
      preset = "default",
      preview = true,
    },
    win = {
      input = {
        keys = {
          ["<CR>"] = { "explorer_del", mode = { "n", "i" } },
        },
      },
      list = {
        keys = {
          ["<CR>"] = "explorer_del",
        },
      },
    },
  })
end, { desc = "Delete file" })

-- Themes
map("n", "<leader>ut", function()
  Snacks.picker.colorschemes()
end, { desc = "Colorschemes" })
