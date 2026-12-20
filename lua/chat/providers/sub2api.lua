local M = {}

local job = require('job')
local sessions = require('chat.sessions')
local config = require('chat.config')

function M.available_models()
  return { 'deepseek-v4.1-flash' }
end

-- Account balance, read by `chat.quota` and served by `GET /quota`. Sub2API
-- bills against a prepaid wallet, so there is no rolling window to report -
-- only what is left to spend.
M.balance = {
  url = 'https://api.yifeidengshi.com/v1/usage',
  --- Normalise the `/v1/usage` answer to one balance object.
  ---
  --- `remaining` is what is left on the current API key and `balance` is the
  --- wallet behind it; under the `unrestricted` mode the two are the same, and
  --- a per-key mode reports the key's own allowance. `remaining` is therefore
  --- the amount the pill should show, while `balance` is kept alongside as
  --- the wallet total.
  ---
  --- `isValid` maps to `available`: a key the server refuses is a state worth
  --- showing even while a leftover amount is still printed, and it follows
  --- the DeepSeek convention that absent means available.
  ---
  --- The amounts stay the values the endpoint wrote: they are numbers here
  --- (no trailing zeros to preserve), and `chat.quota` formats numbers to two
  --- decimals itself, so no conversion is needed.
  --- @param payload table decoded JSON
  --- @return table|nil balance { available, currency, total, granted?, topped_up? }
  parse = function(payload)
    if type(payload) ~= 'table' then
      return nil
    end
    if type(payload.remaining) ~= 'number' then
      return nil
    end
    return {
      available = payload.isValid ~= false,
      currency = payload.unit,
      total = payload.remaining,
      topped_up = payload.balance,
    }
  end,
}

function M.request(opt)
  local cmd = {
    'curl',
    '-s',
    'https://api.yifeidengshi.com/v1/chat/completions',
    '-H',
    'Content-Type: application/json',
    '-H',
    'Authorization: Bearer ' .. config.config.api_key.sub2api,
    '-X',
    'POST',
    '-d',
    '@-',
  }

  local body = vim.json.encode({
    model = sessions.get_session_model(opt.session),
    messages = opt.messages,
    reasoning_effort = 'high',
    thinking = {
      type = 'enabled',
    },
    stream = true,
    tool_stream = true,
    stream_options = { include_usage = true },
    tools = require('chat.tools').available_tools(),
  })

  local jobid = job.start(cmd, {
    on_stdout = opt.on_stdout,
    on_stderr = opt.on_stderr,
    on_exit = opt.on_exit,
  })
  job.send(jobid, body)
  job.send(jobid, nil)
  sessions.set_session_jobid(opt.session, jobid)

  return jobid
end

return M

