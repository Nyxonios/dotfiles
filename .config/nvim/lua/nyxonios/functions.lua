local M = {}

--- Swap the current pane with the closest pane to the left or right.
---
--- The buffer, cursor/view and focus move with the pane, so it visually
--- changes place with its neighbour, while the split geometry is kept
--- exactly as it was (works with any layout, including grids and more
--- than two panes). Floating and preview windows are ignored.
---
---@param dir 'left'|'right' Direction to swap the current pane in
function M.swap_pane(dir)
  local api = vim.api
  local cur = api.nvim_get_current_win()

  -- Collect the regular (non-floating, non-preview) windows of this tabpage.
  local wins = {}
  for _, w in ipairs(api.nvim_tabpage_list_wins(0)) do
    if api.nvim_win_get_config(w).relative == '' and not vim.wo[w].previewwindow then
      wins[#wins + 1] = w
    end
  end
  if #wins < 2 then
    return
  end

  -- Screen-space bounds of a window; used to find the visually adjacent pane.
  local span = function(w)
    local pos = vim.fn.win_screenpos(w)
    return {
      left = pos[2],
      right = pos[2] + api.nvim_win_get_width(w) - 1,
      top = pos[1],
      bottom = pos[1] + api.nvim_win_get_height(w) - 1,
    }
  end

  -- Find the nearest pane in `dir` that shares at least one screen row with
  -- the current pane (the pane immediately to the left/right of it).
  local s = span(cur)
  local target
  for _, w in ipairs(wins) do
    if w ~= cur then
      local o = span(w)
      local overlap = math.min(s.bottom, o.bottom) - math.max(s.top, o.top) + 1
      if overlap > 0 then
        local gap = dir == 'left' and (s.left - o.right) or (o.left - s.right)
        if gap >= 0
            and (not target or gap < target.gap or (gap == target.gap and overlap > target.overlap))
        then
          target = { win = w, gap = gap, overlap = overlap }
        end
      end
    end
  end

  if not target then
    vim.notify('No pane to the ' .. dir, vim.log.levels.INFO)
    return
  end
  local tw = target.win

  -- Exchange the two panes' content, carrying buffer + view along.
  local cbuf, tbuf = api.nvim_win_get_buf(cur), api.nvim_win_get_buf(tw)
  local cview = api.nvim_win_call(cur, function()
    return vim.fn.winsaveview()
  end)
  local tview = api.nvim_win_call(tw, function()
    return vim.fn.winsaveview()
  end)
  api.nvim_win_set_buf(cur, tbuf)
  api.nvim_win_call(cur, function()
    vim.fn.winrestview(tview)
  end)
  api.nvim_win_set_buf(tw, cbuf)
  api.nvim_win_call(tw, function()
    vim.fn.winrestview(cview)
  end)

  -- The pane moved; keep focus on it.
  api.nvim_set_current_win(tw)
end

function M.run_build_script()
  -- Get the current working directory as the starting point (workspace folder)
  local start_dir = vim.fn.getcwd()
  if start_dir == '' then
    vim.notify('Current working directory not available', vim.log.levels.WARN)
    return
  end

  -- Recursively search upward for build.sh
  local paths = vim.fs.find('build.sh', { upward = true, path = start_dir })
  if #paths == 0 then
    vim.notify('No build.sh file found searching upward from ' .. start_dir, vim.log.levels.WARN)
    return
  end

  -- Use the first (closest) match
  local build_path = paths[1]
  local dir = vim.fn.fnamemodify(build_path, ':h')

  -- Save the current window ID to switch back later if desired
  local prev_win_id = vim.api.nvim_get_current_win()

  -- Open a new horizontal split below with a new buffer
  vim.cmd 'belowright new'

  -- Get the buffer number of the new window
  local bufnr = vim.api.nvim_get_current_buf()

  -- Define the command to run
  local cmd = './build.sh'

  -- Start the terminal job in the new buffer
  local job_id = vim.fn.jobstart(cmd, {
    cwd = dir,
    -- term = true,
    on_exit = function(_, code, _)
      local msg = 'Build in ' .. dir
      if code == 0 then
        vim.notify(msg .. ' succeeded', vim.log.levels.INFO)
      else
        vim.notify(msg .. ' failed with exit code ' .. code, vim.log.levels.ERROR)
      end
    end,
  })

  if job_id == 0 then
    vim.notify('Failed to start terminal job', vim.log.levels.ERROR)
    return
  end

  -- Optionally rename the buffer for clarity
  vim.api.nvim_buf_set_name(bufnr, 'build-output-' .. vim.fn.fnamemodify(dir, ':t'))

  -- Start in normal mode (not insert mode) for the terminal
  vim.cmd 'startinsert!'

  -- Optionally switch back to the previous window to continue editing
  -- Uncomment the next line if you want to return focus to the original window
  vim.api.nvim_set_current_win(prev_win_id)

  -- -- Get the current working directory as the starting point (workspace folder)
  -- local start_dir = vim.fn.getcwd()
  -- if start_dir == '' then
  --   vim.notify('Current working directory not available', vim.log.levels.WARN)
  --   return
  -- end
  --
  -- -- Recursively search upward for build.sh
  -- local paths = vim.fs.find('build.sh', { upward = true, path = start_dir })
  -- if #paths == 0 then
  --   vim.notify('No build.sh file found searching upward from ' .. start_dir, vim.log.levels.WARN)
  --   return
  -- end
  --
  -- -- Use the first (closest) match
  -- local build_path = paths[1]
  -- local dir = vim.fn.fnamemodify(build_path, ':h')
  --
  -- -- Run the build.sh script in its directory without changing Neovim's global cwd
  -- local result = vim.system({ './build.sh' }, { cwd = dir }):wait()
  -- if result.code == 0 then
  --   vim.notify('Build succeeded in ' .. dir, vim.log.levels.INFO)
  -- else
  --   local output_msg = 'Build failed in ' .. dir .. ' with exit code ' .. result.code
  --   if result.stdout and result.stdout ~= '' then
  --     output_msg = output_msg .. '\nSTDOUT:\n' .. result.stdout
  --   end
  --   vim.notify(output_msg, vim.log.levels.ERROR)
  -- end
end

return M
