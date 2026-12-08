-- Fuzzy finder for files, grep, buffers, and symbols (via the aerial extension).
-- Aerial is a dependency so it's loaded by the time the extension is registered.
-- Git root of the current file, falling back to the cwd outside a repo.
local function git_root()
  local dir = vim.fn.expand("%:p:h")
  if dir == "" or vim.fn.isdirectory(dir) == 0 then
    return vim.uv.cwd()
  end
  local root = vim.fn.systemlist({ "git", "-C", dir, "rev-parse", "--show-toplevel" })[1]
  return vim.v.shell_error == 0 and root or vim.uv.cwd()
end

-- Directories whose contents never show up in pickers (caches, VCS data, envs).
local ignored_dirs = {
  "__pycache__", ".git", ".venv", "venv", "node_modules", ".ipynb_checkpoints",
  ".mypy_cache", ".pytest_cache", ".ruff_cache", ".tox", ".eggs",
}
-- Lua patterns for individual files.
local ignored_files = { "%.py[co]$", "%.DS_Store$", "%.egg%-info/" }

-- Match each directory as a whole path component, at the start of the path or after a slash.
local function ignore_patterns()
  local patterns = vim.deepcopy(ignored_files)
  for _, dir in ipairs(ignored_dirs) do
    local escaped = vim.pesc(dir)
    table.insert(patterns, "^" .. escaped .. "/")
    table.insert(patterns, "/" .. escaped .. "/")
  end
  return patterns
end

return {
  "nvim-telescope/telescope.nvim",
  branch = "0.1.x",
  cmd = "Telescope",
  dependencies = {
    "nvim-lua/plenary.nvim",
    "stevearc/aerial.nvim",
    { "nvim-telescope/telescope-fzf-native.nvim", build = "make" },
    "nvim-telescope/telescope-file-browser.nvim",
  },
  keys = {
    -- File browser at the repo root: an empty prompt lists one folder, typing searches the whole repo.
    { "<leader>ff", function() require("telescope").extensions.file_browser.file_browser({ path = git_root(), cwd = git_root() }) end, desc = "Browse files (repo)" },
    { "<leader>fa", function() require("telescope.builtin").find_files({ cwd = git_root() }) end, desc = "Find all files, flat (repo)" },
    { "<leader>fg", function() require("telescope.builtin").live_grep({ cwd = git_root() }) end, desc = "Live grep (repo)" },
    { "<leader>fF", function() require("telescope.builtin").find_files({ cwd = vim.fn.expand("%:p:h") }) end, desc = "Find files (file's dir)" },
    { "<leader>fG", function() require("telescope.builtin").live_grep({ cwd = vim.fn.expand("%:p:h") }) end, desc = "Live grep (file's dir)" },
    { "<leader>fb", "<cmd>Telescope buffers<CR>", desc = "Buffers" },
    { "<leader>fh", "<cmd>Telescope help_tags<CR>", desc = "Help tags" },
    { "<leader>fr", "<cmd>Telescope oldfiles<CR>", desc = "Recent files" },
    { "<leader>fs", "<cmd>Telescope aerial<CR>", desc = "Symbols in file (aerial)" },
    { "<leader>fS", "<cmd>Telescope lsp_dynamic_workspace_symbols<CR>", desc = "Symbols in project (LSP)" },
  },
  config = function()
    local telescope = require("telescope")
    telescope.setup({
      defaults = { file_ignore_patterns = ignore_patterns() },
      extensions = {
        file_browser = {
          grouped = true, -- folders before files
          hidden = { file_browser = true, folder_browser = true }, -- show dotfiles like .github
          auto_depth = true, -- a non-empty prompt searches every subfolder, not just the current one
          hijack_netrw = false, -- nvim-tree already replaces netrw
          mappings = {
            i = {
              -- Plain editing keys: the defaults jump to the parent folder (<BS> on an empty
              -- prompt) and to the repo root (<C-w>). <C-g> still goes up a folder.
              ["<bs>"] = false,
              ["<C-w>"] = { "<c-s-w>", type = "command" }, -- telescope's delete-word
            },
          },
        },
      },
    })
    pcall(telescope.load_extension, "fzf")
    telescope.load_extension("aerial")
    telescope.load_extension("file_browser")
  end,
}
