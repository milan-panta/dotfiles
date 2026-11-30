-- Project-wide search and replace, with a preview of every change.

-- Opens beside the current window when it is wide, below it when it is narrow.
local function split()
  return require("config.split").wide(0) and "vsplit" or "split"
end

return {
  "MagicDuck/grug-far.nvim",
  cmd = { "GrugFar", "GrugFarWithin" },
  -- stylua: ignore
  keys = {
    { "<leader>sr", function() require("grug-far").open({ windowCreationCommand = split(), prefills = { search = vim.fn.expand("<cword>") } }) end, desc = "Search and Replace in Project" },
    { "<leader>sr", function() require("grug-far").with_visual_selection({ windowCreationCommand = split() }) end, mode = "x", desc = "Search and Replace Selection in Project" },
  },
  opts = { headerMaxWidth = 80 },
}
