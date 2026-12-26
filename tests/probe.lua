local w = require 'wezterm'
-- Select the OS branch and the private profile directory independently of
-- the machine running Python. Keep WezTerm's own action and config builders.
local source = w.config_dir .. '/../.wezterm.lua'
w.target_triple = assert(os.getenv('WEZTERM_TEST_TRIPLE'))
w.config_dir = assert(os.getenv('WEZTERM_TEST_DIR'))
local scenario = os.getenv('WEZTERM_TEST_SCENARIO')
local callbacks, watched = {}, {}
-- Capture registrations so the probe can deliver GUI events in a known order.
w.on = function(name, callback) callbacks[name] = callback end
w.add_to_config_reload_watch_list = function(value) watched[#watched + 1] = value end

-- Preserve WezTerm's event allocation and capture each handler by its real ID.
local action_callback = w.action_callback
local registrations = 0
w.action_callback = function(handler)
  local action = action_callback(handler)
  callbacks[action.EmitEvent] = handler
  registrations = registrations + 1
  return action
end

local original_open = io.open
if scenario == 'read_failure' then
  io.open = function(name, mode)
    if name == w.config_dir .. '/wezterm.local.lua' then
      return nil, 'permission denied', 13
    end
    return original_open(name, mode)
  end
end
local ok, config = pcall(dofile, source)
io.open = original_open

-- show-keys has no mux. Use the same window IDs as the GUI stand-ins,
-- with a controllable set of tabs and a mutable width for resize checks.
local columns, workspace, tab_count = 120, 'default', 1
local mux = {
  get_workspace = function() return workspace end,
  active_tab = function()
    return { get_size = function() return { cols = columns } end }
  end,
  tabs = function()
    local tabs = {}
    for i = 1, tab_count do tabs[i] = {} end
    return tabs
  end,
}
w.mux.get_window = function(id)
  if id == -1 then error('closed window') end
  return mux
end

local function check_badges()
  local callback = assert(callbacks['update-status'], 'missing status callback')
  local status, active_table
  local config_reads, status_writes = 0, 0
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
    set_right_status = function() end,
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
  local tab = { window_id = 42, tab_index = 0, active_pane = pane, tab_title = '' }
  local effective = { show_tab_index_in_tab_bar = true, enable_tab_bar = true }
  local function title()
    return callbacks['format-window-title'](tab, pane, { tab, {} }, {}, effective)
  end
  local function label()
    return callbacks['format-tab-title'](tab, mux:tabs(), {}, effective, false, 24)
  end

  workspace = 'home'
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
  columns = 48
  update(window)
  assert(right:find('Palette') and not right:find('Launcher'), 'compact command hints')
  tab_count = 4
  update(window)
  assert(right == '' and left:find('CMD'), 'crowded bar must keep the mode')
  assert(w.column_width(label()) <= 9, 'tabs must fit beside the badge')
  active, tab_count = nil, 1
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

local function check_selector()
  local tabs, selected, selector = {}, {}, nil
  local window = {
    mux_window = function() return { tabs = function() return tabs end } end,
    perform_action = function(_, action) selector = action.InputSelector end,
  }
  local function add(id, manual, title, cwd, expected)
    local pane = {
      title = title, current_working_dir = cwd,
      get_title = function() return title end,
      get_current_working_dir = function() return cwd end,
    }
    local tab = {
      tab_id = function() return id end,
      get_title = function() return manual end,
      active_pane = function() return pane end,
      activate = function() table.insert(selected, id) end,
    }
    local info = { tab_title = manual, tab_index = #tabs, active_pane = pane, window_id = 1 }
    local label = callbacks['format-tab-title'](info, {}, {}, {}, false, 80)
    assert(label == ' ' .. expected .. ' ', 'tab name: ' .. label)
    tab.expected = (#tabs + 1) .. ': ' .. expected
    table.insert(tabs, tab)
  end
  add(7, '', 'nvim', w.url.parse 'file:///home/user/my%20api/', 'my api · nvim')
  add(22, '', 'nvim', {scheme='file', file_path='C:\\src\\web\\'}, 'web · nvim')
  add(35, 'Manual', 'bash', {scheme='file', file_path='/ignore'}, 'Manual')
  add(36, '', 'shell', nil, 'shell')
  add(41, '', 'bash', w.url.parse 'file:///home/sh', 'sh · bash')
  add(37, '', 'shell', w.url.parse 'https://example.org/private', 'shell')
  add(38, '', 'shell', w.url.parse 'file:///', 'shell')
  add(39, '', 'src - nvim', w.url.parse 'file:///home/src', 'src - nvim')
  add(40, '', 'bash', {scheme='file', file_path='/src/x\27[0m'}, 'x [0m · bash')

  callbacks['switch-tab-by-name'](window, {})
  assert(selector.fuzzy and #selector.choices == #tabs)
  for i, item in ipairs(selector.choices) do
    assert(item.label == tabs[i].expected and item.id == tostring(tabs[i]:tab_id()))
  end
  local choose = assert(callbacks[selector.action.EmitEvent])
  choose(window, {}, nil)
  table.remove(tabs, 1)
  choose(window, {}, '7') -- Already closed
  choose(window, {}, '22') -- Moved from second to first
  assert(#selected == 1 and selected[1] == 22, 'selection must follow tab ID')
end

local function check_help()
  local palette = {}
  for _, entry in ipairs(callbacks['augment-command-palette']()) do
    palette[entry.brief] = entry.action
  end
  assert(palette['Toggle bottom tab bar'].EmitEvent == 'toggle-tab-bar')
  local show = callbacks[palette['Show WEZ shortcuts'].EmitEvent]
  local selector
  show({perform_action = function(_, action) selector = action.InputSelector end}, {})
  local labels = {}
  for _, row in ipairs(selector.choices) do table.insert(labels, row.label) end
  local text = table.concat(labels, '\n')
  for _, key in ipairs { 'CTRL+SHIFT+F11', 'CTRL+SHIFT+G', 'CTRL+ALT+Space', 'Shift+Tab' } do
    assert(text:find(key, 1, true), 'missing shortcut ' .. key)
  end
  assert(selector.fuzzy)
  callbacks[selector.action.EmitEvent]({}, {}, nil, labels[1]) -- Help entries never run actions.
end

local function toggle_actions()
  local active_table
  local window = { active_key_table = function() return active_table end }
  local actions = {}
  -- Record the requested actions. The probe controls active_table itself
  -- because show-keys has no GUI window to apply the actions to.
  window.perform_action = function(_, action) actions[#actions + 1] = action end
  local toggle = assert(callbacks['toggle-input-mode'])
  toggle(window, {})
  active_table = 'wezterm'
  toggle(window, {})
  active_table = 'wezterm_commands'
  toggle(window, {})
  -- A second window has independent table state and enters WEZ, rather than
  -- inheriting the first window's input mode through a global flag.
  toggle({active_key_table=function() return nil end,
          perform_action=window.perform_action}, {})
  return actions
end

local function check_tab_bar()
  local toggle = assert(callbacks['toggle-tab-bar'], 'missing tab bar handler')
  local pane = {}
  local function new_window(overrides, clears_stack)
    local active = 'wezterm'
    return {
      get_config_overrides = function() return overrides end,
      effective_config = function()
        local enabled = overrides and overrides.enable_tab_bar
        if enabled == nil then enabled = config.enable_tab_bar end
        return { enable_tab_bar = enabled }
      end,
      set_config_overrides = function(_, value)
        overrides = value
        -- The minimum supported release clears the stack on an override.
        if clears_stack then active = nil end
      end,
      active_key_table = function() return active end,
      perform_action = function(_, action, target)
        assert(not active and target == pane, 'unexpected key table activation')
        local entry = action.ActivateKeyTable
        assert(entry.name == 'wezterm' and not entry.one_shot, 'expected persistent WEZ')
        active = entry.name
      end,
    }
  end

  local first = new_window(nil, true)
  local second = new_window({ enable_tab_bar = false, font_size = 17 }, false)
  local initial = config.enable_tab_bar
  toggle(first, pane)
  assert(first:effective_config().enable_tab_bar == (not initial), 'first toggle had no effect')
  assert(first:active_key_table() == 'wezterm', 'lost WEZ after applying overrides')
  toggle(second, pane)
  assert(second:effective_config().enable_tab_bar, 'ignored existing hidden override')
  assert(second:get_config_overrides().font_size == 17, 'lost unrelated override')
  assert(first:effective_config().enable_tab_bar == (not initial), 'changed another window')
  toggle(first, pane)
  assert(first:effective_config().enable_tab_bar == initial, 'second toggle must restore bar state')
  assert(first:active_key_table() == 'wezterm', 'lost WEZ on second toggle')
  assert(config.enable_tab_bar == initial, 'changed the default for new windows')
end

local function check_rename()
  local palette = assert(callbacks['augment-command-palette'])
  local initial_count = registrations
  local function rename_event()
    for _, entry in ipairs(palette()) do
      if entry.brief == 'Rename tab' then
        return entry.action.PromptInputLine.action.EmitEvent
      end
    end
    error('missing Rename tab action')
  end
  local event = rename_event()
  for _ = 1, 100 do
    assert(rename_event() == event, 'rename event ID changed between palette openings')
  end
  assert(registrations == initial_count, 'opening the palette registered new callbacks')
  local rename = assert(callbacks[event], 'missing rename handler')
  local titles = {}
  local tab = { set_title = function(_, title) table.insert(titles, title) end }
  -- The prompt belongs to the pane that opened it. Focus can move or the
  -- original tab can close before the asynchronous callback runs.
  local pane = { tab = function() return tab end }
  local window = { active_tab = function() error('renamed the focused tab') end }
  rename(window, pane, 'Build logs')
  rename(window, pane, nil)
  rename(window, pane, '')
  tab = nil
  rename(window, pane, 'Already closed')
  assert(#titles == 2 and titles[1] == 'Build logs' and titles[2] == '',
    'rename should apply a title, ignore cancellation and accept an empty title')
  return event
end

local function inspect_config()
  local result = {
    font_size = config.font_size,
    default_prog = config.default_prog or false,
    launch_menu = config.launch_menu,
    mac_blur = config.macos_window_background_blur or false,
    watched = watched,
    leader = config.leader or false,
    defaults_disabled = config.disable_default_key_bindings,
    window_close_confirmation = config.window_close_confirmation,
    close_exemptions = config.skip_close_confirmation_for_processes_named,
    keys = config.keys,
    key_tables = config.key_tables,
  }
  if scenario == 'badges' then
    check_badges()
  elseif scenario == 'contrast' then
    result.colors = config.colors
    result.opacity = config.window_background_opacity
    result.inactive = config.inactive_pane_hsb
  elseif scenario == 'layout' then
    check_layout()
  elseif scenario == 'selector' then
    check_selector()
  elseif scenario == 'help' then
    check_help()
  elseif scenario == 'tab_bar' then
    check_tab_bar()
    result.enable_tab_bar = config.enable_tab_bar
  elseif scenario == 'toggle' then
    result.toggle_actions = toggle_actions()
  elseif scenario == 'rename' then
    result.rename_event = check_rename()
  elseif scenario == 'palette' then
    result.palette_entries = callbacks['augment-command-palette']()
  elseif scenario and scenario ~= '' then
    error('Unknown probe scenario: ' .. scenario)
  end
  return result
end

-- WezTerm may silently fall back to its defaults on a Lua assertion. Pass
-- the actual callback failure to Python even when the CLI exits successfully.
local result
if ok then
  local passed, observed = pcall(inspect_config)
  result = passed and observed or { probe_error = tostring(observed) }
else
  result = { error = tostring(config) }
end

-- Use a separate file for test data. stdout belongs to show-keys and lets
-- Python check how WezTerm resolves bindings after it loads the config.
local output = assert(io.open(w.config_dir .. '/result.json', 'w'))
output:write(w.json_encode(result))
output:close()
return ok and config or w.config_builder()
