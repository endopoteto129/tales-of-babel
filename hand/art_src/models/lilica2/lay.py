# 設定画の顔4つ（正面、横、3/4、詠唱）と、同じ角度に向けた模型を重ねる。角度は目、鼻、口、あごの位置から求める
import numpy as np; from PIL import Image; from scipy.optimize import least_squares
C=__file__.rsplit('/',1)[0]+'/../../concept/'
# 名前: (絵, 切り出しの中心と大きさ, {点: 画素}, 最初の向き)
# 点: eL,eR=瞳の中心（本人の左右） n=鼻先 m=口の中央 c=あご先
REF=dict(front=('04_lilica.png',(258,130,150),dict(eR=(239.5,140),eL=(281,131),n=(255,149.5),m=(264.5,161.5),c=(264,179)),(-15,5,-11)),
 side=('04_lilica.png',(640,110,190),dict(eR=(674.5,115),n=(695,128),m=(688,145.5),c=(681,163.5)),(-90,0,0)),
 smug=('04_lilica_v2.png',(1430,160,200),dict(eR=(1425,140),eL=(1476,144.5),n=(1478,153),m=(1463,171),c=(1476,206)),(-34,-16,0)),
 chant=('04_lilica.png',(1435,645,150),dict(eR=(1405,636),eL=(1463,636),n=(1436,652),m=(1435,671),c=(1435,694)),(0,3,0)))
BOX=dict(smug2=('04_lilica_v2.png',(1445,150,150)),smug1=('04_lilica.png',(1452,125,150)),shock=('04_lilica_v2.png',(1450,418,150)),front=('04_lilica.png',(258,130,130)),chant=('04_lilica.png',(1435,645,130)),side=('04_lilica.png',(655,120,130)))
EXP=dict(smug2=dict(blink=.36,bangry=.0,smile=.25),smug1=dict(blink=.36,bangry=.0,smile=.25),shock=dict(wide=1.,a=.6,o=.4,bangry=.1),chant=dict(blink=1.,o=.9,bangry=.6))   # その絵の表情に近い動き
def P3(I=(43.,94.4),tip=70.5,m=38): return dict(eL=(I[0],79,I[1]),eR=(-I[0],79,I[1]),n=(0,115,tip),m=(0,101,m),c=(0,86,0))
def basis(y,p):
    a,b=np.radians(y),np.radians(p); fw=np.array([np.sin(a)*np.cos(b),np.cos(a)*np.cos(b),np.sin(b)]); rt=np.array([np.cos(a),-np.sin(a),0]); return rt,np.cross(rt,fw)*np.sign(np.cross(rt,fw)[2])
def solve(k,fix=None):
    f,box,L,s0=REF[k]; W=P3(); K=list(L); X=np.array([W[q] for q in K],float); T=np.array([L[q] for q in K],float)
    def pr(q,X=X):
        y,p,r,s,tx,ty=q; rt,up=basis(y,p); x=X@rt*s; z=-(X@up)*s; c,sn=np.cos(np.radians(r)),np.sin(np.radians(r)); return np.stack([x*c-z*sn+tx,x*sn+z*c+ty],1)
    lam=.12; g=lambda q:np.r_[(pr(q)-T).ravel(),(np.array(q[:3])-s0)*lam*.5,(q[3]-dict(smug=.74,chant=.64).get(k,.5))*20]
    q=least_squares(g,[*s0,.5,*T.mean(0)]).x; print(k,q.round(2),'点のずれ(画素)',np.hypot(*(pr(q)-T).T).round(1)); return q
def fitted(k):
    """fit.py が輪郭から求めた向き"""
    return np.load(C.replace('/../../concept/','')+'/face_fit.npz')['q_'+k]
def lay(S,out,ks=None,n=600):
    ks=ks or ['smug2','smug1','shock','front','chant','side']
    """S(yaw)=Scene の部品。上=設定画、中=模型、下=重ね"""
    import view as V; W=Image.new('RGB',(n*len(ks),n*3))
    for i,k in enumerate(ks):
        f,(bx,by,h)=BOX[k]; y,p,r,s,tx,ty=solve(k) if k=='side' else fitted(k); im=Image.open(C+f).convert('RGB').transform((n,n),Image.EXTENT,(bx-h/2,by-h/2,bx+h/2,by+h/2),3); rt,up=basis(y,p); c,sn=np.cos(np.radians(r)),np.sin(np.radians(r)); dx,dy=(bx-tx),(by-ty); u=(dx*c+dy*sn)/s; w=-(-dx*sn+dy*c)/s; N=int(n*1.5)
        m=V.Scene(S(y,EXP.get(k,{}))).shot(y,p,tuple(rt*u+up*w),h/s*1.5,(N,N),light=V.follow(y)).rotate(-r,3,fillcolor=(255,240,222)).crop(((N-n)//2,(N-n)//2,(N+n)//2,(N+n)//2)); W.paste(im,(i*n,0)); W.paste(m,(i*n,n)); W.paste(Image.blend(im,m,.5),(i*n,2*n))
    W.save(out,quality=92)
if __name__=='__main__':
    import face,sys; o='/tmp/l2/fc'; P=face.shape(); face.paint(P,face.CFG,o); lay(lambda y,e:face.scene(P,o,e,y),'/tmp/l2/lay.jpg')
