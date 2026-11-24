-- Pretty diagnostics/lists, but mostly here for the document [S]ymbols
-- outline/window: <leader>st (mnemonic: [S]ymbols [T]ree)
return {
  'folke/trouble.nvim',
  cmd = 'Trouble',
  opts = {},
  keys = {
    {
      '<leader>st',
      '<cmd>Trouble symbols toggle focus=false<cr>',
      desc = '[S]ymbols outline (Trouble)',
    },
  },
}
