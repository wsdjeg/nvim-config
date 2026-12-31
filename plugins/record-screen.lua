return {
  'wsdjeg/record-screen.nvim',
  config = function()
    require('plugins.record-screen')
  end,
  keys = {
    {
      'n',
      '<F10>',
      '<cmd>RecordScreen -speaker<Cr>',
      { silent = true, desc = 'record screen with speaker' },
    },
    {
      'n',
      '<F12>',
      '<cmd>RecordScreen stop<Cr>',
      { silent = true, desc = 'stop recording' },
    },
    {
      'n',
      '<F9>',
      '<cmd>lua require("record-screen").select_region()<cr>',
      { silent = true },
    },
  },
  on_map = { '<F10>', '<F12>', '<F9>' },
  cmds = { 'RecordScreen' },
  desc = 'screen recording',
  dev = true,
}
