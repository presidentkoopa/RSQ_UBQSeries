# ncheck.py <name> <pk3>...: scripts compiled on the hidden desktop with -norun, no map; own engine copy
import sys,os,re,glob
sys.path.insert(0,'D:/DOOMWORK/RS_Engine_build'); import hid
R='D:/DOOMWORK/lanes/companion_check'; E=R+'/'+os.environ.get('ENG','shared2'); n=sys.argv[1]; W=R+'/'+n; os.makedirs(W,exist_ok=True)
pass
a=[E+'/qzdoom.exe','-norun','-errorlog',n,'-iwad','E:/DOOMWork/doom2.wad','-config',W+'/t.ini','-savedir',W,'-file']+sys.argv[2:]+['-nosound','-nostartscreen','+voice_enable','0','+voice_mode','0','+vr_mode','0','+vid_fullscreen','0']
L0=E+'/log-'+n+'.txt'
if os.path.exists(L0): os.remove(L0)
r=hid.Run(a,E).wait(25); print('PASS' if r=='exit 1337' else 'FAIL',r)
for f in [E+'/log-'+n+'.txt']:
    L=open(f,errors='replace').read().split('\n'); print(os.path.basename(f),len(L),'lines')
    hit=[l for l in L if re.search(r'rror|nable|nknown|abort|arning',l) and 'errorlog' not in l]
    print('\n'.join(x[:260] for x in hit[:40]) or 'no error or warning lines')
