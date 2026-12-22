"""build_to.py <out folder> <mod folder>...: builds those packs into a folder of their own (tools/build_all.py's build). The
shared-core check is not run: it calls a drift what tools/cvkeep changed in the throw copies (one debug line)."""
import sys, os
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
import build_all as b
b.OUT = os.path.abspath(sys.argv[1]); os.makedirs(b.OUT, exist_ok=True)
for m in sys.argv[2:]: b.build(m)
