-- Each scenario runs once in a fresh WezTerm process. Count observable work
-- instead of asserting wall-clock timings on different developer machines.
local w, callbacks = ...

-- show-keys has no mux. Use the same window IDs as the GUI stand-ins,
-- with a controllable set of tabs and a mutable width for resize checks.
local lists, lookups = 0, 0
local columns, workspace, tab_count = 120, 'default', 1
local mux = {
  get_workspace = function() return workspace end,
  active_tab = function()
    return { get_size = function() return { cols = columns } end }
  end,
  tabs = function()
    lists = lists + 1
    local tabs = {}
    for i = 1, tab_count do tabs[i] = {} end
    return tabs
  end,
}
w.mux.get_window = function(id)
  lookups = lookups + 1
  if id == -1 then error('closed window') end
  return mux
end

local function fixture(id)
  id = id or 7
  local view = {
    config_reads = 0, left_writes = 0, right_writes = 0,
    effective = { enable_tab_bar = true, show_tab_index_in_tab_bar = true, resolved_palette = {} },
  }
  local window = {
    window_id = function() return id end,
    active_key_table = function() return view.active end,
    effective_config = function()
      view.config_reads = view.config_reads + 1
      local effective = view.effective
      if view.on_config_read then view.on_config_read() end
      return effective
    end,
    set_left_status = function(_, value)
      view.left, view.left_writes = value, view.left_writes + 1
    end,
    set_right_status = function(_, value)
      view.right, view.right_writes = value, view.right_writes + 1
    end,
  }
  local pane = { pane_id = 1, title = 'nvim', current_working_dir = w.url.parse 'file:///src/api' }
  local tab = { tab_id = 1, window_id = id, tab_index = 0, active_pane = pane, tab_title = '' }
  view.tab, view.pane, view.tabs = tab, pane, { tab }
  function view.poll() callbacks['update-status'](window) end
  function view.reload() callbacks['window-config-reloaded'](window) end
  function view.title()
    return callbacks['format-window-title'](tab, pane, view.tabs, {}, view.effective)
  end
  function view.label(width)
    return callbacks['format-tab-title'](tab, view.tabs, {}, view.effective, false, width or 24)
  end
  function view.set_tabs(count)
    tab_count = count
    view.tabs = mux:tabs()
    return view.title() -- Supply the snapshot before the next poll.
  end
  return view
end

local function check_badges()
  local view = fixture(1)
  view.effective.resolved_palette = { tab_bar = { active_tab = {
    fg_color = '#181926', bg_color = '#c6a0f6',
  } } }
  view.poll()
  assert(view.left:find('APP'), 'APP badge missing on a fresh window')
  for _ = 1, 500 do view.poll() end
  assert(view.config_reads == 1, 'idle polls must reuse the effective palette')
  assert(view.left_writes == 501, 'idle polls must preserve the status heartbeat')
  assert(view.right_writes == 1, 'idle polls must not rewrite the right status')

  view.active = 'wezterm'
  view.poll()
  assert(view.left:find('WEZ') and view.left:find('198:160:246', 1, true), 'effective WEZ palette')
  for name, label in pairs { wezterm_commands = 'CMD', copy_mode = 'COPY', search_mode = 'FIND' } do
    view.active = name
    view.poll()
    assert(view.left:find(label), 'missing mode ' .. label)
  end
  assert(view.config_reads == 1, 'mode changes must reuse the formatted palette')
  view.active = 'wezterm'
  view.effective.resolved_palette = { foreground = '#f5a97f', background = '#24273a' }
  view.reload()
  assert(view.config_reads == 2 and view.left:find('245:169:127', 1, true), 'reload terminal palette')
  view.active = nil
  view.poll()
  assert(view.left:find('APP') and not view.left:find('WEZ'), 'APP badge must replace WEZ')

  local second = fixture(2)
  second.active = 'wezterm'
  second.effective.resolved_palette = { foreground = '#a6da95', background = '#181926' }
  second.poll()
  assert(second.left:find('WEZ') and second.left:find('166:218:149', 1, true), 'independent palettes')
  view.poll()
  assert(view.config_reads == 2 and view.left:find('APP'), 'another window invalidated the cache')

  -- The oldest entry should survive 64 windows, then rebuild on demand.
  for id = 3, 64 do fixture(id).poll() end
  view.poll()
  assert(view.config_reads == 2, 'evicted a window before the cache filled')
  fixture(65).poll()
  view.effective.resolved_palette = { foreground = '#010203', background = '#24273a' }
  view.poll()
  assert(view.config_reads == 3 and view.left:find('1:2:3', 1, true), 'evicted badge must rebuild')
  view.poll()
  assert(view.config_reads == 3, 'rebuilt badge must be cached')
  fixture(-1).poll() -- A final event may arrive after the mux window closed.
end

local function check_reload()
  -- Deliver a newer override while the original GUI palette read is pending.
  local view = fixture()
  view.effective.resolved_palette = { foreground = '#ff0000' }
  view.on_config_read = function()
    view.on_config_read = nil
    view.effective = { resolved_palette = { foreground = '#00ff00' } }
    view.reload()
  end
  view.poll()
  assert(view.left:find('0:255:0', 1, true), 'stale palette overwrote reloaded colors')
  assert(view.left_writes == 1, 'stale poll published after reload')
  view.poll()
  assert(view.config_reads == 2 and view.left:find('0:255:0', 1, true), 'new palette was not cached')
end

local function check_layout()
  local view = fixture()
  local effective = view.effective
  view.pane.is_zoomed = true
  effective.default_workspace = 'home'
  workspace = 'home'
  view.set_tabs(2)
  view.poll()
  assert(view.left:find('APP') and view.right == '' and view.title() == nil, 'default workspace')
  assert(view.label() == ' 1: api · nvim ', 'first direct tab label')

  view.active, workspace = 'wezterm', 'project'
  view.poll()
  assert(view.right == ' [project] ')
  effective.enable_tab_bar = false
  view.on_config_read = function()
    assert(view.title() == '[WEZ] [Z] [1/2] nvim', 'mode, zoom or position lost during override')
  end
  view.reload()
  view.on_config_read = nil
  assert(view.right == '', 'hidden bar should clear the workspace')
  view.active = 'wezterm_commands'
  view.poll()
  assert(view.title():find('[CMD]', 1, true))
  effective.enable_tab_bar = true
  view.reload()
  assert(view.label():find('0: api', 1, true))
  assert(view.right:find('Launcher') and view.right:find('Palette') and not view.right:find(workspace))
  columns = 58
  view.poll()
  assert(view.right:find('Palette') and not view.right:find('Launcher'), 'compact command hints')
  columns = 48
  view.set_tabs(4)
  view.poll()
  assert(view.right == '' and view.left:find('CMD'), 'crowded bar must keep the mode')
  assert(w.column_width(view.label()) == 9, 'round the 38 available cells down across four tabs')
  assert(view.label(3) == '0: ', 'honor a smaller width supplied by WezTerm')

  view.active, columns = nil, 120
  view.set_tabs(2)
  workspace = string.rep('界', 30) .. '\27[31m'
  view.poll()
  assert(w.column_width(view.right) <= 24 and view.right:find('…') and not view.right:find('\27'))
  assert(view.label():find('1: api') and view.left:find('APP'), 'prefix did not clear')
  effective.show_tab_index_in_tab_bar = false
  assert(not view.label():find('1:'), 'local index preference ignored')
  view.tab.tab_title = 'Build logs'
  effective.enable_tab_bar = false
  assert(view.title() == '[APP] [Z] [1/2] Build logs', 'manual title lost')
end

local function check_auto_hide()
  local view = fixture()
  workspace = 'project'
  view.effective.hide_tab_bar_if_only_one_tab = true
  view.poll() -- Cold start before the first native title.
  assert(view.right == '' and lists == 1, 'cold start should respect auto-hide')
  view.set_tabs(2)
  view.poll()
  assert(view.title() == nil and view.right == ' [project] ')
  assert(view.set_tabs(1) == '[APP] nvim')
  local reads = lookups
  view.poll()
  assert(view.right == '' and view.label() == '' and lookups == reads)
  assert(view.set_tabs(2) == nil)
  view.poll()
  assert(view.right == ' [project] ' and view.label() == ' 1: api · nvim ', 'stale auto-hide layout')
end

local function check_idle()
  local view = fixture()
  workspace = 'project'
  view.poll()
  local width, measures = w.column_width, 0
  w.column_width = function(value)
    measures = measures + 1
    return width(value)
  end
  for _, count in ipairs { 1, 10, 50, 100 } do
    view.set_tabs(count)
    view.poll()
    local scans, writes, widths = lists, view.right_writes, measures
    for _ = 1, 100 do view.poll() end
    assert(lists == scans and measures == widths, 'idle poll repeated layout work')
    assert(view.right_writes == writes, 'unchanged workspace was republished')
    assert((view.right == '') == (count > 1), 'workspace did not follow available width')
  end
  assert(view.left_writes == 405)
  view.effective.enable_tab_bar = false
  view.reload()
  local reads = lookups
  for _ = 1, 100 do view.poll() end
  assert(lookups == reads, 'hidden bar read mux layout')
  assert(view.left_writes == 506 and view.right == '')
end

local function check_titles()
  local view = fixture()
  view.poll()
  local width, measures, directories = w.column_width, 0, 0
  w.column_width = function(value)
    measures = measures + 1
    return width(value)
  end
  local cwd = view.pane.current_working_dir
  view.pane.current_working_dir = nil
  setmetatable(view.pane, { __index = function(_, field)
    if field == 'current_working_dir' then
      directories = directories + 1
      return cwd
    end
  end })
  view.effective.enable_tab_bar = false
  assert(view.label() == '')
  view.effective.enable_tab_bar, view.effective.hide_tab_bar_if_only_one_tab = true, true
  assert(view.label() == '')
  view.effective.hide_tab_bar_if_only_one_tab = false
  assert(view.label(1) == '1')
  assert(directories == 0 and measures == 0, 'invisible text should skip directory and width reads')

  local original = view.label()
  assert(original == ' 1: api · nvim ')
  for _ = 1, 100 do
    assert(view.label(8) == ' 1: api ' and view.label() == original, 'clipping polluted cached name')
  end
  assert(measures == 1, 'unchanged names should be measured once')
  cwd = w.url.parse 'file:///src/web'
  assert(view.label() == ' 1: web · nvim ')
  view.pane.title = 'bash'
  assert(view.label() == ' 1: web · bash ')
  view.pane.pane_id = 2
  assert(view.label() == ' 1: web · bash ' and measures == 4, 'pane change should invalidate')
  local reads = directories
  view.tab.tab_title = 'Manual'
  assert(view.label() == ' 1: Manual ' and directories == reads)
  view.tab.tab_title = ''
  assert(view.label() == ' 1: web · bash ')
  view.reload()
  local before = measures
  view.label()
  assert(measures == before + 1, 'reload did not invalidate names')

  view.tab.tab_title = string.rep('界😊é', 100)
  for size = 1, 24 do
    local text = view.label(size)
    assert(utf8.len(text) and width(text) <= size, 'invalid or oversized Unicode title')
  end
  -- Fill the other 255 slots, then force eviction of the original tab.
  for id = 2, 256 do
    view.tab.tab_id = id
    view.label()
  end
  before = measures
  view.tab.tab_id = 1
  view.label()
  assert(measures == before)
  view.tab.tab_id = 257
  view.label()
  view.tab.tab_id = 1
  view.label()
  assert(measures == before + 2, 'evicted tab should rebuild its name')
  view.tab.tab_title = string.rep('a', 4097)
  before = measures
  view.label()
  view.label()
  assert(measures == before + 2, 'oversized input must bypass the cache')
end

local function check_transitions()
  local view = fixture()
  workspace = 'build'
  for i = 1, 40 do
    columns = i % 2 == 0 and 36 or 120
    view.active = 'wezterm_commands'
    view.poll()
    assert(view.left:find('CMD') and view.label():find('0:'))
    assert((view.right == '') == (columns == 36))
    view.active = 'wezterm'
    view.poll()
    assert(view.left:find('WEZ') and view.label():find('1:'))
    assert(view.right == ' [build] ')
  end
  view.effective.enable_tab_bar = false
  view.reload()
  assert(view.right == '' and view.title() == '[WEZ] nvim')
  view.active = 'search_mode'
  view.poll()
  assert(view.title() == '[FIND] nvim')
  view.active = nil
  view.effective.enable_tab_bar = true
  view.reload()
  assert(view.left:find('APP') and view.title() == nil and view.right == ' [build] ')
end

local function check_custom()
  local view = fixture()
  workspace = 'test'
  view.poll()
  assert(view.title() == 'Custom nvim' and view.label(8) == 'Tab 1')
  assert(view.right == 'APP test')
  view.active = 'wezterm'
  view.poll()
  assert(view.right == 'WEZ test')
  columns = 25
  view.poll()
  assert(view.right == 'WEZ', 'private text exceeded available space')
end

local function check_hints()
  local view = fixture()
  view.active = 'wezterm_commands'
  view.poll()
  assert(view.right:find('a Tab', 1, true) and view.right:find('p Launcher', 1, true))
  -- Both sides of the exact-fit boundary must follow the displayed width.
  local full = view.right
  columns = 6 + 4 + 12 + w.column_width(full)
  view.poll()
  assert(view.right == full)
  columns = columns - 1
  view.poll()
  assert(view.right ~= full and view.right:find('a Tab', 1, true))
end

return {
  hints = check_hints,
  badges = check_badges,
  reload = check_reload,
  auto_hide = check_auto_hide,
  layout = check_layout,
  idle = check_idle,
  titles = check_titles,
  transitions = check_transitions,
  custom = check_custom,
}
