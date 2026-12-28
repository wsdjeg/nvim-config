--- provider for AMD Radeon Cloud Token Factory
--- https://developer.amd.com.cn/radeon/tokenfactory

local M = {}

local job = require('job')
local sessions = require('chat.sessions')
local config = require('chat.config')

function M.available_models()
  -- Public Free Model APIs, $10/day shared quota, reset at midnight.
  return {
    'DeepSeek-V4-Flash-0731',
    'DeepSeek-V4-Flash-Vision-Exp',
    'Qwen3.8-Flash-Next',
    'MiniCPM-V46',
    'MiniCPM5-1B',
  }
end

function M.request(opt)
  local cmd = {
    'curl',
    '-s',
    'https://developer.amd.com.cn/radeon/api/v1/chat/completions',
    '-H',
    'Content-Type: application/json',
    '-H',
    'Authorization: Bearer ' .. config.config.api_key.amd,
    '-X',
    'POST',
    '-d',
    '@-',
  }

  local body = vim.json.encode({
    model = sessions.get_session_model(opt.session),
    messages = opt.messages,
    stream = true,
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

