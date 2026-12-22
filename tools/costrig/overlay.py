# overlay.py <dir of built packs> <out zip>: what differs from the rotation's packs, file by file
import zipfile,json,sys,os
man=json.load(open('/mnt/user-data/uploads/DOOMWork/_tools/claude_bridge_UZDXREMA/work/structlane/rotation_manifest.json'))
d,out=sys.argv[1:3]; zo=zipfile.ZipFile(out,'w',zipfile.ZIP_DEFLATED); idx={}
for b in sorted(os.listdir(d)):
    if not b.endswith('.pk3'): continue
    z=zipfile.ZipFile(os.path.join(d,b)); c={i.filename:i.CRC for i in z.infolist() if not i.is_dir()}; r=man[b]['crc']
    ch=[k for k in c if r.get(k)!=c[k]]; gone=[k for k in r if k not in c]
    idx[b]={'changed':ch,'gone':gone}
    for k in ch: zo.writestr(b+'/'+k,z.read(k))
    odd=[k for k in ch if not k.lower().endswith(('.zs','.zsc'))]
    print(b,len(ch),'changed; not script:',odd[:8],'; gone:',gone[:5])
zo.writestr('index.json',json.dumps(idx)); zo.close(); print(os.path.getsize(out))
