# Structure lane: READ-ONLY look at the rotation. Writes only into work\structlane.
import zipfile, os, json, time, subprocess
ROT = r"D:\SteamLibrary\steamapps\Common\DooM VR\__CurrentRotationDONOTDELETE"
OUT = r"E:\DOOMWork\_tools\claude_bridge_UZDXREMA\work\structlane"
os.makedirs(OUT, exist_ok=True)
TXT = ('.zs', '.txt', '.md', '.fp', '.vp', '.glsl', '.dec', '.cfg', '.acs')
man = {}
zo = zipfile.ZipFile(os.path.join(OUT, 'rotation_text.zip'), 'w', zipfile.ZIP_DEFLATED)
for fn in sorted(os.listdir(ROT)):
    p = os.path.join(ROT, fn); st = os.stat(p)
    man[fn] = {'size': st.st_size, 'mtime': time.strftime('%Y-%m-%d %H:%M:%S', time.localtime(st.st_mtime)), 'crc': {}}
    if not fn.lower().endswith(('.pk3', '.zip')): continue
    z = zipfile.ZipFile(p)
    big = fn.startswith('RSQ_BDXMTiers')
    for i in z.infolist():
        if i.is_dir(): continue
        if not big: man[fn]['crc'][i.filename] = i.CRC
        base = os.path.basename(i.filename)
        if fn.startswith(('RSQ_', '4.01', '1.2_')) and not big and i.file_size < 3000000 and (base.lower().endswith(TXT) or '.' not in base or base.split('.')[0].isupper()) and not base.lower().endswith(('.png', '.ogg', '.wav', '.md3', '.lmp', '.fon2', '.jpg', '.obj', '.kvx', '.vox', '.flac', '.mp3')):
            zo.writestr(fn + '/' + i.filename, z.read(i))
zo.close()
json.dump(man, open(os.path.join(OUT, 'rotation_manifest.json'), 'w'))
for k, v in man.items(): print(v['mtime'], v['size'], k)
print(subprocess.run(['tasklist', '/FI', 'IMAGENAME eq qzdoom.exe'], capture_output=True, text=True).stdout)
