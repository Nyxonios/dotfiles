return {
  'sindrets/diffview.nvim',
  dependencies = {
    'nvim-lua/plenary.nvim',
  },
  -- lazy-load: only load on of these commands/keys is used
  cmd = { 'DiffviewOpen', 'DiffviewClose', 'DiffviewFileHistory' },
  keys = {
    { '<leader>gd', '<cmd>DiffviewOpen<cr>', desc = 'Open diffview' },
    { '<leader>gr', '<cmd>DiffviewOpen --cached<cr>', desc = 'Diffview staged changes' },
    { '<leader>gh', '<cmd>DiffviewFileHistory %<cr>', desc = 'Diffview file history (current file)' },
  },
  opts = {},
}
