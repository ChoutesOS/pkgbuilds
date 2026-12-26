#!/usr/bin/python3

import json
import os
import sys
from pathlib import Path

IS_FLATPAK = 'FLATPAK_ID' in os.environ or os.path.exists('/.flatpak-info')
APPIMAGE_PATH = os.environ.get('APPIMAGE')
APP_ID = 'com.choutes.ChoutesPlay'
VERSION = '1.2.0'
TRAY_BUS_NAME = f'{APP_ID}.Tray'

if IS_FLATPAK:
    os.environ.setdefault('AURELIA_DAEMON_SOCKET', os.path.join(os.environ.get('XDG_RUNTIME_DIR', f'/run/user/{os.getuid()}'), 'app', APP_ID, 'aurelia.sock'))
    os.environ.setdefault('AURELIA_NO_SPAWN', '1')

TRAY_OBJECT_PATH = '/com/choutes/ChoutesPlay/Tray'
TRAY_INTERFACE = 'com.choutes.ChoutesPlay.Tray'

CHOUTES_PLAY_SOURCE_ROOT = str(Path(__file__).resolve().parent.parent)


def subprocess_env():
    env = os.environ.copy()
    existing = env.get('PYTHONPATH', '')
    env['PYTHONPATH'] = CHOUTES_PLAY_SOURCE_ROOT + (os.pathsep + existing if existing else '')
    return env




class PathManager:
    @staticmethod
    def user_home(*relative_paths):
        if IS_FLATPAK:
            home_dir = Path(os.getenv('HOST_HOME', Path.home()))
        else:
            home_dir = Path(os.getenv('HOME', Path.home()))
        return str(home_dir.joinpath(*relative_paths))

    @staticmethod
    def system_data(*relative_paths):
        xdg_data_dirs = os.getenv('XDG_DATA_DIRS', '/usr/local/share:/usr/share').split(':')
        for data_dir in xdg_data_dirs:
            path = Path(data_dir).joinpath(*relative_paths)
            if path.exists():
                return str(path)
        return str(Path(xdg_data_dirs[0]).joinpath(*relative_paths))

    @staticmethod
    def user_data(*relative_paths):
        xdg_data_home = Path(os.getenv('XDG_DATA_HOME', Path.home() / '.local/share'))
        return str(xdg_data_home.joinpath(*relative_paths))

    @staticmethod
    def user_config(*relative_paths):
        xdg_config_home = Path(os.getenv('XDG_CONFIG_HOME', Path.home() / '.config'))
        return str(xdg_config_home.joinpath(*relative_paths))

    @staticmethod
    def user_state(*relative_paths):
        xdg_state_home = Path(os.getenv('XDG_STATE_HOME', Path.home() / '.local/state'))
        return str(xdg_state_home.joinpath(*relative_paths))

    @staticmethod
    def find_binary(binary_name):
        paths = os.getenv('PATH', '').split(':')
        for path in paths:
            binary_path = Path(path) / binary_name
            if binary_path.exists():
                return str(binary_path)
        return ""

    @staticmethod
    def get_asset(filename):
        source_path = os.path.join(CHOUTES_PLAY_SOURCE_ROOT, 'assets', filename)
        if os.path.exists(source_path):
            return source_path
        return PathManager.system_data('choutes-play', filename)

    @staticmethod
    def get_icon(icon_name):
        icon_paths = [
            os.path.join(CHOUTES_PLAY_SOURCE_ROOT, 'assets', icon_name),
            PathManager.user_data('icons', icon_name),
            PathManager.system_data('icons/hicolor/scalable/actions', icon_name),
            PathManager.system_data('icons/hicolor/scalable/apps', icon_name),
            PathManager.system_data('icons', icon_name)
        ]
        for path in icon_paths:
            if Path(path).exists():
                return path
        return icon_paths[-1]

    @staticmethod
    def get_compatibilitytools():
        base_dir = Path(os.getenv('HOST_XDG_DATA_HOME', Path.home() / '.local' / 'share'))
        native_steam = base_dir / 'Steam'
        flatpak_steam = Path(PathManager.user_home('.var/app/com.valvesoftware.Steam/.local/share/Steam'))
        if not native_steam.is_dir() and flatpak_steam.is_dir():
            return str(flatpak_steam / 'compatibilitytools.d')
        return str(native_steam / 'compatibilitytools.d')

    @staticmethod
    def get_compatibilitytools_dirs():
        base_dir = Path(os.getenv('HOST_XDG_DATA_HOME', Path.home() / '.local' / 'share'))
        native_steam = base_dir / 'Steam' / 'compatibilitytools.d'
        flatpak_steam = Path(
            PathManager.user_home('.var/app/com.valvesoftware.Steam/.local/share/Steam')
        ) / 'compatibilitytools.d'

        dirs = [native_steam]
        if flatpak_steam != native_steam:
            dirs.append(flatpak_steam)
        return [str(d) for d in dirs]

    @staticmethod
    def get_applications():
        base_dir = Path(os.getenv('HOST_XDG_DATA_HOME', Path.home() / '.local' / 'share'))
        return str(base_dir / 'applications')

    @staticmethod
    def user_desktop():
        config_file = Path(PathManager.user_config('user-dirs.dirs'))

        if config_file.exists():
            with open(config_file, 'r', encoding='utf-8') as f:
                for line in f:
                    if line.startswith('XDG_DESKTOP_DIR='):
                        value = line.split('=', 1)[1].strip().strip('"')

                        if value.startswith('$HOME/'):
                            relative_path = value.replace('$HOME/', '')
                            return PathManager.user_home(relative_path)
                        elif value == '$HOME':
                            return PathManager.user_home()

                        return value

        return PathManager.user_home('Desktop')


LSFGVK_FLATPAK_PATHS = [
    Path("/usr/lib/extensions/vulkan/lsfgvk/lib/liblsfg-vk.so"),
    Path(os.path.expanduser('~/.local/lib/liblsfg-vk.so')),
    Path("/usr/lib/extensions/vulkan/lsfgvk/lib/liblsfg-vk-layer.so"),
    Path(os.path.expanduser('~/.local/lib/liblsfg-vk-layer.so')),
]
LSFGVK_NATIVE_PATHS = [
    Path("/usr/lib/liblsfg-vk.so"),
    Path("/usr/lib64/liblsfg-vk.so"),
    Path("/usr/local/lib/liblsfg-vk.so"),
    Path(os.path.expanduser('~/.local/lib/liblsfg-vk.so')),
    Path("/usr/lib/liblsfg-vk-layer.so"),
    Path("/usr/lib64/liblsfg-vk-layer.so"),
    Path(os.path.expanduser('~/.local/lib/liblsfg-vk-layer.so')),
]

_LSFGVK_CANDIDATES = LSFGVK_FLATPAK_PATHS if IS_FLATPAK else LSFGVK_NATIVE_PATHS
LSFGVK_PATH = next((p for p in _LSFGVK_CANDIDATES if p.exists()), _LSFGVK_CANDIDATES[-1])

CHOUTES_PLAY_PNG = PathManager.get_icon('com.choutes.ChoutesPlay.svg') if IS_FLATPAK else PathManager.get_icon('choutes-play.svg')

CHOUTES_PLAY_PNG_RASTER = PathManager.get_asset('choutes-play-raster.png')
COVERS_DIR = PathManager.user_data('choutes-play/covers')
BANNERS_DIR = PathManager.user_data('choutes-play/banners')
BACKUP_DIR = PathManager.user_data("choutes-play/games-backup")
CHOUTES_PLAY_MONO_ICON = PathManager.get_icon('choutes-play-mono.svg')
EAC_DIR = PathManager.user_data("choutes-play/components/eac")
BE_DIR = PathManager.user_data("choutes-play/components/be")
DOWNLOAD_DIR = PathManager.user_data('choutes-play/components')
VOICES_DIR = PathManager.user_data('choutes-play/voices')
SHORTCUT_ICONS_DIR = PathManager.user_data('choutes-play/icons-nolauncher')
CHOUTES_PLAY_DIR = PathManager.user_config('choutes-play')
PREFIXES_DIR = PathManager.user_home('ChoutesPlay')
CONFIG_FILE_DIR = PathManager.user_config('choutes-play/config.json')
LOGS_DIR = PathManager.user_data('choutes-play/logs')
ENVAR_DIR = PathManager.user_config('choutes-play/envar.json')
GAMES_JSON = PathManager.user_data('choutes-play/games.json')
PRESETS_FILE = PathManager.user_data('choutes-play/presets.json')
LATEST_GAMES = PathManager.user_state('choutes-play/latest-games.json')
RECENT_RUN_FILES = PathManager.user_state('choutes-play/recent-run-files.json')
STEAM_LIBRARIES = PathManager.user_state('choutes-play/steam-libraries.json')
CATEGORIES_FILE = PathManager.user_data('choutes-play/categories.json')
CUSTOM_ORDER = PathManager.user_data('choutes-play/custom-order.json')
CHOUTES_PLAY_SHARE_DIR = PathManager.user_data('choutes-play')
CHOUTES_PLAY_STATE_DIR = PathManager.user_state('choutes-play')
CHOUTES_PLAY_TEMP = PathManager.user_state('choutes-play/choutes_play_temp')
RUNNING_GAMES = PathManager.user_state('choutes-play/running-games.json')
FILECHOOSER_FOLDERS_FILE = PathManager.user_state('choutes-play/filechooser_folders.json')
ICONS_DIR = PathManager.user_data('choutes-play/icons')
# Choutes Proton, from the choutes-proton package: the default runner of Choutes Play.
PROTON_CHOUTES = PathManager.system_data('steam/compatibilitytools.d/choutes-proton/')
UMU_RUN = PathManager.user_data('choutes-play/umu-run')
AURELIA = PathManager.user_data('choutes-play/aurelia')
os.environ.setdefault('AURELIA_DAEMON_IDLE_TIMEOUT', '1')
LEGENDARY = PathManager.user_data('choutes-play/legendary')
LEGENDARY_CONFIG = PathManager.user_config('choutes-play/legendary')
os.environ['LEGENDARY_CONFIG_PATH'] = LEGENDARY_CONFIG
GOGDL = PathManager.user_data('choutes-play/gogdl')
FAKE_EPIC_EXE = PathManager.user_data('choutes-play/EpicGamesLauncher.exe')
GOG_CONFIG = PathManager.user_config('choutes-play/gog')
GOG_REDIST = PathManager.user_data('choutes-play/gog-redist')
SAVES_STATE = PathManager.user_state('choutes-play/saves.json')
os.environ['GOGDL_CONFIG_PATH'] = GOG_CONFIG
LAZYPEON = PathManager.user_data('choutes-play/lazypeon')
BNET_HELPER = PathManager.user_data('choutes-play/openbnet-gamelogin.exe')
BNET_CONFIG = PathManager.user_config('choutes-play/battlenet')
os.environ['LAZYPEON_CONFIG_PATH'] = BNET_CONFIG
COMPATIBILITY_DIR = Path(PathManager.get_compatibilitytools())
COMPATIBILITY_DIRS = [Path(p) for p in PathManager.get_compatibilitytools_dirs()]


def find_compatibilitytool(name):
    for compat_dir in COMPATIBILITY_DIRS:
        candidate = compat_dir / name
        if candidate.is_dir():
            return candidate
    return None
MANGOHUD_DIR = PathManager.find_binary('mangohud')
GAMEMODERUN = PathManager.find_binary('gamemoderun')
if APPIMAGE_PATH:
    LAUNCHER_PATH = APPIMAGE_PATH
    LAUNCHER_MODULE_ARGS = ""
else:
    LAUNCHER_PATH = PathManager.find_binary('choutes-play')
    if LAUNCHER_PATH:
        LAUNCHER_MODULE_ARGS = ""
    else:
        LAUNCHER_PATH = sys.executable
        LAUNCHER_MODULE_ARGS = "-m choutes_play.launcher "
APP_DIR = Path(PathManager.get_applications())
DESKTOP_DIR = PathManager.user_desktop()


def appmenu_shortcut_path(name):
    return f"{APP_DIR}/{APP_ID}.{name}.desktop" if IS_FLATPAK else f"{APP_DIR}/{name}.desktop"


BACKUP_ITEMS = {
    "covers": COVERS_DIR,
    "banners": BANNERS_DIR,
    "games-backup": BACKUP_DIR,
    "icons": ICONS_DIR,
    "config.json": CONFIG_FILE_DIR,
    "envar.json": ENVAR_DIR,
    "games.json": GAMES_JSON,
    "latest-games.json": LATEST_GAMES,
    "recent-run-files.json": RECENT_RUN_FILES,
    "categories.json": CATEGORIES_FILE,
    "custom-order.json": CUSTOM_ORDER,
    "presets.json": PRESETS_FILE,
    "filechooser_folders.json": FILECHOOSER_FOLDERS_FILE,
}

LEGACY_BACKUP_DIR_ITEMS = {
    "heroes": BANNERS_DIR,
}


def _parse_kv_file(path):
    data = {}
    try:
        with open(path, 'r', encoding='utf-8') as f:
            for line in f.read().splitlines():
                if '=' in line:
                    key, value = line.split('=', 1)
                    data[key.strip()] = value.strip().strip('"')
    except OSError:
        pass
    return data


def _parse_lines_file(path):
    try:
        with open(path, 'r', encoding='utf-8') as f:
            return [line.strip() for line in f if line.strip()]
    except OSError:
        return []


def _write_json_atomic(path, data):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    tmp_path = path + '.tmp'
    with open(tmp_path, 'w', encoding='utf-8') as f:
        json.dump(data, f, indent=4, ensure_ascii=False)
        f.flush()
        os.fsync(f.fileno())
    os.replace(tmp_path, path)


LEGACY_FORMAT_ITEMS = {
    'config.ini': (CONFIG_FILE_DIR, 'kv'),
    'envar.txt': (ENVAR_DIR, 'lines'),
    'latest-games.txt': (LATEST_GAMES, 'lines'),
    'categories.txt': (CATEGORIES_FILE, 'lines'),
}


def convert_legacy_format_file(old_path, new_path, kind):
    data = _parse_kv_file(old_path) if kind == 'kv' else _parse_lines_file(old_path)
    _write_json_atomic(new_path, data)
