local is_windows = vim.fn.has('win32') == 1
local bundle_dir = is_windows and 'D:/' or vim.fn.stdpath('data') .. '/site/pack/'
local git_base = is_windows and 'git@github.com:' or 'https://github.com/'

local function bootstrap(repo)
  if vim.fn.isdirectory(bundle_dir .. repo) == 0 then
    vim.fn.system({
      'git',
      'clone',
      '--depth',
      '1',
      git_base .. repo .. '.git',
      bundle_dir .. repo,
    })
  end
  vim.opt.runtimepath:prepend(bundle_dir .. repo)
end

bootstrap('wsdjeg/notify.nvim')
bootstrap('wsdjeg/job.nvim')
bootstrap('wsdjeg/nvim-plug')

local plug_bundle_dir = is_windows and 'D:/bundle_dir' or vim.fn.stdpath('data') .. '/bundle_dir'
local dev_path = is_windows and 'D:/wsdjeg' or vim.env.HOME .. '/wsdjeg'

require('plug').setup({

  bundle_dir = plug_bundle_dir,
  raw_plugin_dir = plug_bundle_dir .. '/raw_plugin',
  -- ui = 'notify',
  http_proxy = is_windows and 'http://127.0.0.1:7890' or nil,
  https_proxy = is_windows and 'http://127.0.0.1:7890' or nil,
  enable_priority = false,
  enable_luarocks = true,
  max_processes = 16,
  dev_path = dev_path,
})

require('plug').add({
  {
    'wsdjeg/logger.nvim',
    priority = 99,
    config = function()
      require('logger').setup({ level = 0 })
      vim.keymap.set(
        'n',
        '<leader>hl',
        '<cmd>lua require("logger").viewRuntimeLog()<cr>',
        { silent = true }
      )
    end,
    desc = 'neovim runtime logger',
  },
  {
    'wsdjeg/notify.nvim',
    dev = true,
    desc = 'floating notification',
    opts = {
      border = { '┏', '━', '┓', '┃', '┛', '━', '┗', '┃' }
        or 'rounded',
    },
  },
})
require('plug').add({
  {
    'wsdjeg/ctags.nvim',
    config = function()
      require('ctags').setup()

      local function update_ctags_option()
        local project_root = vim.fn.getcwd()
        local dir = require('ctags.util').unify_path(
          require('ctags.config').cache_dir
        ) .. require('ctags.util').path_to_fname(project_root)
        local tags = vim.tbl_filter(function(t)
          return not vim.startswith(
            t,
            require('ctags.util').unify_path(
              require('ctags.config').cache_dir
            )
          )
        end, vim.split(vim.o.tags, ','))
        table.insert(tags, dir .. '/tags')
        vim.o.tags = table.concat(tags, ',')
      end
      vim.fn.timer_start(500, function()
        require('rooter').reg_callback(update_ctags_option)
      end, { ['repeat'] = 1 })
    end,
    desc = 'ctags integration in neovim',
  },
  { 'wsdjeg/toml.nvim', dev = true, desc = 'toml file parser' },
  {
    'wsdjeg/tasks.nvim',
    keys = {
      {
        'n',
        '<leader>ft',
        '<cmd>Picker tasks<cr>',
        { silent = true, desc = 'fuzzy find tasks' },
      },
    },
    dev = true,
    desc = 'tasks manager inspired from vscode',
  },
  { 'rhysd/clever-f.vim' },
  {
    'mzlogin/vim-markdown-toc',
    config = function()
      vim.g.vmt_list_item_char = '-'
    end,
  },
  {
    'hrsh7th/nvim-cmp',
    config = function()
      require('plugins.cmp')
    end,
    depends = {
      { 'hrsh7th/cmp-nvim-lsp' },
      { 'hrsh7th/cmp-buffer' },
      { 'hrsh7th/cmp-path' },
      { 'hrsh7th/cmp-emoji' },
      {
        'L3MON4D3/LuaSnip',
        module = 'luasnip',
        priority = 60,
        config = function()
          local paths = {}
          paths[#paths + 1] = require('plug.config').bundle_dir
            .. '/honza/vim-snippets/snippets'
          paths[#paths + 1] = vim.fn.stdpath('config') .. '/snippets'
          require('luasnip').config.setup({ enable_autosnippets = true })
          require('luasnip.loaders.from_snipmate').lazy_load({ paths = paths })
        end,
        events = { 'InsertEnter' },
      },
      {
        'uga-rosa/cmp-dictionary',
        config = function()
          require('cmp_dictionary').setup({
            paths = is_windows and { 'D:/me/dict/words.txt' }
              or { vim.env.HOME .. '/.config/nvim/dict/words.txt' },
            exact_length = 2,
          })
        end,
      },
      { 'onsails/lspkind.nvim' },
      { 'honza/vim-snippets' },
      { 'saadparwaiz1/cmp_luasnip' },
      { 'rafamadriz/friendly-snippets' },
    },
    dev = true,
  },
  {
    'wsdjeg/iedit.nvim',
    keys = {
      {
        'n',
        '<leader>se',
        "<cmd>lua require('iedit').start()<cr>",
        { silent = true, desc = 'open iedit mode' },
      },
    },
    desc = 'iedit mode for neovim',
  },
  {
    'yorickpeterse/nvim-window',
    config = function()
      vim.keymap.set(
        'n',
        'sj',
        "<cmd>lua require('nvim-window').pick()<cr>",
        { silent = true }
      )
    end,
  },
  {
    'kylechui/nvim-surround',
    events = { 'VimEnter' },
    config = function()
      require('nvim-surround').setup({
        -- Configuration here, or leave empty to use defaults
      })
    end,
  },
  {
    'wsdjeg/dashboard-nvim',
    events = { 'VimEnter' },
    config = function()
      require('dashboard').setup({
        shortcut_type = 'number',
        config = { project = { enable = false } },
      })
      vim.keymap.set('n', '<leader>as', function()
        if vim.bo.modifiable == false then
          vim.cmd('Dashboard')
        else
          vim.cmd('Dashboard!')
        end
      end, { silent = true })
    end,
    dev = true,
    desc = 'forked dashboard plug',
  },
  {
    'wsdjeg/record-key.nvim',
    cmds = { 'RecordKeyToggle' },
    keys = {
      {
        'n',
        '<F9>',
        '<cmd>RecordKeyToggle<cr>',
        { silent = true, desc = 'toggle recording key' },
      },
    },
    opts = {
      timeout = 3000,
      max_count = 7,
      winhighlight = 'NormalFloat:Todo,FloatBorder:WinSeparator',
    },
    desc = 'key binding recording tool',
  },
  {
    'wsdjeg/winbar.nvim',
    enabled = false,
  },
  {
    'wsdjeg/ctrlg.nvim',
    keys = {
      {
        'n',
        '<C-g>',
        '<cmd>lua require("ctrlg").display()<cr>',
        { silent = true, desc = 'ctrlg info' },
      },
    },
    desc = 'enhanced Ctrl-G status information',
  },
  {
    'mhinz/vim-signify',
    events = { 'VimEnter' },
  },
  {
    'rakr/vim-one',
    config = function()
      vim.api.nvim_create_autocmd({ 'ColorScheme' }, {
        pattern = { 'one' },
        group = vim.api.nvim_create_augroup(
          'colorscheme-one',
          { clear = true }
        ),
        callback = function()
          -- DashboardHeader DashboardFooter
          -- Hyper theme
          -- DashboardProjectTitle DashboardProjectTitleIcon DashboardProjectIcon
          -- DashboardMruTitle DashboardMruIcon DashboardFiles DashboardShortCutIcon
          vim.cmd([[
          hi VertSplit guibg=#282c34 guifg=#181A1F
          hi SPCFloatBorder guibg=#282c34 guifg=#181A1F
          hi SPCNormalFloat guifg=#abb2bf guibg=#282c34
          hi EndOfBuffer guifg=#282c34 guifg=#282c34
          hi clear StatusLineNC
          hi link StatusLineNC Normal
          hi link WinSeparator VertSplit
          hi link DashboardHeader Number
          hi link DashboardFooter Number
          hi link DashboardFiles Comment
          hi link DashboardShortCutIcon Character
          hi link DashboardMruTitle Todo
          hi link DashboardMruIcon Label
          ]])
        end,
      })
      vim.cmd([[
      colorscheme one
      ]])
    end,
    priority = 100,
    desc = 'neovim colorscheme',
  },
  {
    'lukas-reineke/indent-blankline.nvim',
    config = function()
      require('ibl').setup({
        exclude = { filetypes = { 'dashboard' } },
        scope = { enabled = false },
      })
    end,
  },
  {
    'windwp/nvim-autopairs',
    config = function()
      require('nvim-autopairs').setup({})
    end,
    events = { 'InsertEnter' },
  },
  {
    'wsdjeg/gitlink.nvim',
    config = function()
      require('gitlink').setup()
      vim.keymap.set('n', '<leader>fy', function()
        require('gitlink').copy()
      end, { silent = true })
      vim.keymap.set('n', '<leader>fY', function()
        require('gitlink').open()
      end, { silent = true })
    end,
    dev = true,
    on_map = { '<leader>fy', '<leader>fY' },
    desc = "Goto/Copy File's Online Link ",
  },
})
require('plug').load()
