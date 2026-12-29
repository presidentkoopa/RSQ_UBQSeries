import zipfile,os
R='D:/DOOMWORK/lanes/companion_check/guns3/'; W='D:/DOOMWORK/lanes/companion_map/'
def pack(out,src,skip):
    z=zipfile.ZipFile(out,'w',zipfile.ZIP_DEFLATED); n=0
    for d,_,fs in os.walk(src):
        for q in fs:
            p=os.path.join(d,q).replace('\\','/'); r=p[len(src):]
            if r.split('/')[0] in skip or r.endswith(('.py','.sh','.pk3')) or r.startswith('console') or r=='HANDOFF.md': continue
            z.write(p,r); n+=1
    z.close(); print(out,n,os.path.getsize(out)//1000,'kB')
pack(R+'RSQ_Companion.pk3',W+'Companion/',('tools','notes','renders')); pack(R+'RSQ_Companion_HDGuns.pk3',W+'CompanionHD/',('tools','.gitignore')); pack(R+'testhall.pk3',W+'Companion/tools/testhall/',())
pack(R+'testmore.pk3',W+'Companion/tools/testmore/',('PLAN.md',))
pack(R+'testtac.pk3',W+'Companion/tools/testtac/',())
