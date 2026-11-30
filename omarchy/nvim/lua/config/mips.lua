-- MIPS (MARS dialect) tooling: linter for nvim-lint, in-process LSP.
local M = {}

local WORD = "[%w_.$%%]+"
local HIDDEN = "\1" -- stands in for string contents and comments, so code patterns skip them

-- Returns the line with strings and the comment replaced by HIDDEN (same length).
local function scan(line)
  local out, quote, i = {}, nil, 1
  while i <= #line do
    local c = line:sub(i, i)
    if quote then
      if c == "\\" then
        out[#out + 1] = HIDDEN
        i = i + 1
      elseif c == quote then
        quote = nil
      end
      out[#out + 1] = HIDDEN
    elseif c == "#" then
      return table.concat(out) .. HIDDEN:rep(#line - i + 1)
    else
      if c == '"' or c == "'" then
        quote = c
      end
      out[#out + 1] = quote and HIDDEN or c
    end
    i = i + 1
  end
  return table.concat(out):sub(1, #line)
end

---------------------------------------------------------------------------------------------
-- Linter: MARS itself, assemble-only, so diagnostics are exactly what MARS will report.
---------------------------------------------------------------------------------------------

M.linter = {
  cmd = "mars",
  args = { "a", "nc" },
  stdin = false,
  append_fname = true,
  stream = "stdout",
  ignore_exitcode = true,
  parser = function(output, bufnr)
    local this_file = vim.api.nvim_buf_get_name(bufnr)
    local diagnostics = {}
    for line in output:gmatch("[^\r\n]+") do
      local kind, file, lnum, col, msg = line:match("^(%a+) in (.-) line (%d+) column (%d+): (.*)$")
      if kind and file == this_file then -- skip errors located in .include'd files
        diagnostics[#diagnostics + 1] = {
          lnum = lnum - 1,
          col = col - 1,
          message = msg,
          severity = vim.diagnostic.severity[kind == "Warning" and "WARN" or "ERROR"],
          source = "mars",
        }
      end
    end
    return diagnostics
  end,
}

---------------------------------------------------------------------------------------------
-- LSP: labels (definition, references, rename, symbols), hover and completion from MARS docs.
---------------------------------------------------------------------------------------------

local function buf_lines(params)
  return vim.api.nvim_buf_get_lines(vim.uri_to_bufnr(params.textDocument.uri), 0, -1, false)
end

local function range(lnum, s, e)
  return { start = { line = lnum - 1, character = s - 1 }, ["end"] = { line = lnum - 1, character = e } }
end

-- Labels, .eqv constants and macros defined in the buffer, in order.
local function definitions(lines)
  local defs, in_data = {}, false
  for lnum, line in ipairs(lines) do
    local mask = scan(line)
    local op = mask:match("^%s*(%.%a+)")
    if op == ".data" or op == ".kdata" then
      in_data = true
    elseif op == ".text" or op == ".ktext" then
      in_data = false
    end
    local s, name, e = mask:match("^%s*()([%a_.$][%w_.$]*)()%s*:")
    local kind = in_data and 13 or 12 -- SymbolKind Variable / Function
    if not s then
      s, name, e = mask:match("^%s*%.eqv%s+()(%S+)()")
      kind = 14 -- Constant
    end
    if not s then
      s, name, e = mask:match("^%s*%.macro%s+()([^%s(]+)()")
      kind = 12
    end
    if s then
      defs[#defs + 1] = { name = name, kind = kind, lnum = lnum, range = range(lnum, s, e - 1) }
      defs[name] = defs[name] or defs[#defs]
    end
  end
  return defs
end

local function word_at(lines, position)
  local mask = scan(lines[position.line + 1] or "")
  for s, word, e in mask:gmatch("()(" .. WORD .. ")()") do
    if s - 1 <= position.character and position.character < e - 1 then
      return word, range(position.line + 1, s, e - 1)
    end
  end
end

local function occurrences(lines, name)
  local found = {}
  for lnum, line in ipairs(lines) do
    for s, word, e in scan(line):gmatch("()(" .. WORD .. ")()") do
      if word == name then
        found[#found + 1] = range(lnum, s, e - 1)
      end
    end
  end
  return found
end

local function instruction_doc(name)
  local doc = {}
  for _, form in ipairs(require("config.mips_data").instructions[name]) do
    doc[#doc + 1] = ("- `%s`%s  \n  %s"):format(form[1], form[3] and "" or " *(pseudo)*", form[2])
  end
  return table.concat(doc, "\n")
end

-- The service a `syscall` on this line invokes, from the nearest `li $v0, N` above it.
local function syscall_doc(lines, lnum)
  for i = lnum - 1, math.max(1, lnum - 15), -1 do
    local mask = scan(lines[i])
    local n = mask:match("^%s*li%s+%$v0%s*,%s*(%w+)") or mask:match("^%s*addiu?%s+%$v0%s*,%s*%$%w+%s*,%s*(%w+)")
    local service = n and require("config.mips_data").syscalls[tonumber(n)]
    if service then
      local doc = ("**syscall %s: %s**"):format(n, service[1])
      if service[2] ~= "" then
        doc = doc .. "\n\nArguments: " .. service[2]
      end
      if service[3] ~= "" then
        doc = doc .. "\n\nResult: " .. service[3]
      end
      return doc .. "\n\n---\n"
    end
    if mask:match("^%s*syscall") then
      return ""
    end
  end
  return ""
end

local function hover_text(lines, word, lnum)
  local data = require("config.mips_data")
  local def = definitions(lines)[word]
  if def then
    -- The definition line plus the comment block directly above it.
    local first = def.lnum
    while first > 1 and lines[first - 1]:match("^%s*#") do
      first = first - 1
    end
    return ("```mips\n%s\n```\nline %d"):format(table.concat(lines, "\n", first, def.lnum), def.lnum)
  end
  local lower = word:lower()
  local reg = data.registers[lower]
  if not reg then
    for name, r in pairs(data.registers) do
      if lower == "$" .. r[1] then
        reg, lower = r, name
      end
    end
  end
  if reg then
    return ("**%s** ($%d): %s"):format(lower, reg[1], reg[2])
  elseif lower:match("^%$f%d+$") then
    return ("**%s**: Floating-point register (coprocessor 1)"):format(lower)
  elseif data.directives[lower] then
    return ("**%s**: %s"):format(lower, data.directives[lower])
  elseif data.instructions[lower] then
    return (lower == "syscall" and syscall_doc(lines, lnum) or "") .. instruction_doc(lower)
  end
end

local function completion(lines, position)
  local data = require("config.mips_data")
  local line = lines[position.line + 1] or ""
  local before = scan(line):sub(1, position.character)
  if before:sub(-1) == HIDDEN then
    return {} -- inside a string or comment
  end
  local prefix = before:match("[%w_.$%%]*$")
  local edit_range = range(position.line + 1, #before - #prefix + 1, #before)
  local items = {}
  local function add(label, kind, detail, doc)
    items[#items + 1] = {
      label = label,
      kind = kind,
      detail = detail,
      documentation = doc and { kind = "markdown", value = doc },
      textEdit = { range = edit_range, newText = label },
    }
  end

  local defs = definitions(lines)
  local at_statement_start = before:sub(1, #before - #prefix):match("^%s*[%w_.$]*:?%s*$")
  if at_statement_start then
    for name, forms in pairs(data.instructions) do
      add(name, 14, forms[1][1], instruction_doc(name)) -- Keyword
    end
    for name, doc in pairs(data.directives) do
      add(name, 14, doc)
    end
    for _, def in ipairs(defs) do
      if lines[def.lnum]:match("^%s*%.macro") then
        add(def.name, 3, "macro") -- Function
      end
    end
  else
    for name, reg in pairs(data.registers) do
      add(name, 6, reg[2]) -- Variable
    end
    for _, def in ipairs(defs) do
      add(def.name, def.kind == 14 and 21 or 18, vim.trim(lines[def.lnum])) -- Constant / Reference
    end
  end
  return items
end

local handlers = {
  initialize = function()
    return {
      capabilities = {
        positionEncoding = "utf-8",
        hoverProvider = true,
        definitionProvider = true,
        referencesProvider = true,
        renameProvider = { prepareProvider = true },
        documentSymbolProvider = true,
        completionProvider = { triggerCharacters = { "$", "." } },
      },
      serverInfo = { name = "mips_ls" },
    }
  end,
  ["textDocument/hover"] = function(params)
    local lines = buf_lines(params)
    local word, word_range = word_at(lines, params.position)
    local text = word and hover_text(lines, word, params.position.line + 1)
    return text and { contents = { kind = "markdown", value = text }, range = word_range }
  end,
  ["textDocument/definition"] = function(params)
    local lines = buf_lines(params)
    local def = definitions(lines)[word_at(lines, params.position)]
    return def and { uri = params.textDocument.uri, range = def.range }
  end,
  ["textDocument/references"] = function(params)
    local lines = buf_lines(params)
    local word = word_at(lines, params.position)
    return vim.tbl_map(function(r)
      return { uri = params.textDocument.uri, range = r }
    end, word and occurrences(lines, word) or {})
  end,
  ["textDocument/prepareRename"] = function(params)
    local lines = buf_lines(params)
    local word, word_range = word_at(lines, params.position)
    return definitions(lines)[word] and word_range
  end,
  ["textDocument/rename"] = function(params)
    local lines = buf_lines(params)
    local word = word_at(lines, params.position)
    if not definitions(lines)[word] then
      return
    end
    local edits = vim.tbl_map(function(r)
      return { range = r, newText = params.newName }
    end, occurrences(lines, word))
    return { changes = { [params.textDocument.uri] = edits } }
  end,
  ["textDocument/documentSymbol"] = function(params)
    local symbols = {}
    for _, def in ipairs(definitions(buf_lines(params))) do
      symbols[#symbols + 1] = { name = def.name, kind = def.kind, range = def.range, selectionRange = def.range }
    end
    return symbols
  end,
  ["textDocument/completion"] = function(params)
    return completion(buf_lines(params), params.position)
  end,
}

-- `cmd` for vim.lsp.config: runs the server inside Neovim, reading buffers directly.
function M.lsp_cmd(dispatchers)
  local closing, id = false, 0
  return {
    request = function(method, params, callback)
      local handler = handlers[method]
      callback(nil, handler and handler(params))
      id = id + 1
      return true, id
    end,
    notify = function(method)
      if method == "exit" then
        closing = true
        dispatchers.on_exit(0, 0)
      end
      return true
    end,
    is_closing = function()
      return closing
    end,
    terminate = function()
      closing = true
    end,
  }
end

return M
