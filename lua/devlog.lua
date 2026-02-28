local function setup() end

-- Write a devlog entry, in normal mode
local function devlog_normal_mode()
  local root = vim.trim(vim.fn.system("git rev-parse --show-toplevel"))
  local in_git = vim.v.shell_error == 0
  local project = in_git and vim.fn.fnamemodify(root, ":t") or nil
  local prompt = project and ("Devlog (" .. project .. "): ") or "Devlog: "
  vim.ui.input({ prompt = prompt }, function(input)
    if not input or input == "" then
      return
    end
    local cmd = { "devlog", "-m", input }
    if project then
      vim.list_extend(cmd, { "-p", project })
    end
    vim.fn.system(cmd)
    if vim.v.shell_error ~= 0 then
      vim.notify("devlog failed", vim.log.levels.ERROR)
    else
      vim.notify("Devlog entry added", vim.log.levels.INFO)
    end
  end)
end

-- Write a devlog entry, in visual mode, including selected text
local function devlog_visual_mode()
  local root = vim.trim(vim.fn.system("git rev-parse --show-toplevel"))
  local in_git = vim.v.shell_error == 0
  local project = in_git and vim.fn.fnamemodify(root, ":t") or nil
  local filepath = vim.fn.expand("%:p")
  local file_prefix
  if in_git then
    file_prefix = "@" .. filepath:sub(#root + 2)
  else
    file_prefix = filepath
  end

  -- If still in visual mode (e.g. <Cmd> mapping or which-key), read the selection
  -- directly. The '< and '> marks only update after leaving visual mode, so they'd
  -- contain the previous selection.
  local m = vim.api.nvim_get_mode().mode
  local line1, line2
  if m == "v" or m == "V" or m == "\22" then
    line1 = vim.fn.line("v")
    line2 = vim.fn.line(".")
    vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes("<Esc>", true, false, true), "nx", false)
  else
    line1 = vim.fn.line("'<")
    line2 = vim.fn.line("'>")
  end
  if line1 > line2 then
    line1, line2 = line2, line1
  end

  local selected = vim.api.nvim_buf_get_lines(0, line1 - 1, line2, false)
  local ref
  if line1 == line2 then
    ref = file_prefix .. " line " .. line1
  else
    ref = file_prefix .. " lines " .. line1 .. "-" .. line2
  end

  local content = { "", "", ref, "```" }
  vim.list_extend(content, selected)
  table.insert(content, "```")

  local buf = vim.api.nvim_create_buf(false, true)
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, content)
  vim.bo[buf].bufhidden = "wipe"

  local title_label = project and ("Devlog (" .. project .. ")") or "Devlog"
  local width = math.min(80, vim.o.columns - 4)
  local height = math.min(#content + 2, math.floor(vim.o.lines * 0.5))
  local win = vim.api.nvim_open_win(buf, true, {
    relative = "editor",
    width = width,
    height = height,
    row = math.floor((vim.o.lines - height) / 2),
    col = math.floor((vim.o.columns - width) / 2),
    style = "minimal",
    border = "rounded",
    title = " " .. title_label .. " - w to submit, q to cancel ",
    title_pos = "center",
  })

  vim.api.nvim_win_set_cursor(win, { 1, 0 })
  vim.cmd("startinsert")

  local function submit()
    local lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
    local message = vim.trim(table.concat(lines, "\n"))
    if vim.api.nvim_win_is_valid(win) then
      vim.api.nvim_win_close(win, true)
    end
    if message == "" then
      return
    end
    local cmd = { "devlog", "-m", message }
    if project then
      vim.list_extend(cmd, { "-p", project })
    end
    vim.fn.system(cmd)
    if vim.v.shell_error ~= 0 then
      vim.notify("devlog failed", vim.log.levels.ERROR)
    else
      vim.notify("Devlog entry added", vim.log.levels.INFO)
    end
  end

  vim.keymap.set("n", "w", submit, { buffer = buf })

  vim.keymap.set("n", "q", function()
    if vim.api.nvim_win_is_valid(win) then
      vim.api.nvim_win_close(win, true)
    end
  end, { buffer = buf })
end

return {
  setup = setup,
  devlog_normal_mode = devlog_normal_mode,
  devlog_visual_mode = devlog_visual_mode,
}
