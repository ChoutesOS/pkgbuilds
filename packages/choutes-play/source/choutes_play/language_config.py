import json
import locale
import gettext

from choutes_play.path_manager import *

MIN_TRANSLATION_PERCENT = 70

# Names of the languages Choutes Play can be shown in, by locale code.
LANG_NAMES = {
    "af": "Afrikaans",
    "am": "Amharic",
    "ar": "Arabic",
    "az": "Azerbaijani",
    "be": "Belarusian",
    "bg": "Bulgarian",
    "bn": "Bengali",
    "bs": "Bosnian",
    "ca": "Catalan",
    "cs": "Czech",
    "cy": "Welsh",
    "da": "Danish",
    "de": "German",
    "el": "Greek",
    "en_US": "English",
    "eo": "Esperanto",
    "es": "Spanish",
    "et": "Estonian",
    "eu": "Basque",
    "fa": "Persian",
    "fi": "Finnish",
    "fil": "Filipino",
    "fr": "French",
    "ga": "Irish",
    "gl": "Galician",
    "gu": "Gujarati",
    "he": "Hebrew",
    "hi": "Hindi",
    "hr": "Croatian",
    "ht": "Haitian Creole",
    "hu": "Hungarian",
    "hy": "Armenian",
    "id": "Indonesian",
    "is": "Icelandic",
    "it": "Italian",
    "ja": "Japanese",
    "jv": "Javanese",
    "ka": "Georgian",
    "kk": "Kazakh",
    "km": "Khmer",
    "kn": "Kannada",
    "ko": "Korean",
    "ku": "Kurdish (Kurmanji)",
    "ky": "Kyrgyz",
    "lo": "Lao",
    "lt": "Lithuanian",
    "lv": "Latvian",
    "mg": "Malagasy",
    "mi": "Maori",
    "mk": "Macedonian",
    "ml": "Malayalam",
    "mn": "Mongolian",
    "mr": "Marathi",
    "ms": "Malay",
    "mt": "Maltese",
    "my": "Burmese",
    "nb": "Norwegian (Bokmål)",
    "ne": "Nepali",
    "nl": "Dutch",
    "nn": "Norwegian (Nynorsk)",
    "pa": "Punjabi",
    "pl": "Polish",
    "ps": "Pashto",
    "pt": "Portuguese (Portugal)",
    "pt_BR": "Portuguese (Brazil)",
    "ro": "Romanian",
    "ru": "Russian",
    "sd": "Sindhi",
    "si": "Sinhala",
    "sk": "Slovak",
    "sl": "Slovenian",
    "so": "Somali",
    "sq": "Albanian",
    "sr": "Serbian",
    "sv": "Swedish",
    "sw": "Swahili",
    "ta": "Tamil",
    "te": "Telugu",
    "tg": "Tajik",
    "th": "Thai",
    "tk": "Turkmen",
    "tl": "Tagalog",
    "tr": "Turkish",
    "tt": "Tatar",
    "ug": "Uyghur",
    "uk": "Ukrainian",
    "ur": "Urdu",
    "uz": "Uzbek",
    "vi": "Vietnamese",
    "xh": "Xhosa",
    "yi": "Yiddish",
    "zh_CN": "Chinese (Simplified)",
    "zh_TW": "Chinese (Traditional)",
    "zu": "Zulu",
}



def get_system_locale():
    lang = os.environ.get('LANG') or os.environ.get('LC_MESSAGES')
    if lang:
        return lang.split('.')[0]

    try:
        loc = locale.getdefaultlocale()[0]
        if loc:
            return loc
    except Exception:
        pass

    return 'en_US'


def get_language_from_config():
    if os.path.exists(CONFIG_FILE_DIR):
        try:
            with open(CONFIG_FILE_DIR, 'r', encoding='utf-8') as f:
                return json.load(f).get('language')
        except (OSError, json.JSONDecodeError):
            return None
    return None


lang = get_language_from_config()
if not lang:
    lang = get_system_locale()

_SOURCE_LANGUAGES_DIR = os.path.join(CHOUTES_PLAY_SOURCE_ROOT, 'languages')

LOCALE_DIR = (
    _SOURCE_LANGUAGES_DIR
    if os.path.isdir(_SOURCE_LANGUAGES_DIR)
    else PathManager.system_data('locale')
)


def find_mo_file(locale_dir, lang_code, domain):
    for candidate in (
        os.path.join(locale_dir, lang_code, 'LC_MESSAGES', f'{domain}.mo'),
        os.path.join(locale_dir, lang_code, f'{domain}.mo'),
    ):
        if os.path.isfile(candidate):
            return candidate


def count_mo_entries(mo_path):
    try:
        with open(mo_path, 'rb') as f:
            translation = gettext.GNUTranslations(f)
    except OSError:
        return None
    return len([k for k in translation._catalog if k != ''])


_completions_cache = {}


def get_translation_completions(locale_dir, domain):
    key = (locale_dir, domain)
    if key not in _completions_cache:
        _completions_cache[key] = scan_translation_completions(locale_dir, domain)
    return dict(_completions_cache[key])


def scan_translation_completions(locale_dir, domain):
    counts = {}
    for lang_code in os.listdir(locale_dir):
        mo_path = find_mo_file(locale_dir, lang_code, domain)
        if mo_path:
            counts[lang_code] = count_mo_entries(mo_path)

    total = max(counts.values(), default=0)
    if not total:
        return {}
    return {lang_code: count / total * 100.0 for lang_code, count in counts.items()}


def setup_gettext(domain):
    mo_path = find_mo_file(LOCALE_DIR, lang, domain) if lang else None
    if not mo_path and lang and '_' in lang:
        # A system locale such as ru_RU usually has no catalog of its own; fall back to ru.
        mo_path = find_mo_file(LOCALE_DIR, lang.split('_')[0], domain)
    if mo_path:
        with open(mo_path, 'rb') as f:
            translation = gettext.GNUTranslations(f)
        translation.install()
        return translation.gettext
    translation = gettext.NullTranslations()
    translation.install()
    return translation.gettext