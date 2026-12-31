local DSHOW_DEVICES = {
  microphone = 'audio=麦克风阵列 (Realtek(R) Audio)',
  speaker = 'audio=立体声混音 (Realtek(R) Audio)',
  camera = 'video=Integrated Camera',
}

--- Build ffmpeg arguments for the requested inputs.
---@param flags { microphone: boolean, speaker: boolean, camera: boolean }
---@return string[]
local function build_argvs(flags)
  local argvs = {}
  local input_count = 0
  local audio_inputs = {}

  local function add_input(args)
    vim.list_extend(argvs, args)
    local idx = input_count
    input_count = input_count + 1
    return idx
  end

  local function add_audio(device)
    local idx = add_input({
      '-f',
      'dshow',
      '-rtbufsize',
      '15M',
      '-i',
      device,
    })
    table.insert(audio_inputs, idx)
  end

  if flags.microphone then
    add_audio(DSHOW_DEVICES.microphone)
  end
  if flags.speaker then
    add_audio(DSHOW_DEVICES.speaker)
  end

  -- gdigrab: desktop or the region injected by record-screen.nvim
  local desktop_args = {
    '-f',
    'gdigrab',
    '-framerate',
    '30',
    '-draw_mouse',
    '1',
  }
  if #audio_inputs > 0 then
    -- Delay the desktop video so dshow audio has time to start.
    -- Tune this value if A/V sync drifts.
    vim.list_extend(desktop_args, { '-itsoffset', '0.8' })
  end
  vim.list_extend(desktop_args, { '-i', 'desktop' })
  local desktop_idx = add_input(desktop_args)

  local camera_idx
  if flags.camera then
    camera_idx = add_input({
      '-f',
      'dshow',
      '-framerate',
      '30',
      '-video_size',
      '640x360',
      '-rtbufsize',
      '100M',
      '-i',
      DSHOW_DEVICES.camera,
    })
  end

  local filters = {}
  local video_map = string.format('%d:v', desktop_idx)
  if camera_idx then
    table.insert(
      filters,
      string.format(
        '[%d:v][%d:v]overlay=W-w-1:H-h-1[vout]',
        desktop_idx,
        camera_idx
      )
    )
    video_map = '[vout]'
  end

  local audio_map
  if #audio_inputs == 1 then
    audio_map = string.format('%d:a', audio_inputs[1])
  elseif #audio_inputs == 2 then
    table.insert(
      filters,
      string.format(
        '[%d:a][%d:a]amix=inputs=2:duration=first:dropout_transition=2[aout]',
        audio_inputs[1],
        audio_inputs[2]
      )
    )
    audio_map = '[aout]'
  end

  if #filters > 0 then
    vim.list_extend(argvs, { '-filter_complex', table.concat(filters, ';') })
  end

  vim.list_extend(argvs, { '-map', video_map })
  if audio_map then
    vim.list_extend(argvs, { '-map', audio_map })
  end

  vim.list_extend(argvs, {
    '-preset',
    'ultrafast',
    '-pix_fmt',
    'yuv420p',
    '-f',
    'mp4',
  })

  return argvs
end

local base_opts = {
  command = 'ffmpeg',
  target_dir = 'D:/视频录制',
  slop = 'C:/Users/wsdjeg/Downloads/wslop.exe',
}

return {
  'wsdjeg/record-screen.nvim',
  depends = {
    { 'wsdjeg/job.nvim' },
    { 'wsdjeg/notify.nvim' },
  },
  config = function()
    local rs = require('record-screen')

    -- Initial configuration: microphone + desktop recording.
    rs.setup(vim.tbl_extend('force', base_opts, {
      argvs = build_argvs({
        microphone = true,
        speaker = false,
        camera = false,
      }),
    }))

    vim.api.nvim_create_user_command('RecordScreen', function(opt)
      local flags = { microphone = false, speaker = false, camera = false }
      for _, v in ipairs(opt.fargs) do
        if v == 'stop' then
          rs.stop()
          return
        elseif v == '-microphone' then
          flags.microphone = true
        elseif v == '-speaker' then
          flags.speaker = true
        elseif v == '-camera' then
          flags.camera = true
        else
          vim.notify(
            'RecordScreen: unknown argument: ' .. v,
            vim.log.levels.WARN
          )
          return
        end
      end
      rs.setup(vim.tbl_extend('force', base_opts, {
        argvs = build_argvs(flags),
      }))
      rs.start()
    end, {
      nargs = '*',
      desc = 'Record screen (-microphone -speaker -camera, or stop)',
      complete = function(arglead)
        return vim.tbl_filter(function(item)
          return vim.startswith(item, arglead)
        end, { '-microphone', '-speaker', '-camera', 'stop' })
      end,
    })
  end,
  keys = {
    {
      'n',
      '<F10>',
      '<cmd>RecordScreen -speaker<cr>',
      { silent = true, desc = 'record screen with speaker' },
    },
    {
      'n',
      '<F12>',
      '<cmd>RecordScreen stop<cr>',
      { silent = true, desc = 'stop recording' },
    },
    {
      'n',
      '<F9>',
      '<cmd>lua require("record-screen").select_region()<cr>',
      { silent = true, desc = 'select screen region' },
    },
  },
  on_map = { '<F10>', '<F12>', '<F9>' },
  cmds = { 'RecordScreen' },
  desc = 'screen recording',
  dev = true,
}
