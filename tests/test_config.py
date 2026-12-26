"""Exercise the shared Lua config through WezTerm's headless show-keys command.

Each probe runs in a fresh process with its own profile directory. Python
checks the exported configuration. The Lua probe also exercises GUI event
handlers using small stand-ins for windows and panes.
"""
import itertools
import json
import os
import re
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest


ROOT = Path(__file__).resolve().parents[1]
WEZTERM = os.environ.get('WEZTERM_BIN') or shutil.which('wezterm')
PLATFORMS = ('x86_64-unknown-linux-gnu', 'aarch64-apple-darwin', 'x86_64-pc-windows-msvc')


def resolved_tables(output):
    """Group show-keys rows by table, regardless of the order of Lua fields."""
    tables = {}
    current = None
    for line in output.splitlines():
        row = line.strip()
        header = re.fullmatch(r'(\w+)\s*=\s*\{', row)
        if header:
            current = []
            tables[header[1]] = current
        elif row == '},':
            current = None
        elif current is not None and row.startswith('{') and re.search(r'\bkey\s*=', row):
            current.append(row)
    return tables


def wez_actions(result):
    """Index configured WEZ actions by chord before WezTerm normalizes them."""
    return {(entry['key'], entry.get('mods', 'NONE')): entry['action']
            for entry in result['key_tables']['wezterm']}


class KeymapOutputTests(unittest.TestCase):
    def test_stable_and_nightly_field_orders(self):
        rows = resolved_tables("""keys = {
          { key = 'Enter', mods = 'ALT', action = act.ToggleFullScreen },
          { mods = 'SHIFT|CTRL', key = 'F12', action = act.EmitEvent 'toggle-input-mode' },
        },
        wezterm_commands = {
          { mods = 'NONE', key = 'Escape', action = act.SendKey{ key = 'Escape', mods = 'NONE' } },
        },""")
        self.assertEqual(len(rows['keys']), 2)
        self.assertEqual(len(rows['wezterm_commands']), 1)


class ConfigTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        if not WEZTERM or not shutil.which(WEZTERM):
            raise RuntimeError('Install WezTerm or set WEZTERM_BIN to its executable')

    def probe(self, *, triple='x86_64-unknown-linux-gnu', local=None,
              expected_error=None, scenario=''):
        """Load the shared config and an optional private profile in WezTerm.

        A scenario exercises the corresponding GUI callbacks in probe.lua.
        Each process owns its temporary directory, including the result file.
        """
        with tempfile.TemporaryDirectory(prefix='wezterm-config-test-') as directory:
            path = Path(directory)
            if local is not None:
                (path / 'wezterm.local.lua').write_text(local, encoding='utf-8')
            completed = subprocess.run(
                [WEZTERM, '--config-file', str(ROOT / 'tests/probe.lua'), 'show-keys', '--lua'],
                env=dict(os.environ, WEZTERM_TEST_DIR=directory, WEZTERM_TEST_TRIPLE=triple,
                         WEZTERM_TEST_SCENARIO=scenario),
                text=True, encoding='utf-8', capture_output=True, timeout=20,
            )
            if completed.returncode:
                self.fail(f'WezTerm failed to resolve the config. {completed.stderr}')
            result_path = path / 'result.json'
            self.assertTrue(result_path.is_file(), 'Missing Lua probe result. ' + completed.stderr)
            contents = result_path.read_text(encoding='utf-8')
            self.assertTrue(contents, 'Empty Lua probe result. ' + completed.stderr)
            result = json.loads(contents)
            if 'probe_error' in result:
                self.fail(result['probe_error'])
            if expected_error:
                self.assertIn(expected_error, result.get('error', ''))
                return result

            self.assertNotIn('error', result, result.get('error'))
            # WezTerm validates nested edits after the Lua chunk returns. It
            # can emit the default map and exit zero even with a valid JSON file.
            tables = resolved_tables(completed.stdout)
            for name in ('keys', 'wezterm', 'wezterm_commands'):
                if not tables.get(name):
                    self.fail(f'WezTerm failed to resolve key table {name}. {completed.stderr}')
            result['resolved'] = tables
            return result

    def test_probe_rejects_fallback_after_invalid_nested_binding(self):
        with self.assertRaisesRegex(AssertionError, 'WezTerm failed to resolve'):
            self.probe(local='''return function(config, wezterm)
              table.insert(config.keys, {
                key = 'NoSuchKeyName', mods = 'CTRL', action = wezterm.action.Nop,
              })
            end''')

    def test_shared_shortcuts_are_unique_after_normalization(self):
        # WezTerm collapses equivalent chords into one row per key table.
        # Check the shipped bindings before any intentional private overrides.
        for triple in PLATFORMS:
            result = self.probe(triple=triple)
            for name, bindings in {'keys': result['keys'], **result['key_tables']}.items():
                with self.subTest(triple=triple, table=name):
                    self.assertEqual(len(result['resolved'][name]), len(bindings),
                                     f'Duplicate or missing shortcut in {name}')

    def test_direct_tab_numbers_on_all_platforms(self):
        for triple in PLATFORMS:
            result = self.probe(triple=triple)
            wez = wez_actions(result)
            modifiers = ['CTRL|SHIFT', 'SUPER'] if 'apple' in triple else ['CTRL|SHIFT']
            for mods in modifiers:
                with self.subTest(triple=triple, mods=mods):
                    targets = [wez[(f'phys:{digit}', mods)]['ActivateTab']
                               for digit in range(1, 10)]
                    self.assertEqual(targets, [0, 1, 2, 3, 4, 5, 6, 7, -1])

    def test_badge_cache_polling_reload_and_eviction(self):
        self.probe(scenario='badges')

    def test_pending_status_read_cannot_overwrite_newer_palette(self):
        self.probe(scenario='reload')

    def test_auto_hide_follows_title_snapshot_without_resizing(self):
        self.probe(scenario='auto_hide')

    def test_status_layout_workspace_and_mode_aware_titles(self):
        self.probe(scenario='layout')

    def test_idle_status_work_is_bounded(self):
        self.probe(scenario='idle')

    def test_title_cache_invalidation_clipping_and_eviction(self):
        self.probe(scenario='titles')

    def test_rapid_mode_resize_and_visibility_changes(self):
        self.probe(scenario='transitions')

    def test_private_ui_formatters_and_validation(self):
        self.probe(scenario='custom', local='''return function(config, w, shortcuts, bindings, ui)
          ui.tab_title = function(tab, tabs, panes, effective, hover, width)
            return w.truncate_right('Tab ' .. (tab.tab_index + 1), width)
          end
          ui.window_title = function(tab, pane) return 'Custom ' .. pane.title end
          ui.right_status = function(mode, workspace) return mode .. ' ' .. workspace end
        end''')
        self.probe(local='''return function(config, w, shortcuts, bindings, ui)
          ui.right_status = false
        end''', expected_error='ui.right_status must be a function')
        self.probe(local='''return function(config, w, shortcuts, bindings, ui)
          ui.tab_titel = function() end
        end''', expected_error='Unknown ui option: tab_titel')

    def test_tab_names_search_selection_and_cancellation(self):
        for triple in PLATFORMS:
            with self.subTest(triple=triple):
                self.probe(triple=triple, scenario='selector')

    def test_help_and_bar_palette_commands_respect_remapping(self):
        local = '''return function(config, w, options, bindings)
          bindings.toggle.key = 'F11'
          bindings.tab_bar.key = 'G'
          bindings.prefix.mods = 'CTRL|ALT'
          for _, binding in ipairs(config.key_tables.wezterm_commands) do
            if binding.key == 'c' then binding.key = 'a' end
          end
          for _, binding in ipairs(config.key_tables.wezterm) do
            if binding.key == 'T' then binding.key = 'Y' end
          end
        end'''
        for triple in PLATFORMS:
            with self.subTest(triple=triple):
                result = self.probe(scenario='help', triple=triple, local=local)
                self.assertIn(('Y', 'CTRL|SHIFT'), wez_actions(result))
                self.assertIn('a', [key['key'] for key in result['key_tables']['wezterm_commands']])

    def test_help_expands_remapped_arrow_keys_and_digits(self):
        result = self.probe(scenario='remapped_help', local='''return function(config)
          for _, binding in ipairs(config.key_tables.wezterm_commands) do
            if binding.key == 'LeftArrow' then binding.mods = 'CTRL' end
            if binding.key == '3' then binding.key = 'g' end
          end
        end''')
        self.assertIn('h j k l / Ctrl+LeftArrow / RightArrow / DownArrow / UpArrow', result['help'])
        self.assertIn('Prefix  0 / 1 / 2 / g / 4 / 5 / 6 / 7 / 8 / 9', result['help'])

    def test_tab_bar_toggle_is_wez_only_on_all_platforms(self):
        for triple in PLATFORMS:
            with self.subTest(triple=triple):
                result = self.probe(triple=triple, scenario='tab_bar')
                self.assertIs(result['enable_tab_bar'], True)
                self.assertEqual(wez_actions(result)[('B', 'CTRL|SHIFT')],
                                 {'EmitEvent': 'toggle-tab-bar'})
                tables = [name for name, rows in result['resolved'].items()
                          for row in rows if 'toggle-tab-bar' in row]
                self.assertEqual(tables, ['wezterm'])

    def test_tab_bar_toggle_respects_hidden_profile_default(self):
        result = self.probe(scenario='tab_bar', local='''return function(config)
          config.enable_tab_bar = false
        end''')
        self.assertIs(result['enable_tab_bar'], False)

    def test_rename_submission_cancellation_reset_and_callback_reuse(self):
        first = self.probe(scenario='rename')
        # A dialog opened before reload still sends the original event ID.
        reloaded = self.probe(scenario='rename', local='''return function(config, wezterm)
          wezterm.action_callback(function() end)
        end''')
        self.assertEqual(first['rename_event'], reloaded['rename_event'])

    def test_platform_branches_keep_native_default_shell(self):
        for triple in PLATFORMS:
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
        wez = wez_actions(result)
        self.assertEqual(wez[('W', 'CTRL|SHIFT')], {'CloseCurrentTab': {'confirm': True}})

    def test_shift_tab_opens_the_fuzzy_tab_picker_only_in_wez(self):
        for triple in PLATFORMS:
            with self.subTest(triple=triple):
                result = self.probe(triple=triple, scenario='palette')
                picker = next(entry['action'] for entry in result['palette_entries']
                              if entry['brief'] == 'Switch tab by name')
                self.assertEqual(picker, {'EmitEvent': 'switch-tab-by-name'})
                wez = wez_actions(result)
                self.assertEqual(wez[('Tab', 'SHIFT')], picker)
                self.assertEqual(wez[('Tab', 'CTRL')], {'ActivateTabRelative': 1})
                self.assertEqual(wez[('Tab', 'CTRL|SHIFT')], {'ActivateTabRelative': -1})
                self.assertNotIn(('Tab', 'NONE'), wez)
                self.assertFalse(any(entry['key'] == 'Tab' for entry in result['keys']))

    def test_new_tab_shortcut_opens_the_launch_profile_picker(self):
        for triple in PLATFORMS:
            with self.subTest(triple=triple):
                result = self.probe(triple=triple, scenario='palette')
                picker = next(entry['action'] for entry in result['palette_entries']
                              if entry['brief'] == 'Open launch profile')
                self.assertEqual(set(picker['ShowLauncherArgs']['flags'].split('|')),
                                 {'FUZZY', 'LAUNCH_MENU_ITEMS'})
                wez = wez_actions(result)
                self.assertEqual(wez[('T', 'CTRL|SHIFT')], picker)
                if 'apple' in triple:
                    self.assertEqual(wez[('t', 'SUPER')], picker)

    def test_versioned_local_example_is_safe_on_every_platform(self):
        example = (ROOT / 'wezterm.local.lua').read_text(encoding='utf-8')
        for triple in PLATFORMS:
            with self.subTest(triple=triple):
                result = self.probe(triple=triple, local=example)
                self.assertEqual(result['font_size'], 13)
                self.assertIs(result['default_prog'], False)
                self.assertEqual(len(result['launch_menu']), 2 if 'windows' in triple else 1)

    def test_high_contrast_example(self):
        example = (ROOT / 'wezterm.local.lua').read_text(encoding='utf-8')
        for field in ('colors', 'window_background_opacity', 'inactive_pane_hsb'):
            example = example.replace(f'-- config.{field} =', f'config.{field} =')
        result = self.probe(local=example, scenario='contrast')
        self.assertEqual(result['colors'], {'foreground': '#ffffff', 'background': '#000000'})
        self.assertEqual(result['opacity'], 1)
        self.assertEqual(result['inactive'], {'saturation': 1, 'brightness': 0.95})

    def test_named_bindings_survive_local_insertions(self):
        result = self.probe(local='''return function(config, wezterm, options, bindings)
          table.insert(config.keys, 1, {key='F1', action=wezterm.action.Nop})
          table.insert(config.key_tables.wezterm, 1, {key='F2', action=wezterm.action.Nop})
          bindings.toggle.key = 'F11'
          bindings.toggle.mods = 'CTRL|ALT'
          bindings.prefix.mods = 'CTRL|ALT'
          bindings.tab_bar.key = 'G'
        end''')
        toggles = [entry for entry in result['keys']
                   if entry['action'] == {'EmitEvent': 'toggle-input-mode'}]
        self.assertEqual([(entry['key'], entry['mods']) for entry in toggles], [('F11', 'CTRL|ALT')])
        prefix = next(entry for entry in result['key_tables']['wezterm'] if entry['key'] == ' ')
        self.assertEqual(prefix['mods'], 'CTRL|ALT')
        self.assertEqual(prefix['action']['ActivateKeyTable']['name'], 'wezterm_commands')
        wez = wez_actions(result)
        self.assertEqual(wez[('G', 'CTRL|SHIFT')], {'EmitEvent': 'toggle-tab-bar'})
        self.assertNotIn(('B', 'CTRL|SHIFT'), wez)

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
        self.probe(scenario='read_failure', expected_error='permission denied')

    def test_local_profile_accepts_utf8_bom_and_rejects_binary_chunks(self):
        # Windows editors can add a BOM. The profile must still be Lua source.
        result = self.probe(local='\ufeffreturn function(config) config.font_size = 17 end')
        self.assertEqual(result['font_size'], 17)
        self.probe(local='\x1bLua', expected_error='binary chunk')

    def test_app_mode_defaults_reserve_only_toggle_fullscreen_and_clipboard(self):
        for triple in PLATFORMS:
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
                self.assertEqual(keys['V'], {
                    'key': 'V', 'mods': 'CTRL|SHIFT', 'action': {'PasteFrom': 'Clipboard'}})
                if 'apple' in triple:
                    self.assertEqual([entry for entry in result['keys'] if entry['mods'] == 'SUPER'], [
                        {'key': 'c', 'mods': 'SUPER', 'action': {'CopyTo': 'Clipboard'}},
                        {'key': 'v', 'mods': 'SUPER', 'action': {'PasteFrom': 'Clipboard'}}])

    def test_app_clipboard_switches_preserve_wez_controls_and_application_keys(self):
        # Exercise all eight master/copy/paste combinations on each platform.
        # A switch may change the global map while WEZ retains both actions.
        for triple in PLATFORMS:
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
                    wez = wez_actions(result)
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
        for triple in PLATFORMS:
            for key, mods in [('C', 'CTRL|SHIFT'), ('c', 'SHIFT|CTRL')]:
                with self.subTest(triple=triple, key=key, mods=mods):
                    result = self.probe(triple=triple, local='''
                      return function(config, wezterm)
                        table.insert(config.keys, {
                          key='%s', mods='%s', action=wezterm.action.Nop,
                        })
                      end''' % (key, mods))
                    # Inspect the real input map after WezTerm normalizes Shift
                    # and modifier order, rather than just the raw Lua list.
                    global_map = result['resolved']['keys']
                    copy_rows = [line for line in global_map
                                 if "key = 'C'" in line and 'CTRL' in line]
                    self.assertEqual(len(copy_rows), 1, global_map)
                    self.assertIn('act.Nop', copy_rows[0])

    def test_toggle_is_persistent_and_exits_overlays_on_return(self):
        actions = self.probe(scenario='toggle')['toggle_actions']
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

    def test_macos_window_shortcuts_match_shared_actions(self):
        keys = wez_actions(self.probe(triple='aarch64-apple-darwin'))
        for key in ('F', 'R', 'T', 'N', 'W', 'phys:Equal', 'phys:Minus', 'phys:0'):
            with self.subTest(key=key):
                cmd_key = key.lower() if len(key) == 1 else key
                self.assertEqual(keys[(cmd_key, 'SUPER')], keys[(key, 'CTRL|SHIFT')])
        self.assertEqual(keys[('p', 'SUPER|SHIFT')], keys[('P', 'CTRL|SHIFT')])
        self.assertEqual(keys[('phys:Equal', 'SUPER|SHIFT')], keys[('phys:Equal', 'SUPER')])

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
