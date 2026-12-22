#!/bin/bash
# build.sh <out dir> <folder>...: pack mods into a scratch folder (never into the repo's pk3/), named as the rotation names them
out=$(realpath -m $1); shift; mkdir -p $out; cd /home/claude/rsq_ubqseries
python3 - "$out" "$@" <<'P'
import sys,os,importlib.util
sys.argv0=sys.argv; out=sys.argv[1]; mods=sys.argv[2:]
sys.argv=['build_all.py']; sp=importlib.util.spec_from_file_location('b','tools/build_all.py'); b=importlib.util.module_from_spec(sp); sp.loader.exec_module(b); b.OUT=out
for m in mods: b.build(m)
P
[ -e $out/RSQ_Environment.pk3 ] && mv $out/RSQ_Environment.pk3 $out/RSQ_Environment_FIELD_EXPERIMENTAL.pk3; [ -e $out/RSQ_FnF.pk3 ] && mv $out/RSQ_FnF.pk3 $out/RSQ_FnF_FIELD_EXPERIMENTAL.pk3; ls -la $out
