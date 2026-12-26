local w = require 'wezterm'
-- Select the OS branch and the private profile directory independently of
-- the machine running Python. Keep WezTerm's own action and config builders.
local status_path = w.config_dir .. '/status.lua'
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

local function check_selector()
  local tabs, selected, selector = {}, {}, nil
  local window = {
    mux_window = function() return { tabs = function() return tabs end } end,
    perform_action = function(_, action) selector = action.InputSelector end,
  }
  local function add(id, manual, title, cwd, expected)
    local pane = {
      title = title, current_working_dir = cwd,
      get_title = function()
        assert(manual == '', 'manual tab read the pane title')
        return title
      end,
      get_current_working_dir = function()
        assert(manual == '', 'manual tab read the directory')
        return cwd
      end,
    }
    local tab = {
      tab_id = function() return id end,
      get_title = function() return manual end,
      active_pane = function() return pane end,
      activate = function() table.insert(selected, id) end,
    }
    local info = { tab_id = id, tab_title = manual, tab_index = #tabs, active_pane = pane, window_id = 1 }
    local label = callbacks['format-tab-title'](info, {}, {}, {}, false, 80)
    assert(label == ' ' .. expected .. ' ', 'tab name: ' .. label)
    tab.expected = (#tabs + 1) .. ': ' .. expected
    table.insert(tabs, tab)
  end
  add(7, '', 'nvim', w.url.parse 'file:///home/user/my%20api/', 'my api · nvim')
  add(22, '', 'nvim', {scheme='file', file_path='C:\\src\\web\\'}, 'web · nvim')
  add(35, 'Manual', 'bash', {scheme='file', file_path='/ignore'}, 'Manual')
  add(36, '', 'shell', nil, 'shell')
  add(42, '', '', {scheme='file', file_path='C:\\src\\logs'}, 'logs')
  add(43, '', 'cmd', {scheme='file', file_path='C:\\'}, 'cmd')
  add(44, 'Build\27[31m', 'shell', nil, 'Build [31m')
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

local function shortcut_text()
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
  assert(selector.fuzzy)
  callbacks[selector.action.EmitEvent]({}, {}, nil, labels[1]) -- Help entries never run actions.
  return table.concat(labels, '\n')
end

local function check_help()
  local text = shortcut_text()
  for _, key in ipairs { 'CTRL+SHIFT+F11', 'CTRL+SHIFT+G', 'CTRL+ALT+Space', 'Shift+Tab' } do
    assert(text:find(key, 1, true), 'missing shortcut ' .. key)
  end
  assert(text:find('h j k l / arrows', 1, true))
  assert(text:find('Prefix  a / b / n', 1, true), 'prefix help ignored changed key')
  assert(text:find('Ctrl+Shift+Y / N / W', 1, true), 'direct help ignored changed key')
  assert(text:find('Ctrl+Shift+1..8 / 9', 1, true))
  local mac = w.target_triple:find('apple') ~= nil
  assert((text:find('Cmd+C / V / F', 1, true) ~= nil) == mac)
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
  local checks = assert(loadfile(status_path, 't'))(w, callbacks)
  if checks[scenario] then
    checks[scenario]()
  elseif scenario == 'contrast' then
    result.colors = config.colors
    result.opacity = config.window_background_opacity
    result.inactive = config.inactive_pane_hsb
  elseif scenario == 'selector' then
    check_selector()
  elseif scenario == 'remapped_help' then
    result.help = shortcut_text()
  elseif scenario == 'help' then
    check_help()
    checks.hints()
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
