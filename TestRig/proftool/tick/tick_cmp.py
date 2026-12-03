#!/usr/bin/env python3
"""TEST ONLY. tick_cmp.py <dir of built pk3s>: puts the OLD lookups beside the NEW kept objects (rewrites the pk3s in place).
Every answer the new code takes from a kept object is compared with what the old code would have got at that moment
(a fresh lookup by name: the same object, and the same value), counted by RSQChk (00_RSQChk.pk3)."""
import sys, zipfile, os, re, glob
def sub1(t, old, new, f):
    assert t.count(old) == 1, ('anchor', f, old[:70], t.count(old))
    return t.replace(old, new)
def patch(name, t):
    base = name.rsplit('/', 1)[-1]
    if base.endswith('cvkeep.zs'):
        P = re.search(r'class (\w+)_CvKeep', t).group(1)
        t = sub1(t, '		if (ok) return k.gCv[i];',
            '		if (ok) { let o = CVar.FindCVar(n); RSQChk.Check("%s.Find", k.gCv[i] == o && (!o || o.GetString() == k.gCv[i].GetString()), String.Format("%%s", n)); return k.gCv[i]; }' % P, name)
        t = sub1(t, '		if (ok && k.uCv[col * MAXPLAYERS + pn]) return k.uCv[col * MAXPLAYERS + pn];',
            '		if (ok && k.uCv[col * MAXPLAYERS + pn]) { let o = CVar.GetCVar(n, p); let kc = k.uCv[col * MAXPLAYERS + pn]; RSQChk.Check("%s.Get", kc == o && (!o || o.GetString() == kc.GetString()), String.Format("%%s p%%d", n, pn)); return kc; }' % P, name)
    if base.endswith('cvkeep.zs'):
        t = sub1(t, '		if (ok && k.hObj[i] && k.hTic[i] == level.maptime) return k.hObj[i];',
            '		if (ok && k.hObj[i] && k.hTic[i] == level.maptime) { RSQChk.Check("%s.Handler", k.hObj[i] == EventHandler.Find(c), String.Format("%%s", n)); return k.hObj[i]; }' % P, name)
    if base == 'rig.zs':
        t = sub1(t, '		if (rlVal[r] == 0) rlVal[r] = RegionLiveNow(pmo, r) ? 1 : 2;\n		return rlVal[r] == 1;',
            '		if (rlVal[r] == 0) rlVal[r] = RegionLiveNow(pmo, r) ? 1 : 2;\n		RSQChk.Check("Rig.RegionLive", (rlVal[r] == 1) == RegionLiveNow(pmo, r), String.Format("r%d", r));\n		return rlVal[r] == 1;', name)
        t = sub1(t, '		if (ok) return cvPtr[i];',
            '		if (ok) { let o = CVar.GetCVar(n, p); RSQChk.Check("Rig.CvC", cvPtr[i] == o && (!o || o.GetString() == cvPtr[i].GetString()), String.Format("%s", n)); return cvPtr[i]; }', name)
        t = sub1(t, '			cR[r] = NumC(nmR[r], p, RSQTR_Region.DR[r]) * reach;',
            '			cR[r] = NumC(nmR[r], p, RSQTR_Region.DR[r]) * reach;\n'
            '			{ double rch = Num("rsqtr_reach", p, 1.0) * BodyScale(p); let oc = CVar.GetCVar(String.Format("rsqtr_r%d_f", r), p); double of = oc ? oc.GetFloat() : RSQTR_Region.DF[r];'
            ' oc = CVar.GetCVar(String.Format("rsqtr_r%d_l", r), p); double ol = oc ? oc.GetFloat() : RSQTR_Region.DL[r];'
            ' oc = CVar.GetCVar(String.Format("rsqtr_r%d_u", r), p); double ou = oc ? oc.GetFloat() : RSQTR_Region.DU[r];'
            ' oc = CVar.GetCVar(String.Format("rsqtr_r%d_rad", r), p); double orr = (oc ? oc.GetFloat() : RSQTR_Region.DR[r]) * rch;'
            ' RSQChk.Check("Rig.Settings", of == cF[r] && ol == cL[r] && ou == cU[r] && orr == cR[r], String.Format("r%d", r)); }', name)
        t = sub1(t, '		double k = BodyScaleC(pmo.player);',
            '		double k = BodyScaleC(pmo.player);\n		{ double eye = (CVar.GetCVar("rsqtr_eye_m", pmo.player) ? CVar.GetCVar("rsqtr_eye_m", pmo.player).GetFloat() : 0); RSQChk.Check("Rig.BodyScale", k == (eye > 0.8 ? clamp(eye / REF_EYE, 0.7, 1.3) : 1.0)); }', name)
    if base == 'killrewards.zs':
        t = sub1(t, '		int life = cvLife ? cvLife.GetInt() : 7;',
            '		int life = cvLife ? cvLife.GetInt() : 7;\n		{ let o = CVar.FindCVar("rsqgb_kr_life"); RSQChk.Check("KR.life", life == (o ? o.GetInt() : 7) && o == cvLife); }', name)
        t = sub1(t, '			double reach = MagnetC() * 34.0;',
            '			double reach = MagnetC() * 34.0;\n			{ let o = CVar.FindCVar("rsqgb_kr_magnet"); RSQChk.Check("KR.magnet", reach == max(0.0, o ? o.GetFloat() : 2.0) * 34.0 && o == cvMagnet); }', name)
    return t
for f in glob.glob(os.path.join(sys.argv[1], '*.pk3')):
    if os.path.islink(f): continue
    zi = zipfile.ZipFile(f); tmp = f + '.tmp'; n = 0
    with zipfile.ZipFile(tmp, 'w', zipfile.ZIP_DEFLATED) as zo:
        for info in zi.infolist():
            d = zi.read(info.filename)
            if info.filename.endswith('.zs'):
                t = d.decode('latin-1'); t2 = patch(info.filename, t)
                if t2 != t: n += 1; d = t2.encode('latin-1')
            zo.writestr(info, d)
    zi.close(); os.replace(tmp, f); print(os.path.basename(f), n, 'files patched')
