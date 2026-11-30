vim.bo.commentstring = "# %s"
vim.bo.comments = ":#"
vim.opt_local.iskeyword:append({ "$", "." }) -- $t0 and .data are single words
vim.bo.backupcopy = "yes" -- write in place so Saturn's file watcher sees the save (it watches the inode)

-- Save as soon as an edit lands, so Saturn (which reloads on file change) and MARS
-- (which assembles from disk) always see the current code.
vim.api.nvim_create_autocmd({ "InsertLeave", "TextChanged" }, {
  group = vim.api.nvim_create_augroup("mips_autosave_" .. vim.api.nvim_get_current_buf(), { clear = true }),
  buffer = 0,
  nested = true,
  callback = function()
    if vim.bo.modified and vim.bo.buftype == "" and vim.api.nvim_buf_get_name(0) ~= "" then
      vim.cmd("silent update")
    end
  end,
})
