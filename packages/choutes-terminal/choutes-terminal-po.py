#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-or-later
"""ChoutesOS Terminal: the translations follow the new name.

Replaces the name Konsole with Terminal in every message of the .po files given (msgid and
msgstr alike, so they still match the strings in the code). A translation that keeps another
form of the name (Konsolessa, Konsolei, ...) is emptied, so English shows there instead.
Usage: choutes-terminal-po.py FILE.po...
"""
import re
import sys

WORD = re.compile(r"\bKonsole\b(?!::)")
STR_LINE = re.compile(r'^(msgctxt|msgid|msgid_plural|msgstr(\[\d+\])?)\s+"')


def fix_entry(entry):
    lines = entry.split("\n")
    out, key = [], None
    for line in lines:
        m = STR_LINE.match(line)
        if m:
            key = m.group(1)
        elif not line.startswith('"'):
            key = None
        if key and not line.startswith("#"):
            line = WORD.sub("Terminal", line)
        out.append(line)
    text = "\n".join(out)
    strs = re.findall(r'^(msgstr(?:\[\d+\])?)\s+"(.*)"((?:\n".*")*)', text, re.M)
    if any("Konsol" in a + b for _, a, b in strs) and not re.search(r'^msgid ""\n(?!")', text, re.M):
        text = re.sub(r'^(msgstr(?:\[\d+\])?)\s+".*"(?:\n".*")*', r'\1 ""', text, flags=re.M)
    return text


def message_key(entry):
    """(msgctxt, msgid) of an active message, None for the rest."""
    body = [l for l in entry.split("\n") if not l.startswith("#")]
    if not any(l.startswith("msgid ") for l in body):
        return None
    key, part = {"msgctxt": "", "msgid": ""}, None
    for l in body:
        m = re.match(r'^(msgctxt|msgid|msgid_plural|msgstr\S*)\s+"(.*)"$', l)
        if m:
            part = m.group(1)
            if part in key:
                key[part] = m.group(2)
        elif l.startswith('"') and part in key:
            key[part] += l[1:-1]
    return (key["msgctxt"], key["msgid"])


def main():
    for path in sys.argv[1:]:
        with open(path, encoding="utf-8") as f:
            data = f.read()
        # msgfmt refuses a message defined twice: keep the first when the new name makes
        # two messages the same (same context and text).
        entries, seen = [], set()
        for entry in data.split("\n\n"):
            entry = fix_entry(entry)
            key = message_key(entry)
            if key is not None and key in seen:
                continue
            seen.add(key)
            entries.append(entry)
        fixed = "\n\n".join(entries)
        if fixed != data:
            with open(path, "w", encoding="utf-8") as f:
                f.write(fixed)


if __name__ == "__main__":
    main()
