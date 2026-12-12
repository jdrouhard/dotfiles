local api = vim.api
local tokens = vim.lsp.semantic_tokens

local M = {}

M.pending_requests = vim.defaulttable()

local ignored_methods = {
  'semanticTokens',
  'documentSymbol',
  'inlayHint',
  'diagnostic',
  'foldingRange',
  'codeLens',
  'documentLink',
  'documentColor',
  'formatting',
  '^workspace/',
}

local function should_track(method)
  for _, pattern in ipairs(ignored_methods) do
    if method:match(pattern) then
      return false
    end
  end
  return true
end

function M.track_request(request_event)
  local requests = M.pending_requests

  local bufnr = request_event.buf
  local client_id = request_event.data.client_id
  local request_id = request_event.data.request_id
  local request = request_event.data.request

  if request.type == 'pending' then
    if should_track(request.method) then
      requests[bufnr][client_id][request_id] = request
    end
  elseif vim.tbl_get(requests, bufnr, client_id, request_id) then
    requests[bufnr][client_id][request_id] = nil
    if vim.tbl_isempty(requests[bufnr][client_id]) then
      requests[bufnr][client_id] = nil
    end
    if vim.tbl_isempty(requests[bufnr]) then
      requests[bufnr] = nil
    end
  end
end

function M.cancel_pending_requests(bufnr)
  local requests = M.pending_requests
  if not rawget(requests, bufnr) then
    return
  end
  for client_id, reqs in pairs(requests[bufnr]) do
    local client = vim.lsp.get_client_by_id(client_id)
    if client then
      for id, _ in pairs(reqs) do
        if client.requests[id] then
          client:cancel_request(id)
        end
      end
    end
  end
  requests[bufnr] = nil
end

function M.toggle_tokens(bufnr)
  bufnr = bufnr or api.nvim_get_current_buf()
  tokens.enable(not tokens.is_enabled({ bufnr = bufnr }), { bufnr = bufnr })
end

return M
