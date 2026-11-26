-- Yoda: Neovim front end for the scratch repository ($SCRATCH, default ~/sources/scratch).
--
-- The sources mirror the repository README. Keymaps (<leader>z…) and :Yoda are generated from them.
-- Notes and labs are created by the repository's justfile (`just new`, `just lab`), so files made
-- from Neovim and from the terminal are identical.

local M = {}

M.root = vim.env.SCRATCH or vim.fn.expand("~/sources/scratch")
M.prefix = "<leader>z"

---@class yoda.Source
---@field name string     :Yoda argument
---@field desc string
---@field key? string     browse key after the prefix, its uppercase creates
---@field file? string    single file, opened directly
---@field dir? string     folder browsed with a picker
---@field ft? string      extension filter of the picker
---@field kind? string    `just new <kind>`
---@field topic? boolean  `just new` also needs a topic (a subfolder of dir)

---@type yoda.Source[]
-- stylua: ignore
M.sources = {
    { name = "inbox", desc = "Inbox", key = "i", file = "inbox.md" },
    { name = "daily", desc = "Daily log", dir = "notes/daily", ft = "md", kind = "daily" },
    { name = "til", desc = "TILs", key = "t", dir = "notes/til", ft = "md", kind = "til", topic = true },
    { name = "runbooks", desc = "Runbooks", key = "r", dir = "notes/runbooks", ft = "md", kind = "runbook" },
    { name = "postmortems", desc = "Postmortems", key = "p", dir = "notes/postmortems", ft = "md",
      kind = "postmortem" },
    { name = "adr", desc = "ADRs", key = "a", dir = "notes/adr", ft = "md", kind = "adr" },
    { name = "labs", desc = "Labs", key = "l", dir = "labs" },
    { name = "http", desc = "HTTP requests", key = "h", dir = "http", ft = "http" },
    { name = "snippets", desc = "Snippets", key = "s", dir = "snippets" },
    { name = "cheats", desc = "Cheats", key = "c", dir = "cheats", ft = "cheat" },
}

local function notify(msg, level)
    vim.notify(msg, level or vim.log.levels.INFO, { title = "Yoda" })
end

local function path(...)
    return vim.fs.joinpath(M.root, ...)
end

local function edit(file)
    vim.cmd.edit(vim.fn.fnameescape(file))
end

local function get(name)
    for _, src in ipairs(M.sources) do
        if src.name == name then
            return src
        end
    end
    error("unknown source: " .. name, 0)
end

local function creatable(src)
    return src.kind ~= nil or src.name == "labs" or src.name == "http"
end

-- Runs a recipe of the scratch justfile; its last stdout line is the created path.
local function just(args, on_done)
    if vim.fn.executable("just") == 0 then
        return notify("just is not installed", vim.log.levels.ERROR)
    end
    local cmd = vim.list_extend({ "just", "--justfile", path("justfile") }, args)
    vim.system(
        cmd,
        { text = true },
        vim.schedule_wrap(function(res)
            if res.code ~= 0 then
                local err = vim.tbl_filter(function(line)
                    return line ~= "" and not line:match("^error: recipe")
                end, vim.split(res.stderr, "\n"))
                return notify(table.concat(err, "\n"), vim.log.levels.ERROR)
            end
            local lines = vim.split(vim.trim(res.stdout), "\n")
            on_done(path(lines[#lines]))
        end)
    )
end

local function input(prompt, on_done)
    vim.ui.input({ prompt = prompt }, function(value)
        value = value and vim.trim(value) or ""
        if value ~= "" then
            on_done(value)
        end
    end)
end

-- Picks an existing subfolder of dir or asks for a new one.
local function choose_subdir(dir, what, on_done)
    local subdirs = {}
    for name, type in vim.fs.dir(path(dir)) do
        if type == "directory" then
            table.insert(subdirs, name)
        end
    end
    if #subdirs == 0 then
        return input("New " .. what .. ": ", on_done)
    end
    table.sort(subdirs)
    local new = "+ new " .. what
    table.insert(subdirs, new)
    vim.ui.select(subdirs, { prompt = what:gsub("^%l", string.upper) }, function(choice)
        if choice == new then
            input("New " .. what .. ": ", on_done)
        elseif choice then
            on_done(choice)
        end
    end)
end

-- Browsing -----------------------------------------------------------------------------------------

local function browse_labs()
    local items = {}
    for name, type in vim.fs.dir(path("labs")) do
        if type == "directory" then
            local readme = path("labs", name, "README.md")
            table.insert(items, {
                text = name,
                file = vim.uv.fs_stat(readme) and readme or path("labs", name),
            })
        end
    end
    -- labs are dated: newest first
    table.sort(items, function(a, b)
        return a.text > b.text
    end)
    Snacks.picker({ title = "Labs", items = items, format = "text", preview = "file" })
end

---@param name string
function M.open(name)
    local src = get(name)
    if src.file then
        return edit(path(src.file))
    end
    if not vim.uv.fs_stat(path(src.dir)) then
        return notify("missing folder: " .. path(src.dir), vim.log.levels.WARN)
    end
    if name == "labs" then
        return browse_labs()
    end
    Snacks.picker.files({ title = src.desc, cwd = path(src.dir), ft = src.ft })
end

function M.grep()
    Snacks.picker.grep({ title = "Grep scratch", cwd = M.root })
end

function M.files()
    Snacks.picker.files({ title = "Scratch files", cwd = M.root })
end

-- Creation -----------------------------------------------------------------------------------------

local function new_lab()
    local templates = {}
    for name, type in vim.fs.dir(path("templates")) do
        local template = name:match("^lab%-(.+)$")
        if type == "directory" and template then
            table.insert(templates, template)
        end
    end
    table.sort(templates)
    vim.ui.select(templates, { prompt = "Lab template" }, function(template)
        if not template then
            return
        end
        input("Lab name (lowercase, digits, dashes): ", function(name)
            just({ "lab", name, template }, function(dir)
                edit(vim.fs.joinpath(dir, "README.md"))
            end)
        end)
    end)
end

-- No template for requests: http/<service>/<name>.http, written on first save.
local function new_http()
    choose_subdir("http", "service", function(service)
        input("Request file: ", function(name)
            if not name:match("%.http$") then
                name = name .. ".http"
            end
            vim.fn.mkdir(path("http", service), "p")
            edit(path("http", service, name))
        end)
    end)
end

---@param name string
function M.new(name)
    local src = get(name)
    if name == "labs" then
        return new_lab()
    elseif name == "http" then
        return new_http()
    elseif not src.kind then
        return notify(src.desc .. " are not created from Neovim", vim.log.levels.WARN)
    elseif src.kind == "daily" then
        return just({ "new", "daily" }, edit)
    end

    local function ask_title(topic)
        input("New " .. src.kind .. ": ", function(title)
            just({ "new", src.kind, title, topic }, edit)
        end)
    end
    if src.topic then
        choose_subdir(src.dir, "topic", ask_title)
    else
        ask_title()
    end
end

-- Keymaps and command ------------------------------------------------------------------------------

---@return { [1]: string, [2]: function, desc: string }[]
function M.keys()
    local keys = {
        {
            M.prefix .. "d",
            function()
                M.new("daily")
            end,
            desc = "Today's log",
        },
        { M.prefix .. "/", M.grep, desc = "Grep scratch" },
        { M.prefix .. "f", M.files, desc = "Scratch files" },
        {
            "<leader>rl",
            function()
                M.open("http")
            end,
            desc = "List requests",
        },
    }
    for _, src in ipairs(M.sources) do
        if src.key then
            table.insert(keys, {
                M.prefix .. src.key,
                function()
                    M.open(src.name)
                end,
                desc = src.desc,
            })
            if creatable(src) then
                table.insert(keys, {
                    M.prefix .. src.key:upper(),
                    function()
                        M.new(src.name)
                    end,
                    desc = "New " .. src.desc:gsub("s$", ""),
                })
            end
        end
    end
    return keys
end

local function complete(arglead, cmdline)
    local args = vim.split(cmdline, "%s+", { trimempty = true })
    local position = #args - (arglead == "" and 0 or 1) -- arguments before the one being typed
    local creating = args[2] == "new"
    if position > 2 or (position == 2 and not creating) then
        return {}
    end
    local candidates = creating and {} or { "new", "grep", "files" }
    for _, src in ipairs(M.sources) do
        if not creating or creatable(src) then
            table.insert(candidates, src.name)
        end
    end
    return vim.tbl_filter(function(c)
        return vim.startswith(c, arglead)
    end, candidates)
end

-- :Yoda <source> | :Yoda new <source> | :Yoda grep | :Yoda files
local function command(opts)
    local action, name = opts.fargs[1], opts.fargs[2]
    local ok, err = pcall(function()
        if action == "grep" then
            M.grep()
        elseif action == "files" then
            M.files()
        elseif action == "new" then
            if not name then
                error("usage: :Yoda new <source>", 0)
            end
            M.new(name)
        else
            M.open(action)
        end
    end)
    if not ok then
        notify(tostring(err), vim.log.levels.ERROR)
    end
end

function M.setup()
    for _, key in ipairs(M.keys()) do
        vim.keymap.set("n", key[1], key[2], { desc = key.desc })
    end
    vim.api.nvim_create_user_command("Yoda", command, { nargs = "+", complete = complete, desc = "Scratch repository" })
end

return M
