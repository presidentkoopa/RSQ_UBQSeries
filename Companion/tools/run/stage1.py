# stage1.py hall|more [one=<scene>] --go: a stage of notes/TEST_PLAN.md, hidden and silent, on this lane's own copy of the engine. ONLY ON THE OWNER'S WORD
import sys,os,re,shutil
sys.path.insert(0,'D:/DOOMWORK/RS_Engine_build'); import hid
R='D:/DOOMWORK/lanes/companion_check'; E=R+'/next'; T=sys.argv[1]; tag={'hall':'HALL','more':'MORE'}[T]; W=R+'/stage1_'+T; os.makedirs(W,exist_ok=True)
L=E+'/log-'+T+'.txt'
if os.path.exists(L) and not any(x.startswith('one=') for x in sys.argv): os.remove(L)
con=' '.join(l.strip() for l in open('D:/DOOMWORK/lanes/companion_map/Companion/tools/test'+T+'/console.txt',encoding='utf-8') if not l.startswith('//') and l.strip())
P='D:/DOOMWORK/RS_Survival_PLAY_3'; G=R+'/guns3'
a=[E+'/qzdoom.exe','-iwad','E:/DOOMWork/doom2.wad','-config',W+'/t.ini','-savedir',W,'-file']+[P+'/HideousDestructor_5.0.1a.pk3',P+'/RS_HideousVR.pk3',P+'/RS_HideousHands.pk3','D:/DOOMWORK/RSQ_UBQSeries-main/pk3/RSQ_Controls.pk3',G+'/RSQ_Companion.pk3',P+'/RS_HideousCompanion.pk3',G+'/RSQ_Companion_HDGuns.pk3',G+'/test'+T+'.pk3','-nosound','-nostartscreen',
 '+voice_enable','0','+voice_mode','0','+vr_mode','0','+vid_fullscreen','0','+vid_vsync','0','+cl_capfps','1','+win_w','960','+win_h','600','+i_pauseinbackground','0','+vid_activeinbackground','1','+wipetype','0','+sv_cheats','1','-skill','4','+rngseed','1','+screenshot_dir',W,'+enablescriptscreenshot','1','+rsqct_layout_asked','490588885','+rsqct_train_asked','1','+rsqct_hud_asked','1','+rsqct_offer_gen','2','+map','RSQCLASS','+'+con]
one=[x[4:] for x in sys.argv if x.startswith('one=')]
if one: a[-1]=a[-1].replace('rsqth 1','rsqth 1%02d'%int(one[0])).replace('rsqtm 1','rsqtm 1%02d'%int(one[0])).replace('logfile '+T,'logfile '+T+one[0]); L=E+'/log-'+T+one[0]+'.txt'; W=W+'_'+one[0]; os.makedirs(W,exist_ok=True); a[a.index('-config')+1]=W+'/t.ini'; a[a.index('-savedir')+1]=W
if one and os.path.exists(L): os.remove(L)
if '--go' not in sys.argv: print(a[-1]); sys.exit('not started: --go only on a turn')
import time
g=hid.Run(a,E); t0=time.time(); r='TIMED OUT'
while time.time()-t0<1200:
    r=g.wait(0.01) if False else None
    if any(l.startswith('## HOLD') and ('OWNER' in l.upper() or not os.environ.get('MYTURN')) for l in open('D:/DOOMWORK/lanes/TEST_BOARD.md',encoding='utf-8',errors='replace')) and time.time()-t0<1140: hid.k.TerminateProcess(g.pi.p,2); r='BROKEN OFF: the board says hold'; break
    if hid.k.WaitForSingleObject(g.pi.p,1000)==0: r=g.wait(1); break
    if os.path.exists(L) and time.time()-max(os.path.getmtime(L),t0)>90: hid.k.TerminateProcess(g.pi.p,2); r='STUCK: nothing in the log for 30 s'; break
    if os.path.exists(L) and 'VM execution aborted' in open(L,errors='replace').read()[-1500:]: hid.k.TerminateProcess(g.pi.p,2); r='STUCK'; break
    if os.path.exists(L) and tag+' END' in open(L,errors='replace').read()[-4000:]: time.sleep(2); hid.k.TerminateProcess(g.pi.p,0); r='ended by itself'; break
else: hid.k.TerminateProcess(g.pi.p,1)
import ctypes as C
from ctypes import wintypes as Wt
hid.k.GetProcessTimes.argtypes=[Wt.HANDLE]+[C.POINTER(C.c_ulonglong)]*4; q=[C.c_ulonglong() for _ in range(4)]; hid.k.GetProcessTimes(g.pi.p,*[C.byref(x) for x in q])
print(r,int(time.time()-t0),'s; processor time used %.0f s'%((q[2].value+q[3].value)/1e7))
if os.path.exists(L): shutil.copy(L,W+'/log.txt')
t=open(L,errors='replace').read() if os.path.exists(L) else 'NO LOG'
print('\n'.join(x[:330] for x in t.split('\n') if re.search(r'HALL |MORE |RSQCO TAC the|TAC cost|TAC longest|VM exec|rror|abort|NO LOG',x)))
