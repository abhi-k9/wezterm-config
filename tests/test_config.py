"""Exercise the shared Lua config through WezTerm's headless show-keys command.

Each probe runs in a fresh process with its own profile directory. Python
checks the exported configuration. The embedded Lua also exercises GUI event
handlers using small stand-ins for windows and panes.
"""
import itertools
import json
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest


ROOT = Path(__file__).resolve().parents[1]
WEZTERM = os.environ.get('WEZTERM_BIN') or shutil.which('wezterm')


@unittest.skipUnless(WEZTERM, 'Install WezTerm or set WEZTERM_BIN to its executable')
class ConfigTests(unittest.TestCase):
    def probe(self, *, triple='x86_64-unknown-linux-gnu', local=None,
              expected_error=None, read_failure=False, resolved=False):
        """Load the config for a simulated platform and return its observed settings.

        Pass Lua source as local to supply a profile, or omit it to test a
        missing file. read_failure simulates an unreadable profile even on
        hosts with different permission rules. expected_error checks the Lua
        diagnostic. resolved also returns WezTerm's normalized key map.
        """
        with tempfile.TemporaryDirectory(prefix='wezterm-config-test-') as directory:
            path = Path(directory)
            if local is not None:
                (path / 'wezterm.local.lua').write_text(local, encoding='utf-8')
            quote = lambda value: json.dumps(str(value), ensure_ascii=False)
            script = '''
local w = require 'wezterm'
-- Select the OS branch and the private profile directory independently of
-- the machine running Python. Keep WezTerm's own action and config builders.
w.target_triple = TRIPLE
w.config_dir = DIRECTORY
local callbacks, watched = {}, {}
-- Capture registrations so the probe can deliver GUI events in a known order.
w.on = function(name, callback) callbacks[name] = callback end
w.add_to_config_reload_watch_list = function(value) watched[#watched + 1] = value end
local original_open = io.open
if READ_FAILURE then
  io.open = function(name, mode)
    if name == DIRECTORY .. '/wezterm.local.lua' then
      return nil, 'permission denied', 13
    end
    return original_open(name, mode)
  end
end
local ok, config = pcall(dofile, SOURCE)
io.open = original_open
local result
if not ok then
  result = { error = tostring(config) }
else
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
  for _, name in ipairs { 'copy_mode', 'search_mode' } do
    active_table = name
    callback(window)
    assert(status:find('WEZ') and not status:find('APP'), 'WezTerm UI must not show APP')
  end
  assert(config_reads == 1, 'mode changes must reuse the formatted palette')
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
    set_left_status=function(_, value) race_status=value end,
  }
  callback(race_window)
  assert(race_status:find('0:255:0', 1, true), 'stale palette read overwrote reloaded colors')
  callback(race_window)
  assert(race_status:find('0:255:0', 1, true), 'reloaded colors must remain cached')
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
  result = {
    font_size = config.font_size,
    default_prog = config.default_prog or false,
    launch_menu = config.launch_menu,
    palette_entries = callbacks['augment-command-palette'](),
    mac_blur = config.macos_window_background_blur or false,
    watched = watched,
    leader = config.leader or false,
    defaults_disabled = config.disable_default_key_bindings,
    window_close_confirmation = config.window_close_confirmation,
    close_exemptions = config.skip_close_confirmation_for_processes_named,
    keys = config.keys,
    key_tables = config.key_tables,
    toggle_actions = actions,
  }
end
-- Use a separate file for test data. stdout belongs to show-keys and lets
-- Python check how WezTerm resolves bindings after it loads the config.
local output = assert(io.open(RESULT, 'w'))
output:write(w.json_encode(result))
output:close()
return ok and config or w.config_builder()
'''
            substitutions = {
                'TRIPLE': quote(triple), 'DIRECTORY': quote(path),
                'READ_FAILURE': 'true' if read_failure else 'false',
                'SOURCE': quote(ROOT / '.wezterm.lua'), 'RESULT': quote(path / 'result.json'),
            }
            # Replace complete tokens in one pass: substituted paths are data,
            # never reinterpreted as template tokens or shell commands.
            import re
            script = re.sub(r'\b(' + '|'.join(substitutions) + r')\b',
                            lambda match: substitutions[match.group()], script)
            wrapper = path / 'probe.lua'
            wrapper.write_text(script, encoding='utf-8')
            completed = subprocess.run(
                [WEZTERM, '--config-file', str(wrapper), 'show-keys', '--lua'],
                text=True, capture_output=True, timeout=20,
            )
            self.assertEqual(completed.returncode, 0, completed.stderr)
            result_path = path / 'result.json'
            # WezTerm can fall back to defaults after a config error and still
            # exit zero. Require this run's assertions and result to complete.
            self.assertTrue(result_path.is_file(), completed.stderr)
            contents = result_path.read_text(encoding='utf-8')
            self.assertTrue(contents, completed.stderr)
            result = json.loads(contents)
            if resolved:
                result['resolved_lua'] = completed.stdout
            if expected_error:
                self.assertIn(expected_error, result.get('error', ''))
            else:
                self.assertNotIn('error', result, result.get('error'))
            return result

    def test_platform_branches_keep_native_default_shell(self):
        for triple in ['x86_64-unknown-linux-gnu', 'aarch64-apple-darwin',
                       'x86_64-pc-windows-msvc']:
            with self.subTest(triple=triple):
                result = self.probe(triple=triple)
                self.assertIs(result['default_prog'], False)
                menu = result['launch_menu']
                if 'windows' in triple:
                    self.assertEqual([entry['args'][0] for entry in menu],
                                     ['cmd.exe', 'powershell.exe'])
                else:
                    self.assertEqual(menu, [{'label': 'Default shell', 'domain': 'CurrentPaneDomain'}])
                if 'apple' in triple:
                    self.assertEqual(result['mac_blur'], 0)
                else:
                    self.assertIs(result['mac_blur'], False)
                self.assertTrue(result['watched'][0].endswith('/wezterm.local.lua'))

    def test_local_override_runs_last_and_appends_profile(self):
        result = self.probe(local='''return function(config)
          config.font_size = 19
          table.insert(config.launch_menu, {label='Example', args={'example-command'}})
        end''')
        self.assertEqual(result['font_size'], 19)
        self.assertEqual(result['launch_menu'][0]['label'], 'Example')

    def test_live_shells_require_close_confirmation(self):
        result = self.probe()
        self.assertEqual(result['window_close_confirmation'], 'AlwaysPrompt')
        self.assertEqual(len(result['close_exemptions']), 0)
        wez = {(entry['key'], entry['mods']): entry['action']
               for entry in result['key_tables']['wezterm']}
        self.assertEqual(wez[('W', 'CTRL|SHIFT')], {'CloseCurrentTab': {'confirm': True}})

    def test_new_tab_shortcut_opens_the_launch_profile_picker(self):
        for triple in ['x86_64-unknown-linux-gnu', 'aarch64-apple-darwin',
                       'x86_64-pc-windows-msvc']:
            with self.subTest(triple=triple):
                result = self.probe(triple=triple)
                picker = next(entry['action'] for entry in result['palette_entries']
                              if entry['brief'] == 'Open launch profile')
                self.assertEqual(set(picker['ShowLauncherArgs']['flags'].split('|')),
                                 {'FUZZY', 'LAUNCH_MENU_ITEMS'})
                wez = {(entry['key'], entry['mods']): entry['action']
                       for entry in result['key_tables']['wezterm']}
                self.assertEqual(wez[('T', 'CTRL|SHIFT')], picker)
                if 'apple' in triple:
                    self.assertEqual(wez[('t', 'SUPER')], picker)

    def test_versioned_local_example_is_safe_on_every_platform(self):
        example = (ROOT / 'wezterm.local.lua').read_text(encoding='utf-8')
        for triple in ['x86_64-unknown-linux-gnu', 'aarch64-apple-darwin',
                       'x86_64-pc-windows-msvc']:
            with self.subTest(triple=triple):
                result = self.probe(triple=triple, local=example)
                self.assertEqual(result['font_size'], 13)
                self.assertIs(result['default_prog'], False)
                self.assertEqual(len(result['launch_menu']), 2 if 'windows' in triple else 1)

    def test_local_toggle_customization_keeps_one_global_event(self):
        result = self.probe(local='''return function(config, wezterm)
          config.keys[2].key = 'F11'
          config.keys[2].mods = 'CTRL|ALT'
        end''')
        toggle = next(entry for entry in result['keys'] if entry['key'] == 'F11')
        self.assertEqual(toggle['key'], 'F11')
        self.assertEqual(toggle['action']['EmitEvent'], 'toggle-input-mode')
        self.assertEqual(len(result['keys']), 4)

    def test_legacy_overrides_cannot_silently_break_app_mode(self):
        self.probe(local='''return function(config)
          config.leader = {key='Escape', mods='NONE'}
        end''', expected_error='Remove config.leader')
        self.probe(local='''return function(config)
          config.disable_default_key_bindings = false
        end''', expected_error='APP routing requires')

    def test_local_errors_are_visible(self):
        for local, expected in [
            ('return {}', 'must return function'),
            ('return function(', 'wezterm.local.lua'),
            ('return function() error("example failure") end', 'example failure'),
        ]:
            with self.subTest(expected=expected):
                self.probe(local=local, expected_error=expected)
        self.probe(read_failure=True, expected_error='permission denied')

    def test_app_mode_defaults_reserve_only_toggle_fullscreen_and_clipboard(self):
        for triple in ['x86_64-unknown-linux-gnu', 'aarch64-apple-darwin',
                       'x86_64-pc-windows-msvc']:
            with self.subTest(triple=triple):
                result = self.probe(triple=triple)
                self.assertTrue(result['defaults_disabled'])
                self.assertIs(result['leader'], False)
                self.assertEqual(len(result['keys']), 6 if 'apple' in triple else 4)
                keys = {entry['key']: entry for entry in result['keys']}
                self.assertEqual(keys['Enter'], {
                    'key': 'Enter', 'mods': 'ALT', 'action': 'ToggleFullScreen'})
                self.assertEqual(set(keys['F12']['mods'].split('|')), {'CTRL', 'SHIFT'})
                self.assertEqual(keys['F12']['action']['EmitEvent'], 'toggle-input-mode')
                self.assertEqual(keys['C'], {
                    'key': 'C', 'mods': 'CTRL|SHIFT', 'action': {'CopyTo': 'Clipboard'}})
                paste = next(entry for entry in result['keys'] if entry['key'] == 'V')
                self.assertEqual(paste, {
                    'key': 'V', 'mods': 'CTRL|SHIFT', 'action': {'PasteFrom': 'Clipboard'}})
                if 'apple' in triple:
                    self.assertEqual([entry for entry in result['keys'] if entry['mods'] == 'SUPER'], [
                        {'key': 'c', 'mods': 'SUPER', 'action': {'CopyTo': 'Clipboard'}},
                        {'key': 'v', 'mods': 'SUPER', 'action': {'PasteFrom': 'Clipboard'}}])

    def test_app_clipboard_switches_preserve_wez_controls_and_application_keys(self):
        # Exercise all eight master/copy/paste combinations on each platform.
        # A switch may change the global map while WEZ retains both actions.
        for triple in ['x86_64-unknown-linux-gnu', 'aarch64-apple-darwin',
                       'x86_64-pc-windows-msvc']:
            for enabled, copy, paste in itertools.product([False, True], repeat=3):
                with self.subTest(triple=triple, enabled=enabled, copy=copy, paste=paste):
                    values = [str(value).lower() for value in (enabled, copy, paste)]
                    local = '''return function(config, wezterm, app_shortcuts)
                      app_shortcuts.enabled = %s
                      app_shortcuts.copy = %s
                      app_shortcuts.paste = %s
                    end''' % tuple(values)
                    result = self.probe(triple=triple, local=local)
                    global_keys = {(entry['key'], entry['mods']) for entry in result['keys']}
                    expected = {('Enter', 'ALT'), ('F12', 'CTRL|SHIFT')}
                    if enabled and copy:
                        expected.add(('C', 'CTRL|SHIFT'))
                        if 'apple' in triple:
                            expected.add(('c', 'SUPER'))
                    if enabled and paste:
                        expected.add(('V', 'CTRL|SHIFT'))
                        if 'apple' in triple:
                            expected.add(('v', 'SUPER'))
                    self.assertEqual(global_keys, expected)
                    wez = {(entry['key'], entry['mods']): entry['action']
                           for entry in result['key_tables']['wezterm']}
                    self.assertEqual(wez[('C', 'CTRL|SHIFT')], {'CopyTo': 'Clipboard'})
                    self.assertEqual(wez[('V', 'CTRL|SHIFT')], {'PasteFrom': 'Clipboard'})
                    if 'apple' in triple:
                        self.assertEqual(wez[('c', 'SUPER')], {'CopyTo': 'Clipboard'})
                        self.assertEqual(wez[('v', 'SUPER')], {'PasteFrom': 'Clipboard'})
                    # Ctrl+c remains interrupt; Ctrl+v retains editor/shell behavior.
                    for bindings in [result['keys'], *result['key_tables'].values()]:
                        self.assertFalse(any(entry['key'].lower() in ('c', 'v')
                                             and entry['mods'] == 'CTRL' for entry in bindings))

    def test_app_shortcut_options_require_booleans(self):
        for name in ['enabled', 'copy', 'paste']:
            with self.subTest(name=name):
                self.probe(local='''return function(config, wezterm, app_shortcuts)
                  app_shortcuts.%s = 'false'
                end''' % name, expected_error='app_shortcuts.%s must be true or false' % name)

    def test_app_shortcut_option_typos_are_visible(self):
        self.probe(local='''return function(config, wezterm, app_shortcuts)
          app_shortcuts.enabld = false
        end''', expected_error='Unknown app_shortcuts option: enabld')

    def test_explicit_local_shortcuts_override_generated_clipboard_defaults(self):
        for triple in ['x86_64-unknown-linux-gnu', 'aarch64-apple-darwin',
                       'x86_64-pc-windows-msvc']:
            for key, mods in [('C', 'CTRL|SHIFT'), ('c', 'SHIFT|CTRL')]:
                with self.subTest(triple=triple, key=key, mods=mods):
                    result = self.probe(triple=triple, resolved=True, local='''
                      return function(config, wezterm)
                        table.insert(config.keys, {
                          key='%s', mods='%s', action=wezterm.action.Nop,
                        })
                      end''' % (key, mods))
                    # Inspect the real input map after WezTerm normalizes Shift
                    # and modifier order, rather than just the raw Lua list.
                    global_map = result['resolved_lua'].split('key_tables', 1)[0]
                    copy_rows = [line for line in global_map.splitlines()
                                 if "key = 'C'" in line and 'CTRL' in line]
                    self.assertTrue(copy_rows, global_map)
                    self.assertTrue(all('act.Nop' in line for line in copy_rows), copy_rows)

    def test_toggle_is_persistent_and_exits_overlays_on_return(self):
        actions = self.probe()['toggle_actions']
        enter = actions[0]['ActivateKeyTable']
        self.assertEqual(enter['name'], 'wezterm')
        self.assertFalse(enter['one_shot'])
        self.assertFalse(enter['until_unknown'])
        self.assertFalse(enter['prevent_fallback'])
        self.assertEqual(actions[1]['Multiple'], [{'CopyMode': 'Close'}, 'ClearKeyTableStack'])
        self.assertEqual(actions[2], actions[1])
        self.assertEqual(actions[3], actions[0])

    def test_wez_command_workflows_preserve_application_escape_and_f12(self):
        result = self.probe()
        tables = result['key_tables']
        wez = {entry['key']: entry for entry in tables['wezterm']}
        self.assertNotIn('Escape', wez)
        self.assertNotIn('F12', wez)
        prefix = wez[' ']['action']['ActivateKeyTable']
        self.assertEqual(prefix['name'], 'wezterm_commands')
        self.assertTrue(prefix['one_shot'])
        # Modifier key transitions must not cancel shifted commands like |/?.
        self.assertFalse(prefix['until_unknown'])
        self.assertFalse(prefix['prevent_fallback'])
        self.assertEqual(prefix['timeout_milliseconds'], 2000)
        keys = {entry['key']: entry for entry in tables['wezterm_commands']}
        self.assertNotIn('F12', keys)
        self.assertEqual(keys['Escape']['action']['SendKey']['key'], 'Escape')
        self.assertTrue(keys['x']['action']['CloseCurrentPane']['confirm'])
        for direction in ['Left', 'Right', 'Up', 'Down']:
            self.assertEqual(keys[direction + 'Arrow']['action']['AdjustPaneSize'], [direction, 5])
        for index in range(10):
            self.assertEqual(keys[str(index)]['action']['ActivateTab'], index)
        self.assertEqual(keys['c']['action']['SpawnTab'], 'CurrentPaneDomain')
        self.assertIn('WORKSPACES', keys['w']['action']['ShowLauncherArgs']['flags'])
        self.assertEqual(keys['[']['action'], 'ActivateCopyMode')

    def test_mac_close_is_wez_only_and_clipboard_extensions_are_global(self):
        result = self.probe(triple='aarch64-apple-darwin')
        cmd = {entry['key']: entry for entry in result['key_tables']['wezterm']
               if entry['mods'] == 'SUPER'}
        self.assertTrue(cmd['w']['action']['CloseCurrentTab']['confirm'])
        self.assertEqual(cmd['c']['action']['CopyTo'], 'Clipboard')
        self.assertEqual([entry for entry in result['keys'] if entry['mods'] == 'SUPER'], [
            {'key': 'c', 'mods': 'SUPER', 'action': {'CopyTo': 'Clipboard'}},
            {'key': 'v', 'mods': 'SUPER', 'action': {'PasteFrom': 'Clipboard'}}])


if __name__ == '__main__':
    unittest.main()
