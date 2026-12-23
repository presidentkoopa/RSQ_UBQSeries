"""TOOL ONLY. On the owner's PC (pc.py): unpacks shots.zip beside itself and renders every scene in it (show.py)."""
import glob, os, sys, zipfile
def main():
    W = os.environ['WORK']; d = os.path.join(W, 'shots'); os.makedirs(d, exist_ok=True); zipfile.ZipFile(os.path.join(W, sys.argv[1])).extractall(d); os.environ['WORK'] = d; sys.path.insert(0, W); import builtins, show; show.W = d + os.sep
    for f in sys.argv[2:]: sys.argv = ['show.py', f + '.json']; show.main(); print('shot', f, flush=True)
