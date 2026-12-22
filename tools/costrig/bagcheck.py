# bagcheck.py: run in the rig folder. Writes bt/: BD22 VR and Distance Grab whose remembered inventory (bag.zs) compares EVERY answer with the engine's and prints SLBAG WRONG on a difference; VR reloading forced on.
import zipfile,sys,re
def rew(src,dst,fn):
    zi=zipfile.ZipFile(src); zo=zipfile.ZipFile(dst,'w')
    for i in zi.infolist():
        if i.is_dir(): continue
        d=zi.read(i); d2=fn(i.filename,d); zo.writestr(i.filename,d2,compress_type=zipfile.ZIP_STORED if len(d2)>200000 else zipfile.ZIP_DEFLATED)
    zo.close()
def fn(n,d):
    if n.endswith('/bag.zs'):
        s=d.decode()
        s=s.replace("	Inventory Find(int i, class<Inventory> c)\n	{\n","""	int asked, wrong;
	Inventory Find(int i, class<Inventory> c)
	{
		let r = Find2(i, c); let t = who && c ? who.FindInventory(c) : null; asked++;
		if (r != t) { wrong++; Console.Printf("SLBAG WRONG t%d slot %d %s", level.maptime, i, c.GetClassName()); }
		if (asked % 20000 == 0) Console.Printf("SLBAG asked %d wrong %d", asked, wrong);
		return r;
	}
	Inventory Find2(int i, class<Inventory> c)
	{
""")
        assert 'Find2' in s; return s.encode()
    if n.endswith('rsr/vreload.zs'):
        s=d.decode(); a="'rsr_reload', 0) == 1 && RSVR_VRHand.InVR(mo);\n	}\n\n	// 1.99x item 10"
        assert a in s; return s.replace(a,"'rsr_reload', 0) == 1;\n	}\n\n	// 1.99x item 10").encode()
    return d
for f in ('1.2_BD22_VR-Reloaded_3.0.6.6.pk3','RSQ_DistanceGrab.pk3'): rew('new/'+f,'bt/'+f,fn)
