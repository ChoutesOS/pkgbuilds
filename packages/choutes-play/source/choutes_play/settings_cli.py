#!/usr/bin/python3
"""Read and change Choutes Play settings for the ChoutesOS Settings app.

choutes-play --settings-get
    Prints one JSON object: the version, every setting the Settings page shows,
    the choices for the lists, the global environment variables, the size of the
    logs and which optional tools are installed.

choutes-play --settings-set KEY=VALUE [KEY=VALUE ...]
    Saves the given settings and applies what they change outside the config
    file (the autostart entry). A running Choutes Play window picks the change
    up by itself. Booleans take true or false. "environment" takes a JSON list
    of "NAME=value" strings. Prints the new state like --settings-get.

choutes-play --clear-logs
    Deletes the game logs and prints the new state.

Exit status 0 on success, 2 for an unknown key or a bad value (nothing is saved).
"""
import json
import os
import shutil
import sys

from choutes_play.config_manager import ConfigManager
from choutes_play.core import (LATEST_RUNNERS, get_gpus, list_installed_runners, load_json_file, save_json_file,
                               write_autostart_file)
from choutes_play.language_config import LANG_NAMES, LOCALE_DIR, MIN_TRANSLATION_PERCENT, get_translation_completions
from choutes_play.path_manager import ENVAR_DIR, GAMEMODERUN, LOGS_DIR, MANGOHUD_DIR, VERSION

BOOL_KEYS = (
    # Choutes Play
    "gamepad-navigation", "auto-close-on-launch", "autostart-enabled", "system-tray",
    "minimized-startup-enabled", "mono-icon", "auto-create-shortcuts", "splash-window-enabled",
    "automatic-updates", "steamgriddb-enabled", "whats-new-enabled",
    # Defaults for new games
    "mangohud", "gamemode", "discord-rpc-enabled", "no-sleep-enabled", "cloud-saves", "sdl-enabled",
    "wayland", "wow64",
)
TEXT_KEYS = ("default-prefix", "steamgriddb-api-key")
CHOICE_KEYS = ("language", "startup-window-size", "default-runner", "default-runtime", "gpu")

STARTUP_WINDOW_SIZES = (("None", "Default size"), ("Remember", "Remember size"),
                        ("Maximized", "Maximized"), ("Fullscreen", "Fullscreen"))
RUNTIMES = (("umu-steamrt4", "SteamRT4"), ("umu-sniper", "Sniper"), ("umu-soldier", "Soldier"),
            ("umu-scout", "Scout"), ("disable-runtime", "Disabled"))


class BadValue(Exception):
    pass


def language_choices():
    langs = [("en_US", "English")]
    if os.path.isdir(LOCALE_DIR):
        for code, completion in get_translation_completions(LOCALE_DIR, "choutes-play").items():
            if code != "en_US" and completion >= MIN_TRANSLATION_PERCENT:
                langs.append((code, LANG_NAMES.get(code, code)))
    return sorted(langs, key=lambda item: item[1])


def runner_choices():
    runners = [("Choutes Proton", "Choutes Proton")]
    runners += [(runner_id, f"{name} Latest") for runner_id, name in LATEST_RUNNERS]
    try:
        runners += [(runner_id, f"{name} (Flatpak)" if flatpak else name)
                    for runner_id, name, flatpak in list_installed_runners()]
    except OSError:
        pass
    return runners


def gpu_choices():
    try:
        gpus = get_gpus()
    except Exception:
        gpus = []
    return [("", "Default")] + [(gpu["slot"], gpu["name"]) for gpu in gpus]


def choices():
    return {
        "language": language_choices(),
        "startup-window-size": list(STARTUP_WINDOW_SIZES),
        "default-runner": runner_choices(),
        "default-runtime": list(RUNTIMES),
        "gpu": gpu_choices(),
    }


def dir_size(path):
    total = 0
    for dirpath, _dirs, files in os.walk(path):
        for name in files:
            try:
                total += os.path.getsize(os.path.join(dirpath, name))
            except OSError:
                pass
    return total


def state():
    cfg = ConfigManager().config
    values = {key: cfg.get(key) == "True" for key in BOOL_KEYS}
    values.update({key: str(cfg.get(key, "")).strip('"') for key in TEXT_KEYS + CHOICE_KEYS})
    lists = choices()
    langs = [i for i, _label in lists["language"]]
    if values["language"] not in langs:
        # The first run stores the system locale, which may have no catalog of its own.
        base = values["language"].split(".")[0].split("_")[0]
        values["language"] = base if base in langs else "en_US"
    return {
        "version": VERSION,
        "values": values,
        "choices": {key: [{"id": i, "label": label} for i, label in items] for key, items in lists.items()},
        "defaults": {"default-runner": "Choutes Proton", "default-runtime": "umu-steamrt4", "gpu": ""},
        "environment": [v for v in load_json_file(ENVAR_DIR, []) if isinstance(v, str) and v.strip()],
        "logs_size": dir_size(LOGS_DIR) if os.path.isdir(LOGS_DIR) else 0,
        "available": {
            "mangohud": bool(MANGOHUD_DIR) and os.path.exists(MANGOHUD_DIR),
            "gamemode": (bool(GAMEMODERUN) and os.path.exists(GAMEMODERUN)) or os.path.exists("/usr/games/gamemoderun"),
        },
    }


def parse(pairs):
    """Check every KEY=VALUE before anything is saved."""
    changes, environment = {}, None
    lists = None
    for pair in pairs:
        key, sep, value = pair.partition("=")
        if not sep:
            raise BadValue(f"expected KEY=VALUE, got {pair!r}")
        if key in BOOL_KEYS:
            if value.lower() not in ("true", "false"):
                raise BadValue(f"{key} takes true or false")
            changes[key] = value.lower() == "true"
        elif key in TEXT_KEYS:
            if key == "default-prefix" and not value.strip():
                raise BadValue("default-prefix cannot be empty")
            changes[key] = value.strip()
        elif key in CHOICE_KEYS:
            lists = lists or choices()
            ids = [i for i, _label in lists[key]]
            if value not in ids:
                raise BadValue(f"{key} has no choice {value!r}")
            changes[key] = value
        elif key == "environment":
            try:
                environment = json.loads(value)
            except json.JSONDecodeError:
                raise BadValue("environment takes a JSON list of NAME=value strings")
            if not isinstance(environment, list) or not all(isinstance(v, str) for v in environment):
                raise BadValue("environment takes a JSON list of NAME=value strings")
            for v in environment:
                if v.strip() and ("=" not in v or not v.split("=", 1)[0].strip()):
                    raise BadValue(f"environment entry {v!r} is not NAME=value")
            environment = [v.strip() for v in environment if v.strip()]
        else:
            raise BadValue(f"unknown setting {key!r}")
    return changes, environment


def apply(changes, environment):
    if changes:
        cfg = ConfigManager()
        for key, value in changes.items():
            cfg.set_value(key, value)
        cfg.save_config()
        if {"autostart-enabled", "minimized-startup-enabled"} & changes.keys():
            write_autostart_file(cfg.config.get("autostart-enabled") == "True",
                                 cfg.config.get("minimized-startup-enabled") == "True")
    if environment is not None:
        save_json_file(environment, ENVAR_DIR)


def main(argv):
    if not argv or argv[0] not in ("--settings-get", "--settings-set", "--clear-logs"):
        print(__doc__, file=sys.stderr)
        return 2
    if argv[0] == "--settings-set":
        try:
            apply(*parse(argv[1:]))
        except BadValue as e:
            print(f"choutes-play: {e}", file=sys.stderr)
            return 2
    elif argv[0] == "--clear-logs":
        shutil.rmtree(LOGS_DIR, ignore_errors=True)
    json.dump(state(), sys.stdout, ensure_ascii=False)
    sys.stdout.write("\n")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
