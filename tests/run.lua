-- Headless tests for temp.nvim. Run from the repo root:
--   nvim --headless -u NONE -c "luafile tests/run.lua"
-- Exits non-zero if any test fails.

vim.opt.rtp:prepend(".")

local templates = require("temp.templates")
local temp = require("temp")

local failures = 0
local count = 0

local function test(name, fn)
    count = count + 1
    local ok, err = pcall(fn)
    if ok then
        io.write("ok   " .. name .. "\n")
    else
        failures = failures + 1
        io.write("FAIL " .. name .. "\n     " .. tostring(err) .. "\n")
    end
end

local function eq(expected, actual)
    if not vim.deep_equal(expected, actual) then
        error("expected " .. vim.inspect(expected) .. ", got " .. vim.inspect(actual), 2)
    end
end

-- Answer every vim.ui.input prompt with this title.
local answer = "Test Title"
vim.ui.input = function(_, on_confirm)
    on_confirm(answer)
end

local notices = {}
vim.notify = function(msg)
    table.insert(notices, msg)
end

local function new_buffer(filetype, name)
    vim.cmd("enew!")
    if name then
        vim.api.nvim_buf_set_name(0, name)
    end
    vim.bo.filetype = filetype or ""
    notices = {}
end

local function lines()
    return vim.api.nvim_buf_get_lines(0, 0, -1, false)
end

temp.setup({ author = "Tester" })

test("render fills placeholders", function()
    local out = templates.render("markdown", { title = "Hello", date = "2026-01-02" })
    eq('title: "Hello"', out[2])
    eq("date: 2026-01-02", out[3])
    eq("# Hello", out[8])
end)

test("render keeps % in values", function()
    local out = templates.render("markdown", { title = "100% done %1", date = "d" })
    eq('title: "100% done %1"', out[2])
end)

test("render returns nil for an unknown template", function()
    eq(nil, templates.render("nope", {}))
end)

test("iso_timestamp has a +HH:MM or -HH:MM offset", function()
    local ts = templates.iso_timestamp(0)
    assert(ts:match("^%d%d%d%d%-%d%d%-%d%dT%d%d:%d%d:%d%d[+-]%d%d:%d%d$"), ts)
end)

test("filetype picks the template and fills an empty buffer", function()
    new_buffer("markdown")
    vim.cmd("Temp")
    local l = lines()
    eq("---", l[1])
    eq("# Test Title", l[#l - 1])
    eq("", l[#l])
    eq(9, #l)
end)

test("template goes above existing text", function()
    new_buffer("markdown")
    vim.api.nvim_buf_set_lines(0, 0, -1, false, { "body" })
    vim.cmd("Temp")
    local l = lines()
    eq("---", l[1])
    eq("body", l[#l])
end)

test("files in a blog/ directory get hugo_post", function()
    new_buffer("markdown", "/tmp/site/blog/my-post.md")
    vim.cmd("Temp")
    eq("+++", lines()[1])
end)

test("a path that only contains 'blog' does not get hugo_post", function()
    new_buffer("markdown", "/tmp/blogger/notes.md")
    vim.cmd("Temp")
    eq("---", lines()[1])
end)

test("explicit template name wins over filetype", function()
    new_buffer("markdown")
    vim.cmd("Temp python")
    eq("#!/usr/bin/env python3", lines()[1])
    eq("Author: Tester", lines()[3])
end)

test("unknown template warns and inserts nothing", function()
    new_buffer("lua")
    vim.cmd("Temp")
    eq({ "" }, lines())
    eq("No template found for key: lua", notices[1])
end)

test("cancelled prompt inserts nothing", function()
    new_buffer("markdown")
    answer = nil
    vim.cmd("Temp")
    answer = "Test Title"
    eq({ "" }, lines())
end)

test("read-only buffer warns and inserts nothing", function()
    new_buffer("markdown")
    vim.bo.modifiable = false
    vim.cmd("Temp")
    vim.bo.modifiable = true
    eq({ "" }, lines())
    eq("Buffer is not modifiable", notices[1])
end)

test("setup adds templates from a list of lines", function()
    temp.setup({ templates = { go = { "package main", "", "// {{title}}" } } })
    new_buffer("go")
    vim.cmd("Temp")
    eq({ "package main", "", "// Test Title" }, lines())
end)

test("completion is sorted and filtered", function()
    eq({ "hugo_post" }, vim.fn.getcompletion("Temp h", "cmdline"))
    local all = vim.fn.getcompletion("Temp ", "cmdline")
    local sorted = vim.deepcopy(all)
    table.sort(sorted)
    eq(sorted, all)
end)

io.write(string.format("\n%d tests, %d failed\n", count, failures))
if failures > 0 then
    vim.cmd("cquit 1")
else
    vim.cmd("qall!")
end
