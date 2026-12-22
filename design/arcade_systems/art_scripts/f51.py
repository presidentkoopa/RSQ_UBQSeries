from ex import *
import thin
c=Cv(W,H,'#050204');R='#ff3420';Wt='#fff4ec'
def T(s,x,y,k,t,sp,col,gl=.5,ce=False,cur=False):
    if ce:x-=(thin.width(s,k,t,sp)+(thin.adv(k,sp) if cur else 0))//2
    c.put(thin.line(s,k,t,sp,None,cur),int(x),int(y),col,gl)
for y in(40,176): c.rect(0,y,W,1,R,1,.6)
T('MACHINE',W//2,12,2,2,14,Wt,.7,True,True)
for j,s in enumerate(('ABCDEFGHI','JKLMNOPQR','STUVWXYZ.')): T(s,W//2,52+j*28,2.4,2,20,Wt,.6,True)
T('0123456789 :-!?/%',W//2,146,1.4,1,8,R,.6,True)
for j,(a,b,cl) in enumerate((('MAP 07 OF 28','ROUTE 5 PACKS','#5ad8ff'),('CREDITS 03','CONTINUE? 9','#ffd24a'),('SECRET FOUND','2 LEFT','#7aff7a'),('ROM CHECK','6 OF 6 GOOD','#ff9a4a'))):
    y=192+j*21;T(a,28,y,1,1,5,cl);T(b,W-28-thin.width(b,1,1,5),y,1,1,5,Wt)
T('INSERT COIN',W//2,280,1,1,9,'#ff5ab0',.7,True,True)
im=c.out(None,2,.6);cv2.imwrite('out/51_machine_letters.png',cv2.resize(im,(1600,1200),interpolation=0)[:,:,::-1])
