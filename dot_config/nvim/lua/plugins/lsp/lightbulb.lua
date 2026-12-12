local api = vim.api
local nvim_on = require('vim._core.util').nvim_on
local util = require('vim.lsp.util')
local Capability = require('vim.lsp._capability')

local M = {}

---@class (private) Lightbulb : vim.lsp.Capability
---@field active table<integer, Lightbulb>
---@field cancel_active function? cancellation function for current requests
---@field namespace integer decoration namespace
local Lightbulb = {
  name = 'lightbulb',
  method = 'textDocument/codeAction',
  namespace = api.nvim_create_namespace('nvim.lsp.lightbulb'),
  active = {},
}

Lightbulb.__index = Lightbulb
setmetatable(Lightbulb, Capability)
Capability.all[Lightbulb.name] = Lightbulb

---@param bufnr integer
function Lightbulb:new(bufnr)
  self = Capability.new(self, bufnr)

  nvim_on({ 'CursorHold', 'CursorHoldI' }, self.augroup, { buf = bufnr }, function()
    self:send_request()
  end)

  nvim_on('WinLeave', self.augroup, { buf = bufnr }, function()
    self:clear()
  end)

  return self
end

function Lightbulb:destroy()
  api.nvim_buf_clear_namespace(self.bufnr, self.namespace, 0, -1)
  Capability.destroy(self)
end

function Lightbulb:clear()
  if self.cancel_active then
    self.cancel_active()
    self.cancel_active = nil
  end
  api.nvim_buf_clear_namespace(self.bufnr, self.namespace, 0, -1)
end

function Lightbulb:send_request()
  ---@type lsp.CodeActionParams
  local params = vim.tbl_extend('keep', util.make_range_params(0, 'utf-8'), {
    context = {
      diagnostics = {},
      triggerKind = vim.lsp.protocol.CodeActionTriggerKind.Automatic
    }
  })

  if self.cancel_active then
    self.cancel_active()
  end

  self.cancel_active = vim.lsp.buf_request_all(self.bufnr, 'textDocument/codeAction', params, function(responses, _)
    local has_actions = false
    for cid, response in pairs(responses) do
      if self.client_state[cid] and response.result and not vim.tbl_isempty(response.result) then
        has_actions = true
        break
      end
    end

    api.nvim_buf_clear_namespace(self.bufnr, self.namespace, 0, -1)

    if has_actions then
      local opts = {
        priority = 10,
        strict = false,
        sign_text = '󰌶',
        sign_hl_group = 'DiagnosticSignWarn',
      }
      local row, col = params.range.start.line, params.range.start.character
      api.nvim_buf_set_extmark(self.bufnr, self.namespace, row, col, opts)
    end
  end)
end

-- ---@param topline integer
-- ---@param botline integer
-- function Lightbulb:on_win(topline, botline)
--   api.nvim_buf_clear_namespace(self.bufnr, self.namespace, topline, botline)
--   if self.position and self.position.row >= topline and self.position.row <= botline then
--     local opts = {
--       priority = 10,
--       strict = false,
--       sign_text = '󰌶',
--       sign_hl_group = 'DiagnosticSignWarn',
--     }
--     local row, col = self.position:to_extmark()
--     self.extmark_id = vim.api.nvim_buf_set_extmark(self.bufnr, self.namespace, row, col, opts)
--   end
-- end
--
---@param filter? vim.lsp.capability.enable.Filter
function M.is_enabled(filter)
  return vim.lsp._capability.is_enabled('lightbulb', filter)
end

---@param enable? boolean true/nil to enable, false to disable
---@param filter? vim.lsp.capability.enable.Filter
function M.enable(enable, filter)
  vim.lsp._capability.enable('lightbulb', enable, filter)
end

-- local namespace = api.nvim_create_namespace('nvim.lsp.lightbulb')
-- api.nvim_set_decoration_provider(namespace, {
--   on_win = function(_, _, bufnr, topline, botline)
--     local provider = Lightbulb.active[bufnr]
--     if provider then
--       provider:on_win(topline, botline)
--     end
--   end,
-- })

return M
