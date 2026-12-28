from now import *
A,B=cv2.imread(M+'shieldsaw_HD.png'),cv2.imread(M+'shieldsaw_b_HD.png'); P=[(V,T,U,B) for V,T,U,n in md3(M+'shield.md3',3)]+[(V,T,U,A) for V,T,U,n in md3(M+'shieldsaw.md3',5)]; c=np.array([-9.4,-8,0]); Z=np.array([0,0,1.])
def view(s):
    s=np.array(s,float); s/=np.linalg.norm(s); r=np.cross(Z,s); r/=np.linalg.norm(r); return draw(P,(r,np.cross(s,r),s),S=900,k=10.6,c=c)
im=np.vstack([np.hstack([view((-.55,-1,.30)),cv2.imread('shield/r2_hero.png')]),np.hstack([view((.50,1,.34)),cv2.imread('shield/r3_back.png')])])
for t,x in (('NOW',24),('FORGED',924)): cv2.putText(im,t,(x,50),cv2.FONT_HERSHEY_DUPLEX,1.2,(230,230,230),2,cv2.LINE_AA)
cv2.imwrite('old_and_forged.jpg',im,[cv2.IMWRITE_JPEG_QUALITY,92]); print(im.shape)
