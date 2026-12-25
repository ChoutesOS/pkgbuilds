#!/usr/bin/env python3
"""Drives the screen, the pointer and the keyboard of the test VM through QEMU's QMP socket.

  qmp.py shot FILE.png         the screen as a PNG
  qmp.py move X Y              the pointer to X,Y (a USB tablet, so absolute)
  qmp.py push DX DY            the pointer pushed on by DX,DY a few times (a relative mouse), as
                               a hand pushes against the edge of the screen
  qmp.py click                 a left click where the pointer is
  qmp.py keys CHORD...         each chord pressed and released, e.g. meta_l+s esc
  qmp.py type TEXT             letters, digits, space and *
  qmp.py burst PREFIX N MS     N screenshots, one every MS milliseconds (PREFIX-1.png, ...)
"""
import json
import socket
import sys
import time

SOCKET = "/tmp/qmp.sock"
WIDTH, HEIGHT = 1600, 900


def command(stream, name, **arguments):
    stream.write(json.dumps({"execute": name, "arguments": arguments}) + "\n")
    stream.flush()
    while True:
        answer = json.loads(stream.readline())
        if "error" in answer:
            print(f"qmp {name}: {answer['error']}", file=sys.stderr)
            return answer
        if "return" in answer:
            return answer


def keys(stream, chord):
    command(stream, "send-key", keys=[{"type": "qcode", "data": k} for k in chord.split("+")], **{"hold-time": 80})
    time.sleep(0.15)


def main():
    connection = socket.socket(socket.AF_UNIX)
    connection.connect(SOCKET)
    stream = connection.makefile("rw")
    json.loads(stream.readline())
    command(stream, "qmp_capabilities")
    action, rest = sys.argv[1], sys.argv[2:]
    if action == "shot":
        command(stream, "screendump", filename=rest[0], format="png")
    elif action == "move":
        x, y = int(rest[0]), int(rest[1])
        events = [{"type": "abs", "data": {"axis": "x", "value": x * 32767 // (WIDTH - 1)}},
                  {"type": "abs", "data": {"axis": "y", "value": y * 32767 // (HEIGHT - 1)}}]
        command(stream, "input-send-event", events=events)
    elif action == "push":
        for _ in range(6):
            command(stream, "input-send-event", events=[
                {"type": "rel", "data": {"axis": "x", "value": int(rest[0])}},
                {"type": "rel", "data": {"axis": "y", "value": int(rest[1])}}])
            time.sleep(0.15)
    elif action == "click":
        button = rest[0] if rest else "left"
        for down in (True, False):
            command(stream, "input-send-event", events=[{"type": "btn", "data": {"down": down, "button": button}}])
            time.sleep(0.1)
    elif action == "keys":
        for chord in rest:
            keys(stream, chord)
    elif action == "burst":
        for n in range(int(rest[1])):
            command(stream, "screendump", filename="%s-%d.png" % (rest[0], n + 1), format="png")
            time.sleep(int(rest[2]) / 1000)
    elif action == "type":
        special = {" ": "spc", "*": "shift+8"}
        for character in rest[0]:
            keys(stream, special.get(character, character.lower()))
    else:
        sys.exit(f"unknown action {action}")


main()
