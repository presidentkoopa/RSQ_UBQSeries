# mkbd.py <out dir>: his BD22 VR pack with the changed scripts of bdr/src in it (the models untouched, as packed)
import zipfile,sys,os,subprocess
out=sys.argv[1]; src='/home/claude/bdr/src'; base='/home/claude/rig/data/1.2_BD22_VR-Reloaded_3.0.6.6.pk3'
g=lambda *a: subprocess.run(['git','-C','/home/claude/bdr',*a],capture_output=True,text=True).stdout.splitlines()
ch=list(set(g('diff','--name-only','099dbffb0fd3c4b7b51965454dc849284966248f')+g('ls-files','-o','--exclude-standard')))
ch=sorted(c[4:] for c in ch if c.startswith('src/')); zi=zipfile.ZipFile(base); o=os.path.join(out,os.path.basename(base)); zo=zipfile.ZipFile(o,'w',zipfile.ZIP_DEFLATED); s=set(ch)
for i in zi.infolist():
    if i.filename in s or i.is_dir(): continue
    zo.writestr(i.filename,zi.read(i),compress_type=zipfile.ZIP_STORED if i.file_size>200000 else zipfile.ZIP_DEFLATED)
for c in ch: zo.write(os.path.join(src,c),c)
zo.close(); print(len(ch),'files changed'); print(' '.join(ch))
