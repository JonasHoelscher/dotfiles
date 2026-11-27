-- Minimal Neovim configuration (0.11.3+; 0.12 recommended).
vim.g.mapleader = " "
vim.g.maplocalleader = " "
local opt, map, autocmd = vim.opt, vim.keymap.set, vim.api.nvim_create_autocmd
local group = vim.api.nvim_create_augroup("UserConfig", { clear = true })
local function on(event, opts)
    opts.group = group
    autocmd(event, opts)
end

-- Editor
opt.number = true
opt.relativenumber = true
opt.list = true
opt.listchars = { tab = "» ", trail = "·", nbsp = "␣" }
opt.ignorecase = true
opt.smartcase = true
opt.scrolloff = 2
opt.undofile = true
opt.splitkeep = "screen"
opt.signcolumn = "yes"
opt.expandtab = true
opt.tabstop = 4
opt.shiftwidth = 4
opt.softtabstop = -1
opt.spelllang = { "en" }
opt.completeopt = { "menu", "menuone", "noselect" }
opt.pumheight = 8

-- Local desktop provider; OSC52 to the client terminal over SSH.
-- Local tmux also uses OSC52 if no desktop clipboard is available.
if vim.env.SSH_CONNECTION or vim.env.SSH_TTY or
    (vim.env.TMUX and not (vim.env.DISPLAY or vim.env.WAYLAND_DISPLAY)) then
    vim.g.clipboard = "osc52"
end
opt.clipboard = "unnamedplus"

-- Shared project root for navigation and build commands.
local function project_root()
    return vim.fs.root(0, ".git")
        or vim.fs.root(0, { "local_run.sh", "meson.build", "CMakeLists.txt", "Cargo.toml", "pyproject.toml" })
        or vim.fn.getcwd()
end

-- File pickers open in tabs; symbol and command pickers keep their normal behavior.
local function files(picker)
    return function()
        local actions = require("telescope.actions")
        require("telescope.builtin")[picker]({
            cwd = project_root(),
            attach_mappings = function()
                actions.select_default:replace(actions.select_tab_drop)
                return true
            end,
        })
    end
end

-- Simple tabline
function _G.SimpleTabline()
    local tabs = {}

    for i, tab in ipairs(vim.api.nvim_list_tabpages()) do
        local win = vim.api.nvim_tabpage_get_win(tab)
        local buf = vim.api.nvim_win_get_buf(win)
        local name = vim.fn.fnamemodify(
            vim.api.nvim_buf_get_name(buf), ":t"
        )

        if name == "" then name = "[No Name]" end

        local hl = tab == vim.api.nvim_get_current_tabpage()
            and "%#TabLineSel#" or "%#TabLine#"

        local modified = vim.bo[buf].modified and " + " or " "

        tabs[#tabs + 1] = hl .. "%" .. i .. "T "
            .. name:gsub("%%", "%%%%") .. modified
    end

    return table.concat(tabs) .. "%#TabLineFill#%T"
end
opt.showtabline = 1
opt.tabline = "%!v:lua.SimpleTabline()"

-- Plugins
local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not vim.uv.fs_stat(lazypath) then
    local output = vim.fn.system({ "git", "clone", "--filter=blob:none",
        "--branch=stable", "https://github.com/folke/lazy.nvim.git", lazypath })
    if vim.v.shell_error ~= 0 then error(output) end
end
opt.rtp:prepend(lazypath)
local modern_ts = vim.fn.has("nvim-0.12") == 1
local parsers = { "c", "cpp", "lua", "python", "rust", "markdown", "markdown_inline", "rst", "bibtex" }
require("lazy").setup({
    { "neovim/nvim-lspconfig" },
    { "kevinhwang91/nvim-bqf", ft = "qf" },
    {
        "nvim-telescope/telescope.nvim",
        main = "telescope",
        opts = { defaults = {
            layout_strategy = "horizontal",
            layout_config = {
                width = 0.90,
                height = 0.80,
                preview_width = 0.55,
            },
            sorting_strategy = "ascending",
            path_display = { "truncate" },
            prompt_prefix = "> ",
            selection_caret = "> ",
        } },
        dependencies = { "nvim-lua/plenary.nvim" },
        keys = {
            { "<leader>sf", files("find_files"), desc = "Project files" },
            { "<leader>sg", files("live_grep"), desc = "Project content" },
            { "<leader><leader>", files("find_files"), desc = "Project files" },
            { "<leader>ss", "<cmd>Telescope lsp_document_symbols<cr>", desc = "Symbols" },
            { "<leader>sS", "<cmd>Telescope lsp_dynamic_workspace_symbols<cr>", desc = "Workspace symbols" },
            { "<leader>sk", "<cmd>Telescope keymaps<cr>", desc = "Keymaps" },
            { "<leader>sc", "<cmd>Telescope commands<cr>", desc = "Commands" },
            { "<leader>sh", "<cmd>Telescope help_tags<cr>", desc = "Help" },
            { "<leader>/", "<cmd>Telescope current_buffer_fuzzy_find<cr>", desc = "Search buffer" },
            { "<leader>sr", files("oldfiles"), desc = "Recent files" },
            { "<leader>sG", files("git_files"), desc = "Git files" },
            { "<leader>sb", "<cmd>Telescope buffers<cr>", desc = "Buffers" },
            { "<leader>sd", "<cmd>Telescope lsp_definitions<cr>", desc = "Definitions" },
            { "<leader>sR", "<cmd>Telescope lsp_references<cr>", desc = "References" },
            { "<leader>si", "<cmd>Telescope lsp_implementations<cr>", desc = "Implementations" },
        },
    },
    {
        "nvim-treesitter/nvim-treesitter",
        branch = modern_ts and "main" or "master",
        lazy = false,
        build = ":TSUpdate",
        config = function()
            if modern_ts then
                require("nvim-treesitter").install(parsers)
            else
                require("nvim-treesitter.configs").setup({ ensure_installed = parsers })
            end
        end,
    },
    {
        "lervag/vimtex",
        lazy = false,
        init = function()
            vim.g.vimtex_view_method = "zathura"
        end,
    },
    { "barreiroleo/ltex_extra.nvim", lazy = true },
    {
        "folke/which-key.nvim",
        event = "VimEnter",
        opts = {
            preset = "helix",
            icons = { mappings = false, rules = false },
            spec = {
                { "<leader>s", group = "Search" },
                { "<leader>d", group = "Document / diagnostics" },
                { "<leader>b", group = "Tabs / buffers" },
                { "<leader>l", group = "LaTeX" },
            },
        },
        keys = {
            { "<leader>?", function() require("which-key").show({ global = false }) end,
                desc = "Buffer-local keymaps" },
        },
    },
    {
        "nvim-neo-tree/neo-tree.nvim",
        branch = "v3.x",
        main = "neo-tree",
        dependencies = { "nvim-lua/plenary.nvim", "MunifTanjim/nui.nvim" },
        cmd = "Neotree",
        keys = {
            { "<leader>e", function()
                require("neo-tree.command").execute({
                    source = "filesystem", position = "float", toggle = true,
                    dir = project_root(), reveal = true,
                })
            end, desc = "Project tree" },
        },
        opts = {
            close_if_last_window = true,
            popup_border_style = "rounded",
            enable_git_status = true,
            enable_diagnostics = false,
            default_component_configs = {
                icon = { folder_closed = "+", folder_open = "-", folder_empty = "-", default = " " },
                git_status = { symbols = { added = "+", modified = "~", deleted = "-", renamed = "r",
                    untracked = "?", ignored = "i", unstaged = "!", staged = "+", conflict = "!" } },
            },
            window = {
                position = "float",
                mappings = { ["<cr>"] = "open_tab_drop", ["o"] = "open", ["t"] = "open_tabnew" },
            },
            filesystem = {
                bind_to_cwd = false,
                hijack_netrw_behavior = "disabled",
                follow_current_file = { enabled = true },
            },
        },
    },
})
vim.cmd.colorscheme("habamax")

-- LSP: use upstream server defaults and native mappings (gra, grr, grn, K, etc.).
vim.lsp.config("clangd", { cmd = { "clangd", "--clang-tidy" } })
vim.lsp.config("rust_analyzer", {
    settings = { ["rust-analyzer"] = { check = { command = "clippy" },
        imports = { granularity = { group = "module" }, prefix = "self" } } },
})
vim.lsp.config("ltex_plus", {
    on_attach = function()
        require("ltex_extra").setup({
            load_langs = { "de-DE", "en-US" }, init_check = true,
            path = vim.fn.expand("~/.config/ltex"),
        })
    end,
    settings = { ltex = { checkFrequency = "save", language = "en-US" } },
})
on("LspAttach", {
    callback = function(ev)
        local client = vim.lsp.get_client_by_id(ev.data.client_id)
        if not client then return end
        if client:supports_method("textDocument/definition") then
            map("n", "gd", vim.lsp.buf.definition, { buffer = ev.buf, desc = "Definition" })
        end
        if client:supports_method("textDocument/completion") then
            vim.lsp.completion.enable(true, client.id, ev.buf, { autotrigger = false })
        end
    end,
})
for _, key in ipairs({ "<C-Space>", "<C-@>" }) do
    map("i", key, vim.lsp.completion.get, { desc = "LSP completion" })
end
vim.lsp.enable({ "lua_ls", "ruff", "pyright", "clangd", "ltex_plus", "rust_analyzer" })
vim.diagnostic.config({ virtual_text = false, virtual_lines = false,
    signs = true, underline = true, update_in_insert = false, severity_sort = true })
map("n", "<leader>dd", vim.diagnostic.open_float, { desc = "Show diagnostic" })
map("n", "<leader>q", vim.diagnostic.setloclist, { desc = "Diagnostics list" })

-- Filetype settings
on("FileType", { callback = function()
    vim.opt_local.formatoptions:remove({ "c", "r", "o" })
end })
on("FileType", {
    pattern = { "c", "cpp", "lua", "python", "rust", "markdown", "rst", "bib" },
    callback = function(ev)
        if pcall(vim.treesitter.start, ev.buf) and vim.bo[ev.buf].filetype == "python" then
            vim.bo[ev.buf].syntax = "python"
        end
    end,
})
on("FileType", { pattern = "python", callback = function() vim.opt_local.colorcolumn = "81" end })
on("FileType", { pattern = { "c", "cpp", "rust" }, callback = function() vim.opt_local.colorcolumn = "101" end })
on("FileType", { pattern = { "markdown", "tex", "gitcommit", "rst" },
    callback = function() vim.opt_local.spell = true end })
on("TextYankPost", { callback = function() vim.hl.on_yank() end })

-- Prose: native spelling and LTeX language selection.
map("n", "<leader>dt", function()
    vim.opt_local.spelllang = vim.opt_local.spelllang:get()[1] == "en" and "de" or "en"
    vim.notify("Spellcheck: " .. table.concat(vim.opt_local.spelllang:get(), ", "))
end, { desc = "Toggle spelling language" })
map("n", "<leader>dl", function()
    local clients = vim.lsp.get_clients({ name = "ltex_plus", bufnr = 0 })
    if #clients == 0 then return vim.notify("No active LTeX client", vim.log.levels.WARN) end
    vim.ui.select({ "en-US", "de-DE" }, { prompt = "LTeX language:" }, function(lang)
        if not lang then return end
        for _, client in ipairs(clients) do
            client.config.settings = vim.tbl_deep_extend("force", client.config.settings or {}, { ltex = { language = lang } })
            client:notify("workspace/didChangeConfiguration", { settings = client.config.settings })
        end
    end)
end, { desc = "LTeX language" })

-- Format only with the intended server, and only in configured C/Python projects.
local clang = { name = "clangd", markers = { ".clang-format", "_clang-format" } }
local formatters = { c = clang, cpp = clang, rust = { name = "rust_analyzer" },
    python = { name = "ruff", markers = { "ruff.toml", ".ruff.toml" } } }
local function has_format_config(buf, config)
    if not config.markers or vim.fs.root(buf, config.markers) then return true end
    if config.name ~= "ruff" then return false end
    local dir = vim.fs.dirname(vim.api.nvim_buf_get_name(buf))
    for _, path in ipairs(vim.fs.find("pyproject.toml", { path = dir, upward = true, limit = math.huge })) do
        for _, line in ipairs(vim.fn.readfile(path)) do
            if line:match("^%s*%[%s*tool%.ruff%s*%]") or line:match("^%s*%[%s*tool%.ruff%.") then return true end
        end
    end
    return false
end
on("BufWritePre", { callback = function(ev)
    local config = formatters[vim.bo[ev.buf].filetype]
    if not config or not has_format_config(ev.buf, config) then return end
    for _, client in ipairs(vim.lsp.get_clients({ bufnr = ev.buf, name = config.name })) do
        if client:supports_method("textDocument/formatting") then
            vim.lsp.buf.format({ bufnr = ev.buf, id = client.id, timeout_ms = 2000 })
            return
        end
    end
end })
on("BufWritePre", { pattern = "*.bib", callback = function(ev)
    if vim.fn.executable("bibfmt") == 0 then return end
    local input = vim.api.nvim_buf_get_lines(ev.buf, 0, -1, false)
    local output = vim.fn.systemlist({ "bibfmt", "/dev/stdin" }, input)
    if vim.v.shell_error ~= 0 then
        return vim.notify(table.concat(output, "\n"), vim.log.levels.ERROR)
    end
    if not vim.deep_equal(input, output) then
        local view = vim.fn.winsaveview()
        vim.api.nvim_buf_set_lines(ev.buf, 0, -1, false, output)
        vim.fn.winrestview(view)
    end
end })

-- Native tabs, always visible. Keep buffers accessible via Telescope.
map("n", "<S-l>", "<cmd>tabnext<cr>", { desc = "Next tab" })
map("n", "<S-h>", "<cmd>tabprevious<cr>", { desc = "Previous tab" })
map("n", "<leader>bn", "<cmd>tabnew<cr>", { desc = "New tab" })
map("n", "<leader>bc", "<cmd>tabclose<cr>", { desc = "Close tab" })
map("n", "<leader>bo", "<cmd>tabonly<cr>", { desc = "Close other tabs" })
map("n", "<leader>bd", "<cmd>bdelete<cr>", { desc = "Delete buffer" })

-- Persistent interactive terminal, one per editor instance.
local term_buf
local function open_term()
    if term_buf and vim.api.nvim_buf_is_valid(term_buf) then
        local win = vim.fn.bufwinid(term_buf)
        if win ~= -1 then vim.api.nvim_set_current_win(win); return end
        vim.cmd("botright 55vsplit")
        vim.api.nvim_win_set_buf(0, term_buf)
    else
        vim.cmd("botright 55vnew")
        vim.cmd.terminal()
        term_buf = vim.api.nvim_get_current_buf()
        vim.bo.buflisted = false
        vim.bo.bufhidden = "hide"
    end
    vim.wo.number = false
    vim.wo.relativenumber = false
    vim.wo.signcolumn = "no"
    vim.wo.winfixwidth = true
end
local function toggle_term()
    local win = term_buf and vim.fn.bufwinid(term_buf) or -1
    if win ~= -1 and #vim.api.nvim_tabpage_list_wins(0) > 1 then
        vim.api.nvim_win_close(win, false)
    else
        open_term()
        vim.cmd.startinsert()
    end
end
on("TermClose", { callback = function(ev)
    if ev.buf ~= term_buf then return end
    term_buf = nil
    vim.schedule(function()
        if vim.api.nvim_buf_is_valid(ev.buf) then vim.api.nvim_buf_delete(ev.buf, { force = true }) end
    end)
end })
map("n", "<leader>t", toggle_term, { desc = "Toggle terminal" })
map("t", "<C-t>", toggle_term, { desc = "Toggle terminal" })
map("t", "<Esc>", [[<C-\><C-n>]])
for _, dir in ipairs({ "h", "j", "k", "l" }) do
    map("n", "<C-" .. dir .. ">", "<C-w>" .. dir)
    map("t", "<C-" .. dir .. ">", [[<C-\><C-n><C-w>]] .. dir)
end

-- Run/build in a separate job terminal so commands cannot be sent to a busy shell.
local function run_job(argv, cwd)
    vim.cmd("botright 55vnew")
    vim.bo.buflisted = false
    vim.wo.number = false
    vim.wo.relativenumber = false
    vim.wo.signcolumn = "no"
    vim.fn.jobstart(argv, { term = true, cwd = cwd })
    vim.cmd.startinsert()
end
map("n", "<F5>", function()
    local ft, file = vim.bo.filetype, vim.api.nvim_buf_get_name(0)
    local root = vim.fs.root(0, { "meson.build", "CMakeLists.txt", "pyproject.toml", "Makefile" }) or project_root()
    local argv
    if ft == "python" then
        argv = { "python", file }
    elseif ft == "c" or ft == "cpp" then
        if vim.uv.fs_stat(root .. "/build/meson-info") then
            argv = { "meson", "compile", "-C", "build" }
        elseif vim.uv.fs_stat(root .. "/build/CMakeCache.txt") then
            argv = { "cmake", "--build", "build", "--parallel", "8" }
        else
            argv = { "make", "-j8", "-C", "build" }
        end
    else
        return vim.notify("F5 not configured for " .. ft, vim.log.levels.WARN)
    end
    vim.cmd.write()
    run_job(argv, root)
end, { desc = "Run or build" })
map("n", "<F6>", function()
    local root = vim.fs.root(0, "local_run.sh") or project_root()
    if vim.fn.filereadable(root .. "/local_run.sh") ~= 1 then
        return vim.notify("No local_run.sh found", vim.log.levels.WARN)
    end
    vim.cmd.write()
    run_job({ "bash", "local_run.sh" }, root)
end, { desc = "Run local_run.sh" })
