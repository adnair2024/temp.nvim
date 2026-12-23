local M = {}

M.registry = {
    markdown = [[
---
title: "{{title}}"
date: {{date}}
draft: true
tags: []
---

# {{title}}
]],
    hugo_post = [[
+++
date = '{{timestamp}}'
draft = false
title = '{{title}}'
type = 'post'
tags = []
categories = []
+++

# {{title}}
]],
    python = [[
#!/usr/bin/env python3
"""
Author: {{author}}
Created: {{date}}
Description: {{title}}
"""

def main():
    pass

if __name__ == "__main__":
    main()
]],
}

-- Returns an ISO 8601 timestamp with the local UTC offset, e.g. 2026-12-22T18:41:00-06:00.
-- The offset is worked out from the clock rather than hardcoded, so it follows daylight saving time.
function M.iso_timestamp(t)
    t = t or os.time()
    local local_t = os.date("*t", t)
    local utc_t = os.date("!*t", t)
    utc_t.isdst = local_t.isdst
    local offset = os.difftime(os.time(local_t), os.time(utc_t))
    local sign = offset < 0 and "-" or "+"
    offset = math.abs(offset)
    local hours = math.floor(offset / 3600)
    local minutes = math.floor((offset % 3600) / 60)
    return os.date("%Y-%m-%dT%H:%M:%S", t) .. string.format("%s%02d:%02d", sign, hours, minutes)
end

function M.render(template_key, data)
    local template = M.registry[template_key]
    if not template then
        return nil
    end

    for key, value in pairs(data) do
        -- Use a function so "%" in a value (e.g. a title like "100% done") is inserted literally.
        template = template:gsub("{{" .. key .. "}}", function()
            return tostring(value)
        end)
    end

    return vim.split(template, "\n")
end

return M
