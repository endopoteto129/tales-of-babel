# ブラムの頭：骨格はジョン、髪は短い灰色（jhead の単位：あご先 z=0、目 z=121）
import numpy as np, jhead as JH, hair as HB, head as H, faceshade as FS
from core import *; from cloth import U
def build():
    JH.setup(); JH.LK.clear(); JH.cap(); L=JH.LK; rg=np.random.default_rng(11); C,E_=HB.C,HB.E; K=dict(mass=.6,ink=(.0,.2),wide=.42,root=.45,tp=1.15,n=22,ku=.15,horn=.35)
    def d(a,ph): a,ph=np.radians(a),np.radians(ph); return U(np.array([np.sin(a)*np.sin(ph),np.cos(a)*np.sin(ph),np.cos(ph)]))   # a=正面から左への向き, ph=頭頂からの角度
    def lk(a,p0,p1,w,l,kick,up=0.,da=0.,mat='hair',**k):
        S=[C+E_*d(a+da*t*t,p0+(p1-p0)*t)*np.interp(t,[0,.4,1],[l-.06,l,l+.01]) for t in (0,.35,.7,1)]; tn=U(S[-1]-S[-2]); n_=U((S[-1]-C)/E_); q=U(tn*.8+n_*.5); L.extend(HB.blade(w,S+[S[-1]+q*kick*.55+[0,0,up*.3],S[-1]+q*kick+[0,0,up]],mat=mat,**{**K,**dict(under='hairsh' if mat=='hair' else None,th=.36),**k}))
    # 襟足と耳の上（刈り上げに近い短さ）
    for i,a in enumerate(np.linspace(104,256,11)): lk(a,88,120,34,1.0,8,mat='hairsh')
    for i,a in enumerate(np.linspace(98,262,10)): lk(a,48,103+7*(i%2),44,1.03,8,2,da=rg.uniform(6,16)*(1 if a<180 else -1),tp=1.0,wide=.35)
    for i,a in enumerate(np.linspace(86,274,9)): lk(a,24,82+12*(i%2),50,1.06,10,4,da=rg.uniform(4,18)*(1 if a<180 else -1),tp=1.0,wide=.35)
    for i,a in enumerate(np.linspace(72,288,8)): lk(a,4,58+14*(i%2),54,1.09,13,8,da=rg.uniform(4,20)*(1 if a<180 else -1),tp=1.0,wide=.35)
    for s in (1,-1): JH.A(18,[(s*66,16,164),(s*76,6,140),(s*77,0,116),(s*75,2,92)],'hairsh'); lk(s*62,30,66,38,1.06,16,2,s*16); lk(s*78,34,74,36,1.05,12,0,s*14); lk(s*96,62,99,30,1.0,5,mat='hairsh'); lk(s*110,60,104,30,1.0,5,mat='hairsh')
    # 頭頂から前と横へ流れる毛。設定画のように、額の左上で分かれて無造作に跳ねる
    f=lambda w,p,**k:L.extend(HB.blade(w,p,**{**K,**dict(under='hairsh',th=.40,wide=.5),**k}))
    for i,a in enumerate((-82,-58,-36,-12,12,36,58,82)): lk(a,12,50+5*(i%2),44,1.09,12,6,rg.uniform(-8,8)+a*.12)
    for a,p1,w,k,u in ((-150,34,40,16,14),(150,34,40,16,14),(180,30,40,14,12),(-100,30,40,18,14),(100,30,40,18,14)): lk(a,0,p1,w,1.15,k,u,rg.uniform(-9,9))
    f(46,[(10,30,248),(26,66,240),(50,88,214),(66,92,178),(70,88,150)]); f(44,[(6,34,250),(14,74,240),(26,100,212),(34,110,180),(30,112,150)]); f(40,[(0,34,250),(-4,76,240),(-14,104,212),(-26,112,182),(-40,110,156)])
    f(46,[(-6,30,250),(-26,66,240),(-50,88,212),(-68,88,178),(-78,78,144)]); f(30,[(4,40,250),(4,80,238),(6,106,212),(14,114,184),(8,116,158)]); f(30,[(-8,36,250),(-20,74,240),(-38,98,212),(-50,104,184),(-46,106,160)])
    f(38,[(12,24,248),(34,48,246),(60,60,232),(84,56,214),(98,48,212)]); f(38,[(-10,24,248),(-34,46,248),(-62,54,234),(-86,48,214),(-100,38,214)])
    f(34,[(4,10,250),(12,40,262),(24,66,262),(40,84,250),(52,92,248)]); f(34,[(-2,10,250),(-12,40,264),(-28,62,264),(-46,74,250),(-58,78,250)]); f(30,[(0,-10,252),(6,16,268),(4,44,274),(-6,70,266),(-14,84,266)])
    h=list(L); HB.lockuv(h,('hair',)); FS.bake(h,path='/tmp/br_face.png',tint=(.90,.72,.66),dz=-9.,soft=4,fade=(56,78)); hd=H.head(); hd.f=[q for q in hd.f if max(hd.v[i][1] for i in q)<-24]; P=[hd,H.plate(60,-70,60)]+H.neck()+h
    for p in P: p.grp='head'
    return P
def tex(path): HB.cleantex(path,'#8d828a','#6b6069','#443b46','#a69ba0','#c9bebf','#5a505a',tipd=.6,vary=(1.,1.07,.90,1.03))
SPEC={**JH.SPEC,'hair':{'tex':'/tmp/br_hair.png','mul':'#a398b4','th':.10},'neckd':{'base':'#eab694','shade':'#c98a70'},'hairsh':{'base':'#6a606a','shade':'#4b424d','th':.1},'hairb':{'base':'#837880','shade':'#5e545f','th':.1},'hairdark':{'base':'#554b56','shade':'#3f3641'},'hairline':{'base':'#5c525c','shade':'#463d48'},'face':{'tex':'/tmp/br_face.png','mul':'#e2ac8e','th':-.35}}
