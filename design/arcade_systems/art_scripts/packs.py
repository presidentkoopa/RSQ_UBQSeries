import zipfile,struct,sys,collections,re,json
U='/mnt/user-data/uploads/'
for f in ['Compendium_MegaWAD_SuperMix_MAINFILE-v1.pk3','RAMP2022-BUILD-737.pk3','Unfamiliar_Ultimate_Edition.pk3']:
    try:
        z=zipfile.ZipFile(U+f);L=z.infolist()
        print('##',f,len(L),'entries');print(' top',collections.Counter(i.filename.split('/')[0].lower() if '/' in i.filename else '(root)' for i in L).most_common(16))
        mp=[i.filename for i in L if i.filename.lower().startswith('maps/') and not i.is_dir()];print(' maps/',len(mp),mp[:6],mp[-3:]);print(' root',[i.filename for i in L if '/' not in i.filename][:60])
        w=[i.filename for i in L if i.filename.lower().endswith('.wad') and not i.filename.lower().startswith('maps/')];print(' nested wads',len(w),w[:8])
    except Exception as e: print('##',f,type(e).__name__,e,open(U+f,'rb').read(4))
d=open(U+'Valiant_VaccinatedEdition.wad','rb').read();n,o=struct.unpack_from('<ii',d,4);nm=[d[o+16*i+8:o+16*i+16].split(b'\0')[0].decode('latin1') for i in range(n)];print('## valiant',d[:4],n,[x for x in nm if re.match(r'(MAP\d\d|E\dM\d)$',x)],[x for x in nm if x in('MAPINFO','ZMAPINFO','UMAPINFO','DEHACKED','BEHAVIOR','TEXTMAP')][:10])
