#!/usr/bin/python3
# A music player on the session bus (MPRIS) with an album picture on the web, like Spotify.
import sys, dbus, dbus.service, dbus.mainloop.glib
from gi.repository import GLib
ART = sys.argv[1]
I1, I2, P = "org.mpris.MediaPlayer2", "org.mpris.MediaPlayer2.Player", "org.freedesktop.DBus.Properties"
class Player(dbus.service.Object):
    def props(self, iface):
        if iface == I1:
            return {"Identity": "Spotify", "DesktopEntry": "spotify", "CanQuit": False, "CanRaise": False,
                    "HasTrackList": False, "SupportedUriSchemes": dbus.Array([], "s"), "SupportedMimeTypes": dbus.Array([], "s")}
        return {"PlaybackStatus": "Playing", "Metadata": dbus.Dictionary({
                    "mpris:trackid": dbus.ObjectPath("/com/spotify/track/1"),
                    "xesam:title": "Frizk Fundamentals!", "xesam:artist": dbus.Array(["Frizk"], "s"),
                    "xesam:album": "Test", "mpris:length": dbus.Int64(120000000), "mpris:artUrl": ART}, "sv"),
                "Position": dbus.Int64(6000000), "Rate": 1.0, "Volume": 1.0, "MinimumRate": 1.0, "MaximumRate": 1.0,
                "CanGoNext": True, "CanGoPrevious": True, "CanPlay": True, "CanPause": True, "CanSeek": True, "CanControl": True,
                "LoopStatus": "None", "Shuffle": False}
    @dbus.service.method(P, in_signature="ss", out_signature="v")
    def Get(self, i, n): return self.props(i)[n]
    @dbus.service.method(P, in_signature="s", out_signature="a{sv}")
    def GetAll(self, i): return self.props(i)
    @dbus.service.method(P, in_signature="ssv")
    def Set(self, i, n, v): pass
    @dbus.service.signal(P, signature="sa{sv}as")
    def PropertiesChanged(self, i, c, x): pass
    @dbus.service.method(I2)
    def PlayPause(self): pass
    @dbus.service.method(I2)
    def Next(self): pass
    @dbus.service.method(I2)
    def Previous(self): pass
dbus.mainloop.glib.DBusGMainLoop(set_as_default=True)
bus = dbus.SessionBus()
name = dbus.service.BusName("org.mpris.MediaPlayer2.spotify", bus)
p = Player(bus, "/org/mpris/MediaPlayer2")
GLib.timeout_add(3000, lambda: (p.PropertiesChanged(I2, {"Metadata": p.props(I2)["Metadata"]}, []), False)[1])
GLib.MainLoop().run()
