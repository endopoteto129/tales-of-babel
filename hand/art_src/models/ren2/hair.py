# レンの髪。つむじから流れる大きな束を1本ずつ作る。束の位置は、頭の中心から見た方角(方位,仰角)で決める
# 方位 0=正面, 90=本人の左, 180=後ろ。設定画の正面・横・後ろの毛先に合わせた
import numpy as np
from scipy.interpolate import CubicSpline, PchipInterpolator as PI
from PIL import Image
from scipy.ndimage import gaussian_filter as gf
C0=np.array([0.,6.,140.]); POLE=(42,64)
def D(a,e): a,e=np.radians(a),np.radians(e); return np.stack([np.sin(a)*np.cos(e),np.cos(a)*np.cos(e),np.sin(e)],-1)
def surf(d):
    """方角 -> 髪の土台の面（頭より少し外）。上は楕円、下はえり足へ細くなる"""
    d=d/np.linalg.norm(d,axis=-1,keepdims=True); up=d[...,2]>0; ry=np.where(d[...,1]>0,94.,97.); rz=np.where(up,110.,150.); rx=93.; r=1/np.sqrt((d[...,0]/rx)**2+(d[...,1]/ry)**2+(d[...,2]/rz)**2); p=d*r[...,None]
    z=p[...,2]; k=np.interp(z,[-135,-110,-80,-45,-15,0],[.50,.56,.70,.88,.98,1.]); p[...,:2]*=k[...,None]; return p+C0
def nrm(p): q=(p-C0)/np.array([93.,96.,125.])**2; return q/np.linalg.norm(q,axis=-1,keepdims=True)
WP=PI([0,.15,.4,.6,.78,.91,1],[.45,.8,1.,.90,.60,.28,0])
WF=PI([0,.2,.45,.6,.75,.88,1],[.45,.85,1.,.86,.54,.24,0])
_r=np.random.RandomState(7)
def lock(end,w,h=.34,lift=(0,0,0),tip=None,bow=0.,dip=0.,out=.6,start=None,s0=.02,n=20,m=7,col=0,wp=WP,tw=0.,flat=.45):
    """つむじから方角 end=(方位,仰角) まで髪の面に沿って流れ、そこから離れて毛先 tip（頭の単位 x,y,z）へ。bow=途中の横へのふくらみ(度)、dip=はねる前に沈む量、out=外へ出てから曲がる割合"""
    a,b=D(*(start or POLE)),D(*end); q=np.arccos(np.clip(a@b,-1,1)); t=np.linspace(s0,1,40)[:,None]; d=(a*np.sin((1-t)*q)+b*np.sin(t*q))/np.sin(q); c=np.cross(a,b); c/=np.linalg.norm(c); d=d+c*np.tan(np.radians(bow))*np.sin(np.pi*t); P=surf(d); N=nrm(P); P=P+N*PI([0,.5,1],lift)(t[:,0])[:,None]
    if tip is not None:
        a=P[-1]; e=np.array(tip,float); g=P[-1]-P[-3]; g/=np.linalg.norm(g); f=e-a; q1=a+g*np.linalg.norm(f)*.3; q2=a+f*[out,out,out]; q2[2]=q2[2] if dip<=0 else min(a[2],e[2])-dip; q2[2]-=min(dip,0); u=np.linspace(0,1,24)[1:,None]; P=np.vstack([P,(1-u)**3*a+3*u*(1-u)**2*q1+3*u*u*(1-u)*q2+u**3*e])
    s=np.r_[0,np.cumsum(np.linalg.norm(np.diff(P,axis=0),axis=1))]; s/=s[-1]; t=np.linspace(0,1,n)**.9; P=np.stack([PI(s,P[:,i])(t) for i in range(3)],1)
    T=np.gradient(P,axis=0); T/=np.linalg.norm(T,axis=1,keepdims=True); O=[]; b=nrm(P[:1])[0]   # 向きは根元から運ぶ（毛先でねじれない）
    for i in range(n):
        g=nrm(P[i:i+1])[0]; b=b*.75+g*.25 if (b@g)>.2 else b; b=b-T[i]*(b@T[i]); b/=np.linalg.norm(b); O.append(b.copy())
    return tube(P,np.array(O),w,h,m,col,wp,t,tw,flat)
def tube(P,N,w,h,m,col,wp,t,tw=0.,flat=.35):
    T=np.gradient(P,axis=0); T/=np.linalg.norm(T,axis=1,keepdims=True); S=np.cross(T,N); S/=np.linalg.norm(S,axis=1,keepdims=True); N=np.cross(S,T)
    if tw: a=np.radians(tw)*t[:,None]; S,N=S*np.cos(a)+N*np.sin(a),N*np.cos(a)-S*np.sin(a)
    W=w/2*wp(t); W=np.maximum(W,.12); u=np.linspace(-1,1,m); V=[];UV=[]
    for sd,k in ((1,h),(-1,h*flat)):
        for x in (u if sd>0 else u[-2:0:-1]): V.append(P+S*(W*x)[:,None]+N*(sd*W*k*(1-abs(x)**2.2))[:,None]-N*(W*abs(x)**2*.16)[:,None]); UV.append(np.stack([np.full(len(t),(x+1)/2),1-t],1))
    V=np.stack(V,1); UV=np.stack(UV,1); k=V.shape[1]; n=len(t); i=np.arange(n-1)[:,None]*k+np.arange(k)[None]; j=np.arange(n-1)[:,None]*k+(np.arange(k)+1)%k
    F=np.concatenate([np.stack([i,j,j+k],-1).reshape(-1,3),np.stack([i,j+k,i+k],-1).reshape(-1,3)]); v=V.reshape(-1,3); uv=UV.reshape(-1,2); c=np.cross(v[F[:,1]]-v[F[:,0]],v[F[:,2]]-v[F[:,0]]); g=v[F].mean(1)-P[np.clip(F[:,0]//k,0,n-1)]
    if (c*g).sum()<0: F=F[:,::-1]
    uv=uv.copy(); uv[:,0]=(col+.04+.92*uv[:,0])/4; uv[:,1]=np.clip(uv[:,1]+_r.uniform(-.07,.07)*np.sin(np.pi*uv[:,1]),0,1); ol=np.repeat(np.clip(W/3,.25,1),k); return dict(v=v,f=F,uv=uv,ol=ol*2.3)
A=[]   # (名前, 引数)
def L(nm,*a,**k): A.append((nm,a,k))
# --- えり足と耳の後ろ（濃い下の層）。後ろの中ほどから下へ
for a,e,w,tp in ((180,-46,66,(6,-72,2)),(158,-44,60,(40,-66,4)),(204,-44,60,(-38,-68,8)),(136,-38,56,(66,-54,14)),(226,-38,56,(-70,-52,10)),(114,-30,50,(88,-30,30)),(246,-30,50,(-90,-28,26)),(168,-48,34,(22,-74,-8)),(193,-48,34,(-16,-74,-6)),(146,-44,34,(56,-60,-2)),(215,-44,34,(-54,-62,-4)),(124,-36,30,(78,-42,8)),(236,-36,30,(-80,-40,4))):
    L('nape',(a,e),w,lift=(-10,-9,-9),tip=tp,start=(a,20),s0=0.,col=1,dip=5,out=.6,wp=WF)
# --- 中の層：後ろの大きなとがった束
for a,e,w,tp,bw in ((184,-22,78,(-2,-88,54),8),(160,-20,70,(42,-84,64),6),(208,-18,70,(-46,-84,62),10),(136,-16,62,(80,-66,60),4),(232,-14,62,(-84,-62,66),10),(114,-14,54,(104,-34,56),2),(252,-14,54,(-106,-32,58),8)):
    L('mid',(a,e),w,lift=(0,2,2),tip=tp,bow=bw,col=0)
# --- 輪郭のはね（毛先は、正面・横・後ろの設定画の位置）
def F(end,w,tp,l=(3,8,8),dip=7,out=.75,**k): L('top',end,w,lift=l,tip=tp,dip=dip,out=out,**dict(dict(wp=WF,h=.55,flat=.8,n=28),**k))
F((282,74),66,(-106,-16,268),dip=10,out=.92,bow=8)       # 右上の大きなはね
F((268,50),64,(-142,-12,210),dip=12,out=.9,bow=8)
F((272,18),62,(-154,2,130),dip=12,out=.85,bow=8)
F((280,-10),50,(-122,18,80),dip=4,out=.7,bow=6)
F((250,-6),52,(-126,-52,86),dip=6,out=.7,bow=8)
F((92,30),62,(162,-4,152),dip=12,out=.85,bow=-4,col=3)     # 左のはね
F((86,-6),52,(147,14,106),dip=9,out=.82,bow=-4,col=3)
F((110,-8),54,(122,-56,82),dip=5,out=.7)
F((205,72),66,(-20,-128,262),dip=10,out=.92,bow=8)      # 後ろ上のはね
F((172,38),68,(48,-150,166),dip=10,out=.75,bow=6)
F((190,8),66,(-52,-162,132),dip=10,out=.8,bow=8)
F((152,2),58,(82,-134,114),dip=10,out=.8,bow=4)
F((214,0),60,(-98,-128,112),dip=10,out=.8,bow=8)
F((126,22),58,(128,-88,150),dip=10,out=.8,bow=2,col=3)
F((238,24),60,(-132,-88,164),dip=10,out=.85,bow=8)
F((176,-12),58,(26,-134,80),dip=6,out=.75,bow=4)
# --- 前髪
def B(end,w,tp,l=(4,10,7),col=2,**k): L('bang',end,w,lift=l,tip=tp,col=col,**k)
B((0,4),62,(8,101,92),bow=14)                 # 眉間へ落ちる大きな束
B((-14,10),42,(-16,101,112),bow=16,l=(6,14,10),col=0)
B((14,12),40,(28,101,118),bow=6,l=(5,12,8))
B((30,28),34,(40,104,164),l=(3,8,6),bow=0)
B((-56,0),58,(-80,54,64),bow=18)              # 右のこめかみ
B((-78,-4),54,(-92,24,72),bow=16,col=0,l=(3,8,6))
B((-54,6),46,(-76,72,82),bow=20,l=(6,16,11))
B((-34,22),42,(-42,95,138),bow=18,l=(4,10,7),col=0)
B((58,8),48,(78,70,78),bow=-6,l=(6,15,10))      # 左のこめかみ
B((64,-2),56,(84,52,60),bow=-6)
B((82,-6),52,(95,20,70),col=0,l=(3,8,6),bow=-6)
B((56,60),24,(120,60,178),l=(6,12,10),col=3,out=.85,dip=-34,wp=WF,h=.5,flat=.8)      # 左前に浮く細い束
# --- 上にかぶさる束（分け目から斜めに流れる）
B((-30,34),44,(-58,112,138),l=(8,25,24),bow=20,out=.5)
B((-44,36),36,(-86,104,166),l=(9,27,27),bow=14,out=.6,col=0)
B((-10,34),36,(-38,118,144),l=(10,25,25),bow=5,out=.5,col=0)
B((-66,36),50,(-98,66,156),l=(8,25,24),bow=18,dip=5,out=.7)
F((-96,30),56,(-128,-30,168),l=(7,20,19),bow=16,dip=10)
F((156,10),50,(26,-124,96),l=(7,13,12),bow=16,dip=0,out=.5)
F((214,14),50,(-38,-126,100),l=(7,13,12),bow=22,dip=0,out=.5)
def ahoge():
    t=np.linspace(0,1,24); q=np.array([(47,44,226),(56,46,258),(52,36,280),(26,18,296),(-10,-10,297),(-42,-50,276)],float); s=np.linspace(0,1,len(q)); P=CubicSpline(s,q)(t); N=np.tile([0,.35,1.],(24,1)); T=np.gradient(P,axis=0); N=np.cross(T,np.cross([.25,1.,0],T)); N/=np.linalg.norm(N,axis=1,keepdims=True); return tube(P,N,17,.6,7,3,PI([0,.15,.4,.7,.9,1],[.75,1,.95,.6,.25,0]),t,flat=.8)
def base():
    """髪の土台（すき間から頭が見えないように敷く）"""
    a=np.linspace(-180,180,73); e=np.linspace(90,-46,44); AA,EE=np.meshgrid(a,e); lim=np.interp(np.abs(AA),[0,20,45,70,88,100,180],[56,56,44,14,-4,-30,-40]); EE=90-(90-EE)*(90-lim)/136; P=surf(D(AA,EE)); P=P-nrm(P)*9.; n,m=AA.shape; i=np.arange(n-1)[:,None]*m+np.arange(m-1)[None]; F=np.concatenate([np.stack([i,i+m,i+m+1],-1).reshape(-1,3),np.stack([i,i+m+1,i+1],-1).reshape(-1,3)]); v=P.reshape(-1,3); c=np.cross(v[F[:,1]]-v[F[:,0]],v[F[:,2]]-v[F[:,0]])
    if (c*(v[F].mean(1)-C0)).sum()<0: F=F[:,::-1]
    return dict(v=v,f=F,uv=np.stack([np.full(len(v),.06),np.full(len(v),.4)],1),ol=np.zeros(len(v)))
def texture(path):
    """横4列：0=ふつう 1=濃い下の層 2=前髪・明るい縁。縦は上が根元、下が毛先"""
    H,W=1024,1024; w=W//4; r=np.random.RandomState(4); h=lambda s:np.array([int(s[i:i+2],16) for i in (1,3,5)],float); O=np.zeros((H,W,3)); y=np.linspace(0,1,H)[:,None]; x=np.linspace(0,1,w)[None]; s=lambda a,b,q:(lambda t:t*t*(3-2*t))(np.clip((q-a)/(b-a),0,1))
    for i,(b,d,l,g) in enumerate((('#754839','#442b28','#8a5540',.7),('#40292a','#2c1c1e','#553530',.35),('#784a3b','#472c28','#9c573a',1.),('#754839','#3e2826','#8d5842',1.))):
        c=np.tile(h(b),(H,w,1)); mix=lambda c,q,t:c+(h(q)-c)*np.clip(t,0,1)[...,None]
        st=gf(r.rand(H,w),(90,1.6)); st=(st-st.mean())/st.std(); c=mix(c,d,s(.7,1.6,st)*.10); c=mix(c,l,s(.7,1.6,-st)*.10*g)
        c=mix(c,d,s(.75,1.02,x)*(.75 if i<3 else 0)*np.ones_like(y)); c=mix(c,d,s(.25,.0,y)*.35*np.ones_like(x)); c=mix(c,d,s(.72,1.,y)*.45*np.ones_like(x))
        for X0,Y0,Y1,hw,k in ((.40,.24,.50,.125,1.),(.585,.29,.43,.05,1.),(.235,.31,.45,.04,.9)):   # 光は、流れに沿った細長いひし形
            t=(y-Y0)/(Y1-Y0); q=np.clip(np.minimum(t/.35,(1-t)/.65),0,1); c=mix(c,l,s(.006,-.006,np.abs(x-X0-.02*np.sin(t*5))-hw*q)*(q>0)*(k if g==1 else .35*g))
        for X0,Y0,hw in ((.30,.55,.012),(.66,.62,.010)): c=mix(c,d,s(.004,-.004,np.abs(x-.5-(X0-.5)*(1.25-.6*y))-hw*s(Y0,.8,y))*s(Y0,Y0+.05,y))   # 毛先の細い筋
        if i==3: c=mix(c,'#e08a3c',s(.74,.80,x+.05*np.sin(y*17))*s(.02,.12,y)*s(.99,.80,y)); c=mix(c,'#f7b060',s(.88,.91,x+.03*np.sin(y*23))*s(.05,.15,y)*s(.95,.8,y))
        e=np.minimum(x,1-x)-.04; c=mix(c,'#2a1614',s(.045,.03,e)*s(.08,.3,y)*.9)
        O[:,i*w:(i+1)*w]=c
    Image.fromarray(O.clip(0,255).astype('uint8')).save(path)
def parts():
    R=[(n,lock(*a,**k)) for n,a,k in A]+[('ahoge',ahoge()),('base',base())]; return R
def neck():
    a=np.linspace(0,2*np.pi,33); z=np.linspace(-70,70,8); V=np.array([(40*np.sin(t),2-(q+10)*.12+41*np.cos(t),q) for q in z for t in a]); i=np.arange(7)[:,None]*33+np.arange(32)[None]; F=np.concatenate([np.stack([i,i+33,i+34],-1).reshape(-1,3),np.stack([i,i+34,i+1],-1).reshape(-1,3)]); c=np.cross(V[F[:,1]]-V[F[:,0]],V[F[:,2]]-V[F[:,0]]); F=F if (c*(V[F].mean(1)*[1,1,0])).sum()>0 else F[:,::-1]
    return dict(v=V,f=F,ol=1.6,tex=(240,178,136),sh=(.86,.66,.60),th=.3,soft=.03)
def scene(tex):
    return [dict(q,tex=tex,sh=(.73,.65,.67),th=.05,soft=.03,ink=(.12,.06,.055),order=0) for _,q in parts()]
if __name__=='__main__':
    import view as V,face,sys; o='/tmp/r2/ren56'; texture('/tmp/r2/hair.png'); P=face.shape(); face.paint(P,face.CFG,o); S=V.Scene(face.scene(P,o)+[neck()]+scene('/tmp/r2/hair.png')); B=(('front',(0,140,330)),('side',(-60,140,330)),('back',(0,140,330))); V.compare(S,'/tmp/r2/hcmp.jpg',B)
    W=Image.new('RGB',(1600,800)); [W.paste(S.shot(y,p,(0,0,140),340,(400,400)),((i%4)*400,(i//4)*400)) for i,(y,p) in enumerate(((30,0),(60,0),(-45,0),(120,0),(150,0),(-135,10),(15,35),(20,-20)))]; W.save('/tmp/r2/hturn.jpg',quality=90); print(sum(len(q['f']) for _,q in parts()))
