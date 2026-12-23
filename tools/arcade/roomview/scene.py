import random; random.seed(4)
cam=eval(sys.argv[3])
f=lambda x,y: math.degrees(math.atan2(cam[1]-y,cam[0]-x))
# the two cards stay; the middle one goes with the wall
blk=Image.new('RGBA',(8,8),(0,0,0,255))
for x in ((-124,124) if not down else ()): flat('blk',x,252,24,160,183,270,1,0,blk); text('MONSTERS %5d'%(41 if x<0 else 96),'A',.42,x,249,90,270); text('ITEMS    %5d'%(58 if x<0 else 77),'A',.42,x,249,80,270); text('SECRETS  %5d'%(3 if x<0 else 6),'A',.42,x,249,70,270)
if not down: flat('blk',0,252,24,92,183,270,1,0,blk); text('STAGE','A',.48,0,249,200,270); text('2/5','G',.55,0,249,188,270)
for h,x,y in (('G',-304,254),('R',304,254))+((('Z',0,264),) if down else ()): flat(G+'hall/RQH%sM.png'%h,x,y,0,*[q/3 for q in Image.open(G+'hall/RQH%sM.png'%h).size],270,1,4|(1 if h=='Z' else 0))
for k in range(1,8):
    s=max(0,1-k/7.2)*.8
    for h,x in (('G',-304),('R',304),('Z',0)):
        n=G+'hall/RQH%sR.png'%h; w,q=Image.open(n).size
        if h!='Z' or down: flat(n,x,256+96*k-1,0,w/3,q/3,270,s,2|(1 if h=='Z' else 0))
blackt=Image.new('RGBA',(8,8),(0,0,0,255))
for x,w in ((-304,192),(304,192),(0,192)):
    for y in range(464,1080,40): flat('dk',x,y,0,w,176,270,.38,16,blackt)
bodies=[g for g in os.listdir(BD)] if (BD:=os.environ.get('BODIES','bodies')) and os.path.isdir(BD) else []
if down and bodies:
    for i in range(70):
        g=BD+'/'+random.choice(bodies); w,h=Image.open(g).size; y=300+i*8.7; x=(1 if i%2 else -1)*random.uniform(5,74); flat(g,x,y,0,w,h/1.0,270,max(.25,1-(y-256)/620),4)
if down:
    flat(G+'RQHBACK.png',-64-4*math.cos(math.radians(f(-64,-92))),-92-4*math.sin(math.radians(f(-64,-92))),49,92,28,f(-64,-92),.8,16)
    text('FOUND ALL','G',.22,-64,-92,72,f(-64,-92)); text('SECRETS!','G',.22,-64,-92,62,f(-64,-92))
else: md3('secretball.md3','secretball.png',-64,-92,35,f(-64,-92)+90,1,8)
md3('memcard.md3','memcard.png',64,-92,33,f(64,-92)-90)
md3('coin.md3','coin.png',-118,-128,41,f(-118,-128)+14)
b=f(-118,-128); text('+1 CONTINUE','W',.30,-118,-128,62,b); text('1000 GOLD','Y',.34,-118,-128,27,b); flat(G+'RQCOIN.png',-118,-128,10.5,8,8,b)
