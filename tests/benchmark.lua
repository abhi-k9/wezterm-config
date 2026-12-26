-- Optional developer benchmark. Run with WezTerm show-keys, never as a profile.
-- Time the real Lua callbacks with deterministic GUI inputs. This excludes
-- startup, OS directory discovery, native event delivery and GPU rendering.
local w = require 'wezterm'
local handlers = {}
w.on = function(name, fn) handlers[name] = fn end
w.add_to_config_reload_watch_list = function() end
dofile(os.getenv('WEZTERM_BENCH_CONFIG') or w.config_dir .. '/../.wezterm.lua')

local tabs, panes = {}, {}
local config = { enable_tab_bar = true, show_tab_index_in_tab_bar = true, resolved_palette = {} }
local workspace, mode = 'default', nil
local size = { cols = 120 }
local active = { get_size = function() return size end }
local mux = {
  active_tab = function() return active end,
  get_workspace = function() return workspace end,
  -- Like mux:tabs(), materialize a sequence on each call.
  tabs = function() return { table.unpack(tabs) } end,
}
w.mux.get_window = function() return mux end
local window = {
  window_id = function() return 1 end,
  active_key_table = function() return mode end,
  effective_config = function() return config end,
  set_left_status = function() end,
  set_right_status = function() end,
}

local function poll()
  handlers['update-status'](window)
end

local function rebuild()
  -- The retro bar measures every tab, then formats again at the fitted width.
  local format = handlers['format-tab-title']
  for _, tab in ipairs(tabs) do
    local label = format(tab, tabs, panes, config, false, 24)
    tab.width = math.min(w.column_width(label), math.floor((size.cols - 4) / #tabs))
  end
  for _, tab in ipairs(tabs) do
    format(tab, tabs, panes, config, false, tab.width)
  end
  handlers['format-window-title'](tabs[1], tabs[1].active_pane, tabs, panes, config)
end

local function measure(label, fn, iterations)
  local samples = {}
  fn()
  for sample = 1, 5 do
    collectgarbage('collect')
    local start = os.clock()
    for _ = 1, iterations do fn() end
    samples[sample] = (os.clock() - start) * 1000000 / iterations
  end
  table.sort(samples)
  -- Separate short batch with GC stopped. This is temporary Lua allocation
  -- pressure, not retained process memory or native WezTerm allocations.
  collectgarbage('collect')
  collectgarbage('stop')
  local before = collectgarbage('count')
  for _ = 1, 100 do fn() end
  local bytes = (collectgarbage('count') - before) * 1024 / 100
  collectgarbage('restart')
  print(string.format('%-22s %9.3f us/op %9.1f Lua bytes/op', label, samples[3], bytes))
end

for _, count in ipairs { 1, 10, 50, 100 } do
  for id = #tabs + 1, count do
    tabs[id] = {
      tab_id = id, tab_index = id - 1, tab_title = '', window_id = 1,
      active_pane = { pane_id = id, title = 'nvim',
        current_working_dir = w.url.parse('file:///src/project-' .. id) },
    }
  end
  poll()
  measure('visible ' .. count .. ' tabs', rebuild, 10000 / count)
  if count == 100 then
    -- Keep all names visible in this case to separate cache hits from clipping.
    size.cols = 2500
    poll()
    measure('wide 100 tabs', rebuild, 100)
    size.cols = 120
    poll()
  end
  if count == 1 then
    workspace = 'project'
    measure('idle named (1 tab)', poll, 50000)
    mode = 'wezterm_commands'
    measure('prefix (1 tab)', poll, 50000)
    workspace, mode = 'default', nil
  end
end
collectgarbage('collect')
print(string.format('Lua heap after warmup %.1f KiB', collectgarbage('count')))
measure('idle default', poll, 50000)
workspace = 'project'
measure('idle named (100 tabs)', poll, 20000)
mode = 'wezterm_commands'
measure('prefix (100 tabs)', poll, 20000)
config.enable_tab_bar = false
handlers['window-config-reloaded'](window)
measure('hidden 100 tabs', rebuild, 100)
measure('hidden status', poll, 20000)
return { disable_default_key_bindings = true }
