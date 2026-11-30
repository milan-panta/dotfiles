-- Picks side-by-side or stacked for new panes from the shape of the space being split, so a
-- narrow window stacks the new pane below and a wide one puts it to the right.
local M = {}

-- A terminal cell is about 2.25 times as tall as it is wide (11x25 px in this setup), so a
-- window of W x H cells looks square at W = 2.25 H.
local CELL_ASPECT = 2.25

-- Whether `win` (default: all of Neovim, which inside tmux is exactly Neovim's pane) is wider
-- than it is tall on screen.
function M.wide(win)
  local width, height = vim.o.columns, vim.o.lines - vim.o.cmdheight
  if win then
    width, height = vim.api.nvim_win_get_width(win), vim.api.nvim_win_get_height(win)
  end
  return width >= CELL_ASPECT * height
end

return M
