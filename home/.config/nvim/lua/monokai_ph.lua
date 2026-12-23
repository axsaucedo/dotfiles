-- Monokai (monokai-institute) for the code, and the light of ph (the phactory multiplexer) round it.
-- The schemes phactory-monokai-plain, phactory-monokai and phactory-monokai-fade in colors/ are this file with more or less of it.
--
-- Two colours are special. In a ph pane in Ghostty, ph's shader gives what is drawn in exactly `neon`, or on a
-- ground of exactly `deep`, its turning colours and a glow. Do not change them by even one step.
local neon, deep, ink = "#b82cff", "#370d4d", "#0d0214"
local number = "#b3a6cc" -- the other line numbers: 7 to 1 on deep, and no hue that the shader takes for neon

local chrome = {
  -- the gutter is one strip of the deep ground, with the line you are on as its bright piece
  LineNr = { fg = number, bg = deep },
  SignColumn = { fg = number, bg = deep },
  FoldColumn = { fg = number, bg = deep },
  CursorLineNr = { fg = ink, bg = neon, bold = true },
  CursorLineSign = { fg = number, bg = deep },
  CursorLineFold = { fg = number, bg = deep },
  TreesitterContextLineNumber = { fg = number, bg = deep },

  -- round the code: the borders of floats, the match you are at, the lines between splits
  NormalFloat = { fg = "#e0e2ea", bg = "#0c0818" },
  FloatBorder = { fg = neon, bg = "#0c0818" },
  FloatTitle = { fg = neon, bg = "#0c0818", bold = true },
  BlinkCmpMenuBorder = { link = "FloatBorder" },
  BlinkCmpDocBorder = { link = "FloatBorder" },
  FzfLuaNormal = { link = "NormalFloat" },
  FzfLuaBorder = { link = "FloatBorder" },
  FzfLuaTitle = { link = "FloatTitle" },
  FzfLuaFzfPointer = { fg = neon },
  CurSearch = { fg = ink, bg = neon, bold = true },
  WinSeparator = { fg = "#5a4390" },
  VertSplit = { link = "WinSeparator" },
  TreesitterContext = { bg = "#1c1c1c" },

  -- Monokai's own ground of a deleted line is nearly deep, and the shader would light it
  DiffDelete = { fg = "#ff5f87", bg = "#3a0a14" },
}

-- Only where a function or a type is given its name, never where it is used. Bold, since neon is dark for a letter.
local names = {
  ["@function"] = { link = "MonokaiPhName" },
  ["@function.method"] = { link = "MonokaiPhName" },
  ["@function.call"] = { link = "Function" },
  ["@function.method.call"] = { link = "Function" },
  ["@function.builtin"] = { link = "Function" },
  -- a language server says "function" for both, so its word does not count; Treesitter's does
  ["@lsp.type.function"] = {},
  ["@lsp.type.method"] = {},
  -- types: our own capture, from after/queries/*/highlights.scm, which also outranks the language server
  ["@ph.name"] = { link = "MonokaiPhName" },
  rustFuncName = { link = "MonokaiPhName" }, -- Rust has no Treesitter here
  rustPhName = { link = "MonokaiPhName" }, -- after/syntax/rust.vim
  rustPhImplName = { link = "MonokaiPhName" },
}

-- The numbers near the cursor, from the nearest out: pink, purple, blue, two lines each.
local fade = { "#ff8ad2", "#ff8ad2", "#c9a2ff", "#c9a2ff", "#7dbcff", "#7dbcff" }

local M = {}
local group = vim.api.nvim_create_augroup("monokai_ph", { clear = true })
local ns = vim.api.nvim_create_namespace("monokai_ph")
local last -- the buffer that has the marks

local function clear()
  if last and vim.api.nvim_buf_is_valid(last) then vim.api.nvim_buf_clear_namespace(last, ns, 0, -1) end
end

local function mark()
  clear()
  last = vim.api.nvim_get_current_buf()
  if not vim.wo.number then return end
  local at, count = vim.api.nvim_win_get_cursor(0)[1], vim.api.nvim_buf_line_count(last)
  for i = 1, #fade do
    for _, line in ipairs({ at - i, at + i }) do
      if line >= 1 and line <= count then
        vim.api.nvim_buf_set_extmark(last, ns, line - 1, 0, { number_hl_group = "MonokaiPhFade" .. i })
      end
    end
  end
end

function M.load(name, with)
  vim.cmd.runtime("colors/monokai-institute.vim")
  vim.g.colors_name = name
  local function set(styles)
    for hl, style in pairs(styles) do vim.api.nvim_set_hl(0, hl, style) end
  end
  set(chrome)
  vim.api.nvim_clear_autocmds({ group = group })
  clear()

  if with.names then
    set(names)
    -- ph dims neon in a pane that is not in front, too dark to read a name in: there it is Monokai's blue
    local function name(focused) set({ MonokaiPhName = { fg = focused and neon or "#5fd7ff", bold = true } }) end
    name(true)
    vim.api.nvim_create_autocmd("FocusGained", { group = group, callback = function() name(true) end })
    vim.api.nvim_create_autocmd("FocusLost", { group = group, callback = function() name(false) end })
  end
  if with.fade then
    for i, colour in ipairs(fade) do set({ ["MonokaiPhFade" .. i] = { fg = colour, bg = deep } }) end
    vim.api.nvim_create_autocmd({ "CursorMoved", "CursorMovedI", "BufEnter", "WinEnter" }, { group = group, callback = mark })
    mark()
  end
  -- another scheme takes over: leave nothing behind
  vim.api.nvim_create_autocmd("ColorSchemePre", { group = group, callback = function()
    vim.api.nvim_clear_autocmds({ group = group })
    clear()
  end })
end

return M
