# mkstub.py <lighting pk3> <out dir>: TIMING-ONLY copies of the lighting pack, each with ONE shader function answering nothing at
# its top (rebuild lane 2026-12-21). They change the picture and are NEVER delivered: they say how many ms a part can give at most.
# On his PC each goes alone into work\structlane\lv_<name>\RSQ_GlowInTheDark_FIELD_EXPERIMENTAL.pk3 and is run with sl_job `still`.
import sys, zipfile, os
src, out = sys.argv[1:3]; z = zipfile.ZipFile(src); w = z.read('shaders/rsqne/world.fp').decode('latin-1')
def stub(t, sig, body):
    assert t.count(sig) == 1, sig; j = t.index('{', t.index(sig)) + 1; return t[:j] + '\n\t' + body + '\n' + t[j:]
V = {'lv_base': w,
     'lv_open': stub(w, 'bool RF_Opening(vec2 cat, out float zs, out float zl)\n', 'zs = -1.0e6; zl = 1.0e6; if (cat.x > -1.0e9) return false;'),
     'lv_ledge': stub(w, 'float RF_LedgeAt(vec2 nb, vec2 tg, bool top, float reach)\n', 'if (reach > -1.0e9) return 0.0;'),
     'lv_post': stub(w, 'vec3 RF_PostLight(vec3 n, float amount)\n', 'if (amount > -1.0e9) return vec3(0.0);'),
     'lv_flat': stub(w, 'float RF_FlatEdge(vec3 n, out vec3 c, float amount)\n', 'c = vec3(1.0); if (amount > -1.0e9) return 0.0;')}
for k, t in V.items():
    os.makedirs(os.path.join(out, k), exist_ok=True)
    with zipfile.ZipFile(os.path.join(out, k, 'RSQ_GlowInTheDark_FIELD_EXPERIMENTAL.pk3'), 'w', zipfile.ZIP_DEFLATED) as zo:
        for i in z.infolist():
            if not i.is_dir(): zo.writestr(i.filename, t.encode('latin-1') if i.filename == 'shaders/rsqne/world.fp' else z.read(i))
    print(k)
