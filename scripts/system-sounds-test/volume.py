# Saves the volume of "Notification sounds" (media.role=event) as a user would with the
# slider: volume.py <percent> <mute 0|1>, or no arguments to print it.
import importlib.machinery, importlib.util, sys, time
loader = importlib.machinery.SourceFileLoader('fix', '/src/packages/choutes-plasma-theme/choutes-sounds-fix')
spec = importlib.util.spec_from_loader('fix', loader); fix = importlib.util.module_from_spec(spec); loader.exec_module(fix)
p = fix.Pulse(); p.wait_ready(); e = p.event_entry()
if len(sys.argv) > 2:
    p.write_event(e, int(fix.NORM * int(sys.argv[1]) / 100), int(sys.argv[2]))
    p.close(); time.sleep(1); p = fix.Pulse(); p.wait_ready(); e = p.event_entry()
print('   notification sounds:', 'none saved' if e is None else
      f'volume {100 * max(e.volume.values[:e.volume.channels] or [0]) // fix.NORM}% mute {e.mute}')
p.close()
