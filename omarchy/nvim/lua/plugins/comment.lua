return {
  {
    "numToStr/Comment.nvim",
    dependencies = { "JoosepAlviste/nvim-ts-context-commentstring" },
    -- After the first screen is drawn, so opening a file doesn't wait for it.
    event = "VeryLazy",
    opts = function()
      return {
        -- treesitter-aware comment style (handles JSX, Vue, etc.)
        pre_hook = require("ts_context_commentstring.integrations.comment_nvim").create_pre_hook(),
      }
    end,
    config = function(_, opts)
      require("Comment").setup(opts)
      -- Neovim 0.12's get_parser returns nil instead of erroring when a filetype has no
      -- parser (e.g. mips), which crashes Comment.nvim; fall back to 'commentstring'.
      local ft = require("Comment.ft")
      local calculate = ft.calculate
      ft.calculate = function(ctx)
        if not vim.treesitter.get_parser(0, nil, { error = false }) then
          return ft.get(vim.bo.filetype, ctx.ctype)
        end
        return calculate(ctx)
      end
    end,
  },
  {
    "JoosepAlviste/nvim-ts-context-commentstring",
    lazy = true,
    opts = {
      enable_autocmd = false,
    },
  },
}
