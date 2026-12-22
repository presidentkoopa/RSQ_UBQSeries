# Structure lane: python sl_drop.py <build> <new build> <pack>... : a copy of a build folder in structlane without those packs (the rotation's are used); first pack "only": with nothing but the ones after it
import sys, os, shutil
SL = os.path.dirname(os.path.abspath(__file__)); a, b = (os.path.join(SL, x) for x in sys.argv[1:3]); os.makedirs(b, exist_ok=True)
for f in os.listdir(a):
    if (f in sys.argv[4:]) if sys.argv[3] == 'only' else (f not in sys.argv[3:]): shutil.copyfile(os.path.join(a, f), os.path.join(b, f))
print(b, len(os.listdir(b)))
