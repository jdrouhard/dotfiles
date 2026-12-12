local M = {
  'https://forge.barrettruth.com/barrettruth/diffs.nvim',
  event = 'VeryLazy',
}

function M.config()
  vim.g.diffs = {
    integrations = {
      fugitive = true,
      gitsigns = true,
    }
  }
end

return M
