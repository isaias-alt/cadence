local M = {}

local instance_counter = 0
local right_hl_ns = vim.api.nvim_create_namespace("cadence_workspace_right")

local function pad_label(text)
  if type(text) ~= "string" or text == "" then
    return nil
  end
  return " " .. text .. " "
end

local function compute_geometry()
  local columns = math.max(44, vim.o.columns)
  local usable_lines = math.max(10, vim.o.lines - vim.o.cmdheight - 2)
  local gap = 2

  local max_outer_w = math.max(40, columns - 4)
  local target_outer_w = math.min(max_outer_w, math.max(50, math.floor(columns * 0.92)))
  local left_outer_w = math.floor((target_outer_w - gap) * 0.50)
  local right_outer_w = target_outer_w - gap - left_outer_w

  local left_inner_w = math.max(16, left_outer_w - 2)
  local right_inner_w = math.max(16, right_outer_w - 2)
  local total_outer_w = (left_inner_w + 2) + gap + (right_inner_w + 2)

  local start_col = math.max(0, math.floor((columns - total_outer_w) / 2))
  local right_col = start_col + (left_inner_w + 2) + gap

  local outer_h = math.min(usable_lines - 2, math.max(10, math.floor(usable_lines * 0.84)))
  local inner_h = math.max(8, outer_h - 2)
  local start_row = math.max(0, math.floor((usable_lines - (inner_h + 2)) / 2))

  return {
    left = {
      row = start_row,
      col = start_col,
      width = left_inner_w,
      height = inner_h,
    },
    right = {
      row = start_row,
      col = right_col,
      width = right_inner_w,
      height = inner_h,
    },
  }
end

local function create_scratch_buf(modifiable)
  local buf = vim.api.nvim_create_buf(false, true)
  vim.api.nvim_set_option_value("buftype", "nofile", { buf = buf })
  vim.api.nvim_set_option_value("bufhidden", "hide", { buf = buf })
  vim.api.nvim_set_option_value("swapfile", false, { buf = buf })
  vim.api.nvim_set_option_value("modeline", false, { buf = buf })
  vim.api.nvim_set_option_value("modifiable", modifiable == true, { buf = buf })
  return buf
end

local function configure_pane_options(win, opts)
  if not win or not vim.api.nvim_win_is_valid(win) then
    return
  end
  vim.api.nvim_set_option_value(
    "winhighlight",
    "Normal:NormalFloat,FloatBorder:FloatBorder,FloatTitle:Title,FloatFooter:Comment",
    { win = win }
  )
  vim.api.nvim_set_option_value("winblend", 0, { win = win })
  vim.api.nvim_set_option_value("signcolumn", "no", { win = win })
  vim.api.nvim_set_option_value("foldcolumn", "0", { win = win })
  if opts.number ~= nil then
    vim.api.nvim_set_option_value("number", opts.number, { win = win })
  end
  if opts.relativenumber ~= nil then
    vim.api.nvim_set_option_value("relativenumber", opts.relativenumber, { win = win })
  end
  if opts.cursorline ~= nil then
    vim.api.nvim_set_option_value("cursorline", opts.cursorline, { win = win })
  end
  if opts.wrap ~= nil then
    vim.api.nvim_set_option_value("wrap", opts.wrap, { win = win })
  end
  if opts.linebreak ~= nil then
    vim.api.nvim_set_option_value("linebreak", opts.linebreak, { win = win })
  end
end

local function build_win_config(box, title, footer, focusable)
  local cfg = {
    relative = "editor",
    row = box.row,
    col = box.col,
    width = box.width,
    height = box.height,
    style = "minimal",
    border = "single",
    focusable = focusable ~= false,
    zindex = 45,
  }
  local padded_title = pad_label(title)
  if padded_title then
    cfg.title = padded_title
    cfg.title_pos = "left"
  end
  local padded_footer = pad_label(footer)
  if padded_footer then
    cfg.footer = padded_footer
    cfg.footer_pos = "right"
  end
  return cfg
end

function M.new(opts)
  opts = opts or {}

  local left_win = nil
  local right_win = nil
  local left_placeholder_buf = nil
  local right_buf = nil
  local prev_win = nil
  local aug = nil
  local closing = false
  local current_geom = nil
  local left_chrome = { title = "Cadence", footer = "" }
  local right_chrome = { title = "Details", footer = "" }

  local ws = {}

  function ws:is_open()
    return left_win ~= nil
      and right_win ~= nil
      and vim.api.nvim_win_is_valid(left_win)
      and vim.api.nvim_win_is_valid(right_win)
  end

  function ws:left_win()
    return left_win
  end

  function ws:right_win()
    return right_win
  end

  function ws:right_buf()
    return right_buf
  end

  function ws:geometry()
    return current_geom
  end

  function ws:open(open_opts)
    open_opts = open_opts or {}
    if self:is_open() then
      self:focus_left()
      return true
    end

    prev_win = vim.api.nvim_get_current_win()
    left_chrome.title = open_opts.left_title or "Cadence"
    left_chrome.footer = open_opts.left_footer or ""
    right_chrome.title = open_opts.right_title or "Details"
    right_chrome.footer = open_opts.right_footer or ""

    current_geom = compute_geometry()
    left_placeholder_buf = create_scratch_buf(false)
    right_buf = create_scratch_buf(false)

    right_win = vim.api.nvim_open_win(
      right_buf,
      false,
      build_win_config(current_geom.right, right_chrome.title, right_chrome.footer, true)
    )
    configure_pane_options(right_win, {
      number = false,
      relativenumber = false,
      cursorline = false,
      wrap = true,
      linebreak = true,
    })

    left_win = vim.api.nvim_open_win(
      left_placeholder_buf,
      true,
      build_win_config(current_geom.left, left_chrome.title, left_chrome.footer, true)
    )
    configure_pane_options(left_win, {
      number = true,
      relativenumber = true,
      cursorline = true,
      wrap = false,
    })

    instance_counter = instance_counter + 1
    aug = vim.api.nvim_create_augroup("CadenceWorkspace_" .. tostring(instance_counter), { clear = true })

    vim.api.nvim_create_autocmd("VimResized", {
      group = aug,
      callback = function()
        if ws:is_open() then
          ws:relayout()
        end
      end,
    })

    vim.api.nvim_create_autocmd("WinClosed", {
      group = aug,
      callback = function(ev)
        if closing then
          return
        end
        local closed_id = tonumber(ev.match)
        if closed_id == left_win or closed_id == right_win then
          ws:close()
        end
      end,
    })

    return true
  end

  function ws:relayout()
    if not self:is_open() then
      return
    end
    current_geom = compute_geometry()
    pcall(
      vim.api.nvim_win_set_config,
      left_win,
      build_win_config(current_geom.left, left_chrome.title, left_chrome.footer, true)
    )
    pcall(
      vim.api.nvim_win_set_config,
      right_win,
      build_win_config(current_geom.right, right_chrome.title, right_chrome.footer, true)
    )
  end

  function ws:set_left_chrome(title, footer)
    if title ~= nil then
      left_chrome.title = title
    end
    if footer ~= nil then
      left_chrome.footer = footer
    end
    if left_win and vim.api.nvim_win_is_valid(left_win) and current_geom then
      pcall(
        vim.api.nvim_win_set_config,
        left_win,
        build_win_config(current_geom.left, left_chrome.title, left_chrome.footer, true)
      )
    end
  end

  function ws:set_right_chrome(title, footer)
    if title ~= nil then
      right_chrome.title = title
    end
    if footer ~= nil then
      right_chrome.footer = footer
    end
    if right_win and vim.api.nvim_win_is_valid(right_win) and current_geom then
      pcall(
        vim.api.nvim_win_set_config,
        right_win,
        build_win_config(current_geom.right, right_chrome.title, right_chrome.footer, true)
      )
    end
  end

  function ws:set_left_buf(buf, pane_opts)
    pane_opts = pane_opts or {}
    if not left_win or not vim.api.nvim_win_is_valid(left_win) then
      return
    end
    if buf and vim.api.nvim_buf_is_valid(buf) and vim.api.nvim_win_get_buf(left_win) ~= buf then
      vim.api.nvim_win_set_buf(left_win, buf)
    end
    configure_pane_options(left_win, {
      number = pane_opts.number,
      relativenumber = pane_opts.relativenumber,
      cursorline = pane_opts.cursorline,
      wrap = pane_opts.wrap,
    })
    if pane_opts.title ~= nil or pane_opts.footer ~= nil then
      self:set_left_chrome(pane_opts.title, pane_opts.footer)
    end
  end

  function ws:set_right_content(lines, highlights, chrome_opts)
    chrome_opts = chrome_opts or {}
    if not right_buf or not vim.api.nvim_buf_is_valid(right_buf) then
      return
    end

    vim.api.nvim_set_option_value("modifiable", true, { buf = right_buf })
    vim.api.nvim_buf_set_lines(right_buf, 0, -1, false, lines or { "" })
    vim.api.nvim_buf_clear_namespace(right_buf, right_hl_ns, 0, -1)

    for _, hl in ipairs(highlights or {}) do
      local line_idx = hl.line
      local text = lines and lines[line_idx + 1] or ""
      if line_idx ~= nil and line_idx >= 0 and lines and line_idx < #lines then
        local start_col = hl.start_col or 0
        local end_col = hl.end_col or #text
        pcall(vim.api.nvim_buf_set_extmark, right_buf, right_hl_ns, line_idx, start_col, {
          end_col = math.min(end_col, #text),
          hl_group = hl.hl_group,
        })
      end
    end

    vim.api.nvim_set_option_value("modifiable", false, { buf = right_buf })

    if chrome_opts.title ~= nil or chrome_opts.footer ~= nil then
      self:set_right_chrome(chrome_opts.title, chrome_opts.footer)
    end
    if right_win and vim.api.nvim_win_is_valid(right_win) then
      pcall(vim.api.nvim_win_set_cursor, right_win, { 1, 0 })
    end
  end

  function ws:focus_left()
    if left_win and vim.api.nvim_win_is_valid(left_win) then
      vim.api.nvim_set_current_win(left_win)
    end
  end

  function ws:close()
    if closing then
      return
    end
    closing = true

    if aug ~= nil then
      pcall(vim.api.nvim_del_augroup_by_id, aug)
      aug = nil
    end

    local lw = left_win
    local rw = right_win
    local lbuf = left_placeholder_buf
    local rbuf = right_buf
    local restore_win = prev_win

    left_win = nil
    right_win = nil
    left_placeholder_buf = nil
    right_buf = nil
    prev_win = nil
    current_geom = nil

    if lw and vim.api.nvim_win_is_valid(lw) then
      pcall(vim.api.nvim_win_close, lw, true)
    end
    if rw and vim.api.nvim_win_is_valid(rw) then
      pcall(vim.api.nvim_win_close, rw, true)
    end
    if lbuf and vim.api.nvim_buf_is_valid(lbuf) then
      pcall(vim.api.nvim_buf_delete, lbuf, { force = true })
    end
    if rbuf and vim.api.nvim_buf_is_valid(rbuf) then
      pcall(vim.api.nvim_buf_delete, rbuf, { force = true })
    end

    if restore_win and vim.api.nvim_win_is_valid(restore_win) then
      pcall(vim.api.nvim_set_current_win, restore_win)
    end

    closing = false

    if opts.on_close then
      opts.on_close()
    end
  end

  return ws
end

return M
