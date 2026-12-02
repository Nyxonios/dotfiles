-- Pretty diagnostics/lists, but mostly here for the document [S]ymbols
-- outline/window: <leader>st (mnemonic: [S]ymbols [T]ree)
return {
  'folke/trouble.nvim',
  cmd = 'Trouble',
  -- win.size: absolute columns, or a fraction <= 1 of the editor width.
  -- Trouble's split default is a fixed 30 columns, which truncates long
  -- Go symbol names; 50 fits method names like (*Service).finalizeMigration.
  opts = {
    modes = {
      symbols = {
        win = { size = 50 },
      },
    },
  },
  keys = {
    {
      '<leader>st',
      '<cmd>Trouble symbols toggle focus=false<cr>',
      desc = '[S]ymbols outline (Trouble)',
    },
  },
}
