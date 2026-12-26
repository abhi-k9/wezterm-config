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

local function check_badges()
  local callback = assert(callbacks['update-status'], 'missing status callback')
  local status, active_table
  local config_reads, status_writes, right_writes = 0, 0, 0
  -- Count palette lookups separately from writes to the tab bar. An idle
  -- window must keep polling even when it can reuse the formatted colors.
  local palette = { tab_bar = { active_tab = {
    fg_color = '#181926', bg_color = '#c6a0f6',
  } } }
  local window = {
    window_id = function() return 1 end,
    active_key_table = function() return active_table end,
    effective_config = function()
      config_reads = config_reads + 1
      return { resolved_palette = palette }
    end,
    set_right_status = function() right_writes = right_writes + 1 end,
    set_left_status = function(_, value)
      status_writes = status_writes + 1
      status = value
    end,
  }
  callback(window)
  assert(status and status:find('APP'), 'APP badge missing on a fresh window')
  for _ = 1, 500 do callback(window) end
  assert(config_reads == 1, 'idle polls must reuse the effective palette')
  -- This call is also WezTerm 20240203's status-poll heartbeat. Deduplicating
  -- it in Lua stalls idle polling and can leave an expired prefix badge stuck.
  assert(status_writes == 501, 'idle polls must preserve the status heartbeat')
  assert(right_writes == 1, 'idle polls must not rewrite the right status')
  active_table = 'wezterm'
  callback(window)
  assert(status:find('WEZ'), 'WEZ badge missing')
  -- wezterm.format encodes #c6a0f6 as decimal RGB in the status string.
  assert(status:find('198:160:246', 1, true), 'effective palette not used')
  active_table = 'wezterm_commands'
  callback(window)
  assert(status:find('CMD'), 'pending command badge missing')
  for name, label in pairs { copy_mode = 'COPY', search_mode = 'FIND' } do
    active_table = name
    callback(window)
    assert(status:find(label), 'missing overlay label ' .. label)
  end
  assert(config_reads == 1, 'mode changes must reuse the formatted palette')
  active_table = 'wezterm'
  palette = { foreground = '#f5a97f', background = '#24273a' }
  assert(callbacks['window-config-reloaded'], 'missing cache invalidation callback')(window)
  assert(config_reads == 2, 'config/override reload must refresh the palette')
  assert(status:find('245:169:127', 1, true), 'theme without tab colors must use terminal palette')
  active_table = nil
  callback(window)
  assert(status:find('APP') and not status:find('WEZ'), 'APP badge must replace WEZ')
  local second_status
  callback({window_id=function() return 2 end,
            active_key_table=function() return 'wezterm' end,
            effective_config=function()
              return {resolved_palette={foreground='#a6da95', background='#181926'}}
            end,
            set_right_status=function() end,
            set_left_status=function(_, value) second_status=value end})
  assert(second_status:find('WEZ') and second_status:find('166:218:149', 1, true),
    'window palettes and modes must be independent')
  callback(window)
  assert(config_reads == 2 and status:find('APP'), 'another window must not invalidate this cache')
  -- A config event can arrive while a previous GUI palette read is pending.
  -- Simulate that interleaving: the older read must not repaint stale colors.
  local race_window, race_status, reloaded
  race_window = {
    window_id=function() return 3 end,
    active_key_table=function() return nil end,
    effective_config=function()
      local foreground = reloaded and '#00ff00' or '#ff0000'
      if not reloaded then
        reloaded = true
        callbacks['window-config-reloaded'](race_window)
      end
      return {resolved_palette={foreground=foreground, background='#181926'}}
    end,
    set_right_status=function() end,
    set_left_status=function(_, value) race_status=value end,
  }
  callback(race_window)
  assert(race_status:find('0:255:0', 1, true), 'stale palette read overwrote reloaded colors')
  callback(race_window)
  assert(race_status:find('0:255:0', 1, true), 'reloaded colors must remain cached')

  -- The first window remains cached until the 65th distinct window takes
  -- its slot. On return it must pick up a fresh palette and keep polling.
  local function visit(id)
    callback {
      window_id = function() return id end,
      active_key_table = function() return nil end,
      effective_config = function() return { resolved_palette = {} } end,
      set_right_status = function() end,
      set_left_status = function() end,
    }
  end
  for id = 4, 64 do visit(id) end
  callback(window)
  assert(config_reads == 2, 'evicted a window before the cache filled')
  visit(65)
  palette = { foreground = '#010203', background = '#24273a' }
  callback(window)
  assert(config_reads == 3 and status:find('1:2:3', 1, true), 'evicted badge must rebuild')
  callback(window)
  assert(config_reads == 3, 'rebuilt badge must be cached')
  visit(-1) -- A final status event may arrive after the mux window closed.
end

local function check_layout()
  local left, right, active
  local window = {
    window_id = function() return 42 end,
    active_key_table = function() return active end,
    effective_config = function() return { resolved_palette = {}, default_workspace = 'home' } end,
    set_left_status = function(_, value) left = value end,
    set_right_status = function(_, value) right = value end,
  }
  local update = callbacks['update-status']
  local pane = { title = 'nvim', is_zoomed = true, current_working_dir = w.url.parse 'file:///src/api' }
  local tab = { window_id = 42, tab_id = 5, tab_index = 0, active_pane = pane, tab_title = '' }
  local effective = { show_tab_index_in_tab_bar = true, enable_tab_bar = true }
  local function title()
    return callbacks['format-window-title'](tab, pane, mux:tabs(), {}, effective)
  end
  local function label()
    local visible = { enable_tab_bar = true, show_tab_index_in_tab_bar = effective.show_tab_index_in_tab_bar }
    return callbacks['format-tab-title'](tab, mux:tabs(), {}, visible, false, 24)
  end

  workspace, tab_count = 'home', 2
  update(window)
  assert(left:find('APP') and right == '' and title() == nil, 'default workspace should be quiet')
  assert(label() == ' 1: api · nvim ', 'first direct tab label')
  effective.enable_tab_bar = false
  assert(title() == '[APP] [Z] [1/2] nvim', 'hidden bar must preserve zoom and position')
  active = 'wezterm'
  workspace = 'project'
  update(window)
  assert(right == ' [project] ' and title():find('[WEZ]', 1, true), 'missing workspace or mode')
  local read_palette = window.effective_config
  window.effective_config = function()
    assert(title():find('[WEZ]', 1, true), 'title flickered to APP during override')
    return read_palette()
  end
  callbacks['window-config-reloaded'](window)
  window.effective_config = read_palette
  active = 'wezterm_commands'
  update(window)
  assert(title():find('[CMD]', 1, true) and label():find('0: api', 1, true))
  assert(right:find('Launcher') and right:find('Palette') and not right:find(workspace))
  columns = 58
  update(window)
  assert(right:find('Palette') and not right:find('Launcher'), 'compact command hints')
  columns, tab_count = 48, 4
  title() -- WezTerm supplies a fresh tab snapshot before the status callback.
  update(window)
  assert(right == '' and left:find('CMD'), 'crowded bar must keep the mode')
  assert(w.column_width(label()) <= 9, 'tabs must fit beside the badge')
  active, tab_count = nil, 2
  title()
  columns = 120
  workspace = string.rep('界', 30) .. '\27[31m'
  update(window)
  assert(w.column_width(right) <= 24 and right:find('…') and not right:find('\27'))
  assert(label():find('1: api') and title():find('[APP]', 1, true), 'prefix did not clear')
  effective.show_tab_index_in_tab_bar = false
  assert(not label():find('1:'), 'local index preference ignored')
  tab.tab_title = 'Build logs'
  assert(title() == '[APP] [Z] [1/2] Build logs', 'manual title lost')
  effective.enable_tab_bar, effective.hide_tab_bar_if_only_one_tab = true, true
  assert(callbacks['format-window-title'](tab, pane, {tab}, {}, effective):find('[APP]', 1, true))
  assert(title() == nil, 'native title should return with visible tabs')
end

local function fixture()
  local view = {
    left_writes = 0, right_writes = 0,
    effective = { enable_tab_bar = true, show_tab_index_in_tab_bar = true, resolved_palette = {} },
  }
  local window = {
    window_id = function() return 7 end,
    active_key_table = function() return view.active end,
    effective_config = function() return view.effective end,
    set_left_status = function(_, value)
      view.left, view.left_writes = value, view.left_writes + 1
    end,
    set_right_status = function(_, value)
      view.right, view.right_writes = value, view.right_writes + 1
    end,
  }
  local pane = { pane_id = 1, title = 'nvim', current_working_dir = w.url.parse 'file:///src/api' }
  local tab = { tab_id = 1, window_id = 7, tab_index = 0, active_pane = pane, tab_title = '' }
  view.tab, view.pane, view.tabs = tab, pane, { tab }
  function view.poll() callbacks['update-status'](window) end
  function view.reload() callbacks['window-config-reloaded'](window) end
  function view.title()
    return callbacks['format-window-title'](tab, pane, view.tabs, {}, view.effective)
  end
  function view.label(width)
    return callbacks['format-tab-title'](tab, view.tabs, {}, view.effective, false, width or 24)
  end
  return view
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
    tab_count = count
    view.tabs = mux:tabs()
    view.title()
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
  layout = check_layout,
  idle = check_idle,
  titles = check_titles,
  transitions = check_transitions,
  custom = check_custom,
}
