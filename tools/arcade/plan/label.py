from PIL import Image,ImageDraw,ImageFont
import sys
F=lambda s,b=1: ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans%s.ttf'%('-Bold' if b else ''),s)
def clean(bg,x0,y1):                                          # the patches outside the rounded corners
    import numpy as np
    a=np.asarray(bg).copy()
    for x,y,r in ((640,264,80),(640,540,80),(1112,264,56),(1560,430,130),(1560,36,100),(1136,430,44)):
        X0,X1=max(0,x-x0-r),x-x0+r; Y0,Y1=max(0,y1-y-r),y1-y+r; q=a[Y0:Y1,X0:X1].astype(int); p=a[y1-y+(3 if y<300 else -4),min(a.shape[1]-1,x-x0+(-4 if x in(640,1136) else 4))].astype(int)
        if p.max()<60: q[(abs(q-p).max(2)<7)]=(11,10,16); a[Y0:Y1,X0:X1]=q
    return Image.fromarray(a)
def plan(src,out,x0,y1,title,line,new,old,ash,fans,dark):
    im=Image.open(src).convert('RGBA'); W,H=im.size; P=640; bg=Image.new('RGB',(W+P,H),(11,10,16)); bg.paste(im,(0,0),im); bg=clean(bg,x0,y1); d=ImageDraw.Draw(bg,'RGBA'); X=lambda x:x-x0; Y=lambda y:y1-y
    for a,b,c,e,horiz in dark:                                   # where it goes to black
        if horiz=='full': d.rectangle((X(a),max(0,Y(e)),X(c),Y(b)),fill=(4,3,7,255)); continue
        n=60
        for k in range(n):
            u=k/n; al=int(255*u**.8)
            if horiz=='up': q=Y(b)-(Y(b)-Y(e))*u; d.rectangle((X(a),q-(Y(b)-Y(e))/n,X(c),q),fill=(4,3,7,al))
            else: q=Y(b)+(Y(e)-Y(b))*u; d.rectangle((X(a),q,X(c),q+(Y(e)-Y(b))/n),fill=(4,3,7,al))
    for x,y in ash: d.ellipse((X(x)-13,Y(y)-13,X(x)+13,Y(y)+13),outline=(255,130,40),width=4); d.ellipse((X(x)-4,Y(y)-4,X(x)+4,Y(y)+4),fill=(255,130,40))
    for x,y in fans:
        q=(X(x),Y(y)); d.ellipse((q[0]-20,q[1]-20,q[0]+20,q[1]+20),fill=(12,12,20),outline=(120,210,255),width=4)
        d.line((q[0]-13,q[1]-13,q[0]+13,q[1]+13),fill=(120,210,255),width=4); d.line((q[0]-13,q[1]+13,q[0]+13,q[1]-13),fill=(120,210,255),width=4)
    for t,x,y,*c in old:
        f=F(21); w=d.textlength(t,font=f); q=(X(x)-w/2,Y(y)-13); d.rounded_rectangle((q[0]-7,q[1]-3,q[0]+w+7,q[1]+28),6,fill=(8,7,14,205)); d.text(q,t,font=f,fill=(205,203,222))
    for n,(t,_,x,y) in enumerate(new):
        q=(X(x),Y(y)); d.ellipse((q[0]-25,q[1]-25,q[0]+25,q[1]+25),fill=(255,206,70),outline=(20,14,4),width=4); s=str(n+1); f=F(30); d.text((q[0]-d.textlength(s,font=f)/2,q[1]-18),s,font=f,fill=(20,14,4))
    lx=W+34; d.rectangle((W,0,W+P,H),fill=(20,18,29)); d.text((lx,38),title,font=F(38),fill=(255,206,70)); y=106
    def para(t,f,c,y,x=lx,w=P-68):
        l=''
        for q in t.split():
            if d.textlength(l+' '+q,font=f)>w: d.text((x,y),l,font=f,fill=c); y+=f.size+8; l=q
            else: l=(l+' '+q).strip()
        d.text((x,y),l,font=f,fill=c); return y+f.size+8
    y=para(line,F(25,0),(225,222,238),y)+26
    for n,(t,s,_,_) in enumerate(new):
        d.ellipse((lx,y,lx+46,y+46),fill=(255,206,70)); q=str(n+1); f=F(28); d.text((lx+23-d.textlength(q,font=f)/2,y+6),q,font=f,fill=(20,14,4)); e=para(t,F(27),(255,255,255),y+4,lx+64,P-68-64); y=para(s,F(22,0),(190,187,208),e,lx+64,P-68-64)+18
    y+=6; d.ellipse((lx+8,y,lx+36,y+28),outline=(255,130,40),width=4); d.ellipse((lx+18,y+10,lx+26,y+18),fill=(255,130,40)); d.text((lx+64,y),'ashtray, one still burning',font=F(23,0),fill=(225,222,238)); y+=46
    d.ellipse((lx+4,y-3,lx+40,y+33),outline=(120,210,255),width=4); d.line((lx+12,y+5,lx+32,y+25),fill=(120,210,255),width=4); d.line((lx+12,y+25,lx+32,y+5),fill=(120,210,255),width=4); d.text((lx+64,y),'dirty wall fan, turning',font=F(23,0),fill=(225,222,238)); y+=54
    y=para('Black: the ceiling everywhere, and the far end of every hallway.',F(23,0),(225,222,238),y); d.rectangle((lx,H-74,lx+340,H-66),fill=(205,203,222)); d.text((lx,H-56),'10 metres',font=F(21,0),fill=(205,203,222)); bg.save(out,quality=92); print(out,bg.size,y,H)
base=[('green hallway',-304,420),('red hallway',304,420),('hidden hallway',0,330),('purple hallway',0,-420),('maps',0,100),('air hockey',-380,-60),('claw',-392,196),('couch corner',-240,-160),('punching bag',244,-110),('gun bench',345,-215),('fight arena',792,-150),('crowd',792,-440)]
halls=[(-400,560,-208,1000,'up'),(208,560,400,1000,'up'),(-100,560,100,1040,'up'),(-96,-420,96,-636,'down'),(-400,1000,-208,1200,'full'),(208,1000,400,1200,'full'),(-100,1040,100,1200,'full')]
plan('F_a_top.png','plan_A.jpg',-480,1120,'PLAN A: LANES','A door behind the pool table opens on a back room: lounge on the left, four full-length bowling lanes running off into the dark.',
 [('Bowling, four lanes','Real length. Ball return in the middle, scores hung up in the dark.',978,760),('Back lounge','Three couches, two chairs, low table, one lamp.',738,520),('Poker machine','The corner of the bar as you walk in.',470,98),('The way in','New door in the north wall of the bar.',1022,232)],
 base+[('bar',620,205),('pool',880,190),('booths',910,104),('table game',1078,196),('jukebox',1086,84)],[(544,160),(664,160),(910,48),(738,392),(862,300),(-222,-200),(1084,166)],[(1106,390),(1130,212)],halls+[(850,900,1110,1090,'up')])
plan('F_b_top.png','plan_B.jpg',-480,1120,'PLAN B: ONE BIG LOUNGE','The bar room keeps going east. No back room: everything sits in one long, low-lit space and you see it all from the stools.',
 [('Ski ball, four alleys','In a lit recess. One of them can be out of order.',1260,520),('Round lounge','Couches in a ring on a lit floor, in the middle of the smoke.',1448,372),('Poker machine','The far end of the bar, by the pool table.',784,196),('More booths','Two more along the south wall, by the jukebox.',1370,112)],
 base+[('bar',620,205),('pool',890,196),('booths',910,104),('table game',1196,130),('jukebox',1500,150)],[(544,160),(664,160),(910,48),(1448,242),(1457,256),(1410,48),(-222,-200),(1196,98)],[(1386,414)],halls)
