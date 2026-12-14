# make_controls_quest2.py <repo> <out dir>: the front page's two RSQoopaControls pictures, drawn from
# design/controls/rsq_standard_controls.ini (the owner's layout, 2026-11-27). Nothing is typed by hand but the plain
# words for each command (WORD); a command missing from WORD stops the script.
#   keys_buttons.png:     a table: each button, press / double press / right grip + press. FREE = a spot that can take
#                         a bind; "-" = not a slot (not a button, or a button you press fast: triggers, kick).
#   keys_controllers.png: both Quest 2 controllers with lines to each button.
import sys,os
REPO=sys.argv[1]; OUTDIR=sys.argv[2]
exec(open(REPO+'/design/readme_art/readme_art_lib.py').read().split("if __name__")[0])
from PIL import ImageDraw
ini=open(REPO+'/design/controls/rsq_standard_controls.ini').read()
B={};D={};cur=None
for L in ini.splitlines():
    L=L.strip()
    if L=='[Doom.Bindings]': cur=B; continue
    if L=='[Doom.DoubleBindings]': cur=D; continue
    if L.startswith('['): cur=None; continue
    if not L or L.startswith('#') or cur is None: continue
    k,v=L.split('=',1); cur[k]=v
WORD={'+oh_attack':'OFF-HAND FIRE','+oh_altatk':'OFF-HAND ALT FIRE','+attack':'MAIN-HAND FIRE','+altattack':'MAIN-HAND ALT FIRE',
 'rsqsm_toggle':'SLOWMO','rsqsm_dodge':'CRISIS DIVE','ssq_draw':'SHIELDSAW','invuse':'USE ITEM','togglemap':'MAP',
 'netevent bonsai-show-info':'GUN BONSAI MENU','+jump':'JUMP','+user1':'QUICK GRENADE','+crouch':'DUCK (HOLD)','+zoom':'KICK','brutaltaunt':'TAUNT (FLIP OFF)',
 '+reload':'RELOAD / DROP MAG','weapprev':'MAIN PREV WEAPON','weapnext':'MAIN NEXT WEAPON','+use':'USE','+user3':'BD DUAL',
 'menu_main':'MAIN MENU','+rsqgr_hook':'GRAPPLE','+wr_wheel':'WHEEL','slot 3':'SLOT 3','switchhand 1':'MAIN GUN TO OFF HAND',
 'invnext':'NEXT ITEM','netevent rsqgd_randomize':'GITD RANDOMIZE LOOK','switchhand 0':'OFF GUN TO MAIN HAND','rsqtr_recenter':'RECENTER TORSO','':None}
b=lambda k: WORD[B.get(k,'')]; d=lambda k: WORD[D.get(k,'')]
RG='RIGHT GRIP +'
def rows(press=None,dbl=None,mod=None):
    out=[]
    if press: out.append(('PRESS',press))
    if dbl: out.append(('2X',dbl))
    if mod: out.append((RG,mod))
    return out
# ---------------------------------------------------------------- look
H=860; IT=96; IH=600   # the canvas's height; the controllers' pictures' top and height
BG=(14,11,20); LINE=(214,162,48)
# the controllers: Meta's own pictures (owner 2026-12-14), design/readme_art/touch_official.py (README only: How To
# Play's CONTROLS tab is its two tables again, owner 2026-12-14 15:35). (c) Meta (Oculus), under Meta's image terms
# (design/readme_art/touch/ATTRIBUTION_META.txt); credited in the README's credits. Scaled, never redrawn.
sys.path.insert(0,REPO+'/design/readme_art'); import touch_official as TO
IK=IH/TO.SIZE[1]; IW=round(TO.SIZE[0]*IK)
WH=((205,205,215),(255,255,255)); TAG=((140,140,155),(175,175,190))
def T(s,look,sc=2): m=mask(s,F2); return paint(m,*look).resize((m.width*sc,m.height*sc),Image.NEAREST)
def Big(s,look,sc=2): im=boxed(paint(mask(s,F1),*look),1); return im.resize((im.width*sc,im.height*sc),Image.NEAREST)
def block(name,rs):
    head=Big(name,COL['green'])
    tagw=max([T(t,TAG).width for t,_ in rs]+[0])
    lines=[]
    for t,v in rs:
        a=T(t,TAG); c=T(v,WH); r=Image.new('RGBA',(tagw+16+c.width,max(a.height,c.height)))
        r.alpha_composite(a,(0,0)); r.alpha_composite(c,(tagw+16,0)); lines.append(r)
    Wb=max([head.width]+[l.width+16 for l in lines]); Hb=head.height+8+sum(l.height+6 for l in lines)
    im=Image.new('RGBA',(Wb,Hb)); im.alpha_composite(head,(0,0)); y=head.height+8
    for l in lines: im.alpha_composite(l,(16,y)); y+=l.height+6
    return im,head.height

BL=dict(lt=block('TRIGGER',rows(b('Shift'),None,b('Alt'))),
        ls=block('STICK',[('PUSH','MOVE'),('CLICK',b('Space')),('CLICK 2X',d('Space')),(RG+' CLICK',b('Home'))]),
        ly=block('Y',rows(b('Pad_Y'),d('Pad_Y'),b('PgUp'))),
        lx=block('X',rows(b('Pad_X'),d('Pad_X'),b('PgDn'))),
        lg=block('GRIP',[('PRESS','GRABS GUN WITH BOTH HANDS')]+rows(None,d('RThumb'),None)),
        rt=block('TRIGGER',rows(b('RTrigger'),None,b('LTrigger'))),
        rs=block('STICK',[('UP',b('MWheelUp')),('UP 2X','DOUBLE JUMP'),(RG+' UP',b('Axis8Plus')),('DOWN',b('MWheelDown')),(RG+' DOWN',b('Axis8Minus')),
                  ('LEFT / RIGHT','SNAP TURN'),(RG+' LEFT',b('Axis7Minus')),(RG+' RIGHT',b('Axis7Plus')),
                  ('CLICK',b('Enter')),('CLICK 2X',d('Enter')),(RG+' CLICK',b('Tab'))]),
        rb=block('B',rows(b('Pad_B'),d('Pad_B'),b('Backspace'))),
        ra=block('A',rows(b('Pad_A'),d('Pad_A'),b('LThumb'))),
        rg=block('GRIP',[('HOLD','MODIFIER')]))
wd=lambda *k: max(BL[x][0].width for x in k)
xL=40+wd('lt','ls')+120                       # the left picture's left edge
ix=xL+IW+40                                    # the left controller's inner column
xR=ix+wd('ly','lx','lg')+60+wd('rb','ra','rg')+40+40   # the right picture's left edge
W=xR+IW+120+wd('rt','rs')+40
img=Image.new('RGBA',(W,H),BG+(255,)); dr=ImageDraw.Draw(img)
for side,x0 in (('L',xL),('R',xR)): img.alpha_composite(TO.scaled(side,IW,IH),(x0,IT))
def pt(side,name):
    x,y=TO.POINTS[side][name]; return ((xL if side=='L' else xR)+x*IK, IT+y*IK)
def place(bk,x,y,anchor,line_from_right):
    im,hh=bk; img.alpha_composite(im,(int(x),int(y)))
    ey=int(y+hh/2); ex=int(x+im.width+16) if line_from_right else int(x-16)
    ax,ay=anchor
    elbow=ax-40 if line_from_right else ax+40
    dr.line([(ex,ey),(elbow,ey),(ax,ay)],fill=LINE,width=3,joint='curve')
    dr.ellipse([ax-6,ay-6,ax+6,ay+6],fill=LINE)
    return im
def column(items,x_of,from_right):
    """blocks top to bottom, each headed as near its part's height as it fits under the one above"""
    y=IT+20
    for key,anc in sorted(items,key=lambda t:t[1][1]):
        bk=BL[key]; y=max(y,anc[1]-bk[1]/2); place(bk,x_of(bk),y,anc,from_right); y+=bk[0].height+24
column([('lt',pt('L','trig')),('ls',pt('L','stick'))],lambda bk:40,True)
column([('ly',pt('L','up_in')),('lx',pt('L','lo_in')),('lg',pt('L','grip_in'))],lambda bk:ix,False)
column([('rt',pt('R','trig')),('rs',pt('R','stick'))],lambda bk:W-40-bk[0].width,False)
column([('rb',pt('R','up_in')),('ra',pt('R','lo_in')),('rg',pt('R','grip_in'))],lambda bk:xR-40-bk[0].width,True)
top=Big('RSQOOPACONTROLS',COL['gold'],3); img.alpha_composite(top,((W-top.width)//2,26))
for x0,t in ((xL,'LEFT'),(xR,'RIGHT')):
    tt=Big(t,COL['red']); img.alpha_composite(tt,(x0+IW//2-tt.width//2,IT+IH+14))
note=T('HOLD RIGHT GRIP FOR EVERY  RIGHT GRIP +  LINE',TAG)
img.alpha_composite(note,((W-note.width)//2,H-50))
img.convert('RGB').save(os.path.join(OUTDIR,'keys_controllers.png')); print(img.size)
