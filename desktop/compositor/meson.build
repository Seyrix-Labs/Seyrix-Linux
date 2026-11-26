project(
  'seyrix-compositor',
  'c',
  version: '0.1.0',
  default_options: [
    'c_std=c17',
    'warning_level=2',
    'werror=true',
  ],
)

wlroots = dependency('wlroots-0.20', version: ['>=0.20.0', '<0.21.0'])
wayland_server = dependency('wayland-server')
xkbcommon = dependency('xkbcommon')
pixman = dependency('pixman-1')
egl = dependency('egl')
wlr_protocols = dependency('wlr-protocols')
wayland_scanner = find_program('wayland-scanner')

compositor_c_args = ['-DWLR_USE_UNSTABLE', '-D_POSIX_C_SOURCE=200809L']
if get_option('qemu_acceptance_hooks')
  compositor_c_args += ['-DSEYRIX_QEMU_ACCEPTANCE_HOOKS=1']
endif

layer_shell_protocol = custom_target(
  'layer-shell-protocol-header',
  input: join_paths(
    wlr_protocols.get_variable(pkgconfig: 'pkgdatadir'),
    'unstable',
    'wlr-layer-shell-unstable-v1.xml',
  ),
  output: 'wlr-layer-shell-unstable-v1-protocol.h',
  command: [wayland_scanner, 'server-header', '@INPUT@', '@OUTPUT@'],
)

output_management_protocol = custom_target(
  'output-management-protocol-header',
  input: join_paths(
    wlr_protocols.get_variable(pkgconfig: 'pkgdatadir'),
    'unstable',
    'wlr-output-management-unstable-v1.xml',
  ),
  output: 'wlr-output-management-unstable-v1-protocol.h',
  command: [wayland_scanner, 'server-header', '@INPUT@', '@OUTPUT@'],
)

executable(
  'seyrix-compositor',
  files(
    'src/main.c',
    'src/output.c',
    'src/input.c',
    'src/window.c',
    'src/window-state.c',
    'src/popup.c',
    'src/decoration.c',
    'src/layer-shell.c',
    'src/shell.c',
    'src/settings-control.c',
    'src/workspace.c',
    'src/layout-engine.c',
    'src/wm-config.c',
    'src/window-management.c',
    '../shell/src/shell-config.c',
  ) + [layer_shell_protocol, output_management_protocol],
  c_args: compositor_c_args,
  dependencies: [wlroots, wayland_server, xkbcommon, pixman, egl],
  install: true,
  install_dir: get_option('bindir'),
)

geometry_test = executable(
  'compositor-geometry-test',
  '../../tests/compositor-geometry-test.c',
  dependencies: [wlroots, wayland_server],
)
test('compositor geometry', geometry_test)

egl_lifecycle_test = executable(
  'compositor-egl-lifecycle-test',
  '../../tests/compositor-egl-lifecycle-test.c',
  c_args: ['-DWLR_USE_UNSTABLE', '-D_POSIX_C_SOURCE=200809L'],
  dependencies: [wlroots, wayland_server, egl],
)
test(
  'compositor EGL lifecycle',
  egl_lifecycle_test,
  env: ['LIBGL_ALWAYS_SOFTWARE=1', 'WLR_RENDERER_ALLOW_SOFTWARE=1'],
)

window_management_test = executable(
  'compositor-window-management-test',
  files(
    '../../tests/compositor-window-management-test.c',
    'src/layout-engine.c',
    'src/wm-config.c',
  ),
  c_args: ['-D_POSIX_C_SOURCE=200809L'],
)
test('compositor window management', window_management_test)

wm_config_files_test = executable(
  'compositor-wm-config-files-test',
  files('../../tests/compositor-wm-config-files-test.c', 'src/wm-config.c'),
  include_directories: ['src', '../common'],
  c_args: ['-D_POSIX_C_SOURCE=200809L'],
)
test('compositor WM configuration files', wm_config_files_test)

shell_ipc_test = executable(
  'compositor-shell-ipc-test',
  '../../tests/shell-ipc-test.c',
  c_args: ['-D_POSIX_C_SOURCE=200809L'],
)
test('compositor shell IPC', shell_ipc_test)

transient_workspace_test = executable(
  'compositor-transient-workspace-test',
  files(
    '../../tests/compositor-transient-workspace-test.c',
    'src/workspace.c',
  ),
  include_directories: 'src',
  c_args: ['-DWLR_USE_UNSTABLE', '-ffunction-sections'],
  link_args: ['-Wl,--gc-sections'],
  dependencies: [wlroots, wayland_server, xkbcommon],
)
test('compositor transient workspace', transient_workspace_test)

window_scene_refs_test = executable(
  'compositor-window-scene-refs-test',
  files(
    '../../tests/compositor-window-scene-refs-test.c',
    'src/window.c',
  ),
  include_directories: 'src',
  c_args: ['-DWLR_USE_UNSTABLE', '-D_POSIX_C_SOURCE=200809L', '-ffunction-sections'],
  link_args: ['-Wl,--gc-sections'],
  dependencies: [wlroots, wayland_server, xkbcommon, pixman],
)
test('compositor window scene references', window_scene_refs_test)

popup_cleanup_test = executable(
  'compositor-popup-cleanup-test',
  files(
    '../../tests/compositor-popup-cleanup-test.c',
    'src/popup.c',
  ),
  include_directories: 'src',
  c_args: ['-DWLR_USE_UNSTABLE', '-ffunction-sections'],
  link_args: ['-Wl,--gc-sections'],
  dependencies: [wlroots, wayland_server, xkbcommon],
)
test('compositor popup cleanup', popup_cleanup_test)

window_state_allocation_test = executable(
  'compositor-window-state-allocation-test',
  files(
    '../../tests/compositor-window-state-allocation-test.c',
    'src/window-state.c',
  ),
  include_directories: 'src',
  c_args: ['-DWLR_USE_UNSTABLE', '-ffunction-sections'],
  link_args: [
    '-Wl,--gc-sections',
    '-Wl,--wrap=calloc',
  ],
  dependencies: [wlroots, wayland_server, xkbcommon, pixman],
)
test('compositor window-state allocation failure', window_state_allocation_test)

toplevel_lifecycle_failure_test = executable(
  'compositor-toplevel-lifecycle-failure-test',
  files(
    '../../tests/compositor-toplevel-lifecycle-failure-test.c',
    'src/window.c',
    'src/window-state.c',
  ),
  include_directories: ['src', '../common'],
  c_args: ['-DWLR_USE_UNSTABLE', '-D_POSIX_C_SOURCE=200809L', '-DSEYRIX_FAULT_TESTING', '-ffunction-sections'],
  link_args: ['-Wl,--gc-sections', '-Wl,--wrap=calloc', '-Wl,--wrap=free'],
  dependencies: [wlroots, wayland_server, xkbcommon, pixman],
)
test('compositor toplevel lifecycle failure cleanup', toplevel_lifecycle_failure_test)

partial_server_init_test = executable(
  'compositor-partial-server-init-test',
  '../../tests/compositor-partial-server-init-test.c',
  include_directories: ['src', '../common'],
  c_args: ['-DWLR_USE_UNSTABLE', '-D_POSIX_C_SOURCE=200809L', '-ffunction-sections'],
  link_args: ['-Wl,--gc-sections', '-Wl,--wrap=wl_display_create'],
  dependencies: [wlroots, wayland_server, xkbcommon, pixman, egl],
)
test('compositor partial server initialization', partial_server_init_test)

settings_control_init_failure_test = executable(
  'compositor-settings-control-init-failure-test',
  '../../tests/compositor-settings-control-init-failure-test.c',
  layer_shell_protocol,
  output_management_protocol,
  include_directories: ['src', '../common'],
  c_args: ['-DWLR_USE_UNSTABLE', '-D_POSIX_C_SOURCE=200809L', '-ffunction-sections'],
  link_args: [
    '-Wl,--gc-sections',
    '-Wl,--wrap=socket',
    '-Wl,--wrap=bind',
    '-Wl,--wrap=fchmodat',
    '-Wl,--wrap=listen',
    '-Wl,--wrap=wl_event_loop_add_fd',
  ],
  dependencies: [wlroots, wayland_server],
)
test('compositor Settings control initialization failures', settings_control_init_failure_test)
