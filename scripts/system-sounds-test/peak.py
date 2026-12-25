import sys, wave, array
w = wave.open(sys.argv[1]); a = array.array('h', w.readframes(w.getnframes()))
print(max((abs(x) for x in a), default=0))
