install_data(
  'com.choutes.ChoutesPlay.metainfo.xml',
  install_dir: get_option('datadir') / 'metainfo',
)

icon_name = 'com.choutes.ChoutesPlay'

choutes_play_out = 'com.choutes.ChoutesPlay.desktop'
choutes_play_shortcut_out = 'com.choutes.ChoutesPlay.shortcut.desktop'

choutes_play_desktop = configure_file(
  input: 'com.choutes.ChoutesPlay.desktop.in',
  output: choutes_play_out,
  configuration: {
    'ICON': icon_name,
    'EXEC': 'choutes-play',
  }
)

choutes_play_shortcut_desktop = configure_file(
  input: 'com.choutes.ChoutesPlay.shortcut.desktop.in',
  output: choutes_play_shortcut_out,
  configuration: {
    'ICON': icon_name,
  }
)

install_data(
  choutes_play_desktop,
  choutes_play_shortcut_desktop,
  install_dir: get_option('datadir') / 'applications'
)
