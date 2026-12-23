local templates = require("temp.templates")
local M = {}

local config = {
    author = nil,
}

-- Author for {{author}}: setup({ author = ... }), else git's user.name, else $USER.
local function author()
    if config.author then
        return config.author
    end
    local name = vim.fn.system({ "git", "config", "user.name" })
    if vim.v.shell_error == 0 and vim.trim(name) ~= "" then
        return vim.trim(name)
    end
    return vim.env.USER or ""
end

local function insert_template(template_type)
    -- First check if we are using a blog path, if not check the filetype
    local ft = vim.bo.filetype
    local chosen_template = template_type

    if not chosen_template or chosen_template == "" then
        -- Find default based on file type
        local current_file = vim.fn.expand("%:p")
        -- Match whole directory names, so "~/blogger/x.py" or "blog.py" don't count.
        if current_file:match("/content/posts?/") or current_file:match("/blog/") then
            chosen_template = "hugo_post"
        else
            chosen_template = ft ~= "" and ft or "markdown"
        end
    end

    if not vim.bo.modifiable then
        vim.notify("Buffer is not modifiable", vim.log.levels.WARN)
        return
    end

    if not templates.registry[chosen_template] then
        vim.notify("No template found for key: " .. chosen_template, vim.log.levels.WARN)
        return
    end

    local default_title = vim.fn.expand("%:t:r"):gsub("-", " ")

    vim.ui.input({
        prompt = "Template Title (" .. chosen_template .. "): ",
        default = default_title,
    }, function(input)
        if not input then
            return
        end

        local data = {
            title = input,
            author = author(),
            date = os.date("%Y-%m-%d"),
            timestamp = templates.iso_timestamp(),
        }

        local lines = templates.render(chosen_template, data)
        if not lines then
            vim.notify("No template found for key: " .. chosen_template, vim.log.levels.WARN)
            return
        end

        -- In a new, empty buffer replace its single blank line instead of pushing it down,
        -- so the file doesn't end with an extra empty line.
        local is_empty = vim.api.nvim_buf_line_count(0) == 1 and vim.api.nvim_buf_get_lines(0, 0, 1, false)[1] == ""
        vim.api.nvim_buf_set_lines(0, 0, is_empty and 1 or 0, false, lines)
    end)
end

function M.setup(opts)
    opts = opts or {}
    config.author = opts.author

    -- Add or override templates: a string, or a list of lines.
    for name, template in pairs(opts.templates or {}) do
        if type(template) == "table" then
            template = table.concat(template, "\n")
        end
        templates.registry[name] = template
    end

    -- Register the command with an optional template argument, like :Temp hugo_post
    vim.api.nvim_create_user_command("Temp", function(args)
        insert_template(args.args)
    end, {
        nargs = "?",
        complete = function(arglead)
            local keys = {}
            for k, _ in pairs(templates.registry) do
                if k:sub(1, #arglead) == arglead then
                    table.insert(keys, k)
                end
            end
            table.sort(keys)
            return keys
        end,
    })
end

return M
