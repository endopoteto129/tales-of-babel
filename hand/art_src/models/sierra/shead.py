# シエラの頭：骨格はソナ、髪は白金のボブに外へ跳ねる毛先、左に金の葉と赤いリボン
import numpy as np, hairs as SH, hair as HB, head as H
from core import *; from cloth import ribbon; from cloth import path3 as curve3, U
def leaf(c,d,n,l,w):   # 金の葉：中央が盛り上がったひし形
    d=U(np.array(d,float)); n=np.array(n,float); n=U(n-d*(n@d)); s=np.cross(d,n); c=np.array(c,float); t=np.linspace(0,1,7); V=[];F=[]
    for k in t: h=w*np.sin(np.pi*min(k*1.0,1))**.8*(1-.25*k); o=c+d*l*k+n*(6*np.sin(np.pi*k)); V+=[o-s*h,o+n*h*.45,o+s*h]
    for i in range(6): a=i*3; F+=[(a,a+1,a+4,a+3),(a+1,a+2,a+5,a+4)]
    V=np.array(V); F=F if (normals(V,F)@n).sum()>0 else [f[::-1] for f in F]; return [Part('gleaf',V,F,'gold',None,None,1.),Part('gleaf',V-n*1.5,[f[::-1] for f in F],'golddk',None,None,0.)]
def ornament():
    P=[]; o=np.array([101,-14,176.]); n=np.array([.95,.18,.25])
    for a,l,w in ((95,50,9),(58,44,8.5),(130,42,8.5),(25,34,7.5),(158,32,7.5)): r=np.radians(a); P+=leaf(o,(.18,-np.cos(r)*-.8,np.sin(r)),n,l,w)
    for m in (1,-1):   # 蝶結び
        q=curve3(np.array([o+[3,0,-4],o+[10,m*14,2],o+[9,m*27,4],o+[6,m*28,-6],o+[6,m*13,-9],o+[3,0,-5]],float),22); P+=ribbon('bow',q,np.tile([.6,0,.8],(22,1)),np.interp(np.linspace(0,1,22),[0,.4,.6,1],[6,18,18,6]),2,'rribbon',1.)
    for k,(dy,l) in enumerate(((16,74),(-14,92))):
        q=curve3(np.array([o+[5,dy*.1,-6],o+[13,dy*.6,-30],o+[13,dy,-l*.6],o+[17,dy*1.5,-l]],float),14); P+=ribbon('hribbon',q,np.tile([1.,.1,0],(14,1)),np.interp(np.linspace(0,1,14),[0,.3,1],[7,13,15]),1.8,'rribbon',1.)
    return P
def build():
    h=H.head(); h.f=[f for f in h.f if max(h.v[i][1] for i in f)<-24]; h.ol=0.; h.mat='neckd'; h.th=2.; h.n=np.tile([0,0,-1.],(len(h.v),1)); P=[h,H.plate(54,-62,58)]+H.neck(); L=SH.hair(); X=[]; r=np.radians
    for a,z,l,w,u in ((100,34,150,30,26),(122,22,160,32,30),(146,30,158,30,24),(170,18,156,32,28),(194,28,156,30,24),(218,20,160,32,30),(242,32,158,30,26),(262,40,146,28,22)):   # 外へ跳ねる毛先
        a=r(a); R=SH.rout(a); X+=HB.blade(w,[SH.pol(a,R*.92,128),SH.pol(a,R*1.03,96),SH.pol(a+.04,R*1.02,62),SH.pol(a+.10,R*1.03,z+6),SH.pol(a+.2,l+6,z),SH.pol(a+.28,l+22,z+u)],mat='hair',under='hairsh',ink=(.12,.4),mass=.75,th=.45,wide=.5,root=.4,tp=1.1,n=26)
    HB.lockuv(X,('hair',)); return P+L+X+ornament()
def tex(path): SH.goggletex(); SH.ribtex(); HB.cleantex('/tmp/hair_s.png','#efe3d2','#c2b1a4','#957f7c','#faf3e6','#ffffff','#b9a59c',tipd=.6,vary=(1,.96,1.03,.98))
_h={'tex':'/tmp/hair_s.png','mul':'#c9b3ba','th':.10}
SPEC={**SH.SPEC,'hair':_h,'hairl1':_h,'hairl2':_h,'hairsh':{'base':'#c4b2a8','shade':'#9d8a88','th':.2},'hairdark':{'base':'#d3c2b5','shade':'#a8958f'},'hairline':{'base':'#8a7470','shade':'#8a7470'},'rribbon':{'base':'#a8223a','shade':'#6e1530'},'golddk':{'base':'#c07f2e','shade':'#7e4c24'}}
