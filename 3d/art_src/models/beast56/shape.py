# 獣型モデルの道具：丸い断面の鎖をなめらかにつないだ体、毛の房、結晶。単位は設定画の画素（x=左+, y=前+, z=上+）
import os,sys; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))+'/../ren56')
import numpy as np
from core import Part,normals,interp,marching,simplify
from cloth import U,path3
class Body:
    """chain: (x,y,z,rx,rz) の列。rx=横の半径, rz=縦の半径。k=つなぎ目のなめらかさ"""
    def __init__(s): s.c=[]
    def add(s,pts,k=10): s.c.append((np.array(pts,float),k)); return s
    def field(s,P):
        P=np.asarray(P,float); d=None
        for pts,k in s.c:
            b=np.full(len(P),1e9)
            for a,c in zip(pts[:-1],pts[1:]):
                e=c[:3]-a[:3]; t=np.clip((P-a[:3])@e/max(e@e,1e-9),0,1); r=a[3:]+(c[3:]-a[3:])*t[:,None]; q=P-a[:3]-t[:,None]*e; m=np.minimum(r[:,0],r[:,1])
                l=np.sqrt((q[:,0]/r[:,0])**2+(q[:,1]/r[:,1])**2+(q[:,2]/r[:,1])**2); b=np.minimum(b,(l-1)*m)
            if d is None: d=b
            else: h=np.clip(0.5+0.5*(d-b)/k,0,1); d=d*(1-h)+b*h-k*h*(1-h)
        return d
    def mesh(s,step=4.0,keep=0.35):
        A=np.concatenate([c for c,_ in s.c]); r=A[:,3:].max(1)[:,None]; lo=(A[:,:3]-r).min(0)-3*step; hi=(A[:,:3]+r).max(0)+3*step; ax=[np.arange(l,h,step) for l,h in zip(lo,hi)]
        G=np.stack(np.meshgrid(*ax,indexing='ij'),-1).reshape(-1,3); D=np.concatenate([s.field(g) for g in np.array_split(G,12)]).reshape([len(a) for a in ax]); v,f=marching(-D,lo,step,0.0)[:2]
        v,f=simplify(v,f,int(len(f)*keep))[:2]; e=0.6; n=U(np.stack([s.field(v+o)-s.field(v-o) for o in np.eye(3)*e],1)); f=[tuple(q) for q in f]
        if (normals(v,f)*n).sum()<0: f=[q[::-1] for q in f]
        return v,f,n
    def hit(s,p,d):   # p から d 方向へ進み、表面の点と向きを返す
        p=np.array(p,float); d=U(np.array(d,float)); t=0
        for _ in range(80): t+=np.clip(s.field((p+d*t)[None])[0],-12,12)*0.7
        assert abs(t)<400,('面に当たらない',p,d)
        q=p+d*t; n=U(np.array([s.field((q+o)[None])[0]-s.field((q-o)[None])[0] for o in np.eye(3)*0.5])); return q,n
def tuft(path,up,w,mat='tuft',th=0.35,n=9,wide=0.35,ol=0.8,name='tuft'):
    """毛の房：根元から先へ細くなる、三角断面の葉"""
    p=path3(path,n); t=np.linspace(0,1,n); W=w/2*np.where(t<wide,0.62+0.38*np.sin(t/wide*np.pi/2),(1-np.clip((t-wide)/(1-wide),0,1)**1.25)**1.1); tan=U(np.gradient(p,axis=0)); u=np.array(up,float); V=[];uv=[]
    for i in range(n):
        u=U(u-tan[i]*(u@tan[i])); s=np.cross(tan[i],u); h=W[i]*th*2
        for a,b in ((-1,0),(-0.45,0.75),(0,1),(0.45,0.75),(1,0),(0,-0.35)): V.append(p[i]+s*a*W[i]+u*b*h); uv.append((0.5+a/2,1-t[i]))
    m=6; F=[(i*m+k,i*m+(k+1)%m,(i+1)*m+(k+1)%m,(i+1)*m+k) for i in range(n-1) for k in range(m)]; V=np.array(V)
    if (normals(V,F)*(V-np.repeat(p,m,0))).sum()<0: F=[f[::-1] for f in F]
    q=Part(name,V,F,mat,np.array(uv),None,ol); q.root=p[0]
    if name=='tuft' and mat!='bone':   # 毛：1枚ずつの面でなく、根元の体の向きで明暗を付ける（葉や羽に見せない）。線は先だけ太く
        u0=U(np.array(up,float)); own=normals(V,q.f); m0=np.repeat(t,m); q.n=U(u0*0.95+np.repeat(tan,m,0)*0.10+own*0.30); q.ol=ol*np.clip((m0-0.5)/0.3,0,1); q.fur=True
    return q
def crystal(base,tip,w,mats=('cr_lit','cr_mid','cr_dark'),k=6):
    """両端のとがった六角の結晶。面ごとに色を分ける"""
    base,tip=np.array(base,float),np.array(tip,float); e=U(tip-base); L=np.linalg.norm(tip-base); a=U(np.cross(e,[0.3,0.2,1])); b=np.cross(e,a); R=lambda s,r:[base+e*L*s+(a*np.cos(q)+b*np.sin(q))*r for q in np.linspace(0,2*np.pi,k+1)[:-1]]
    r0,r1=R(0.18,w*0.42),R(0.62,w*0.5); P=[]
    for i in range(k):
        j=(i+1)%k
        for vs,m in (([r0[i],r0[j],r1[j],r1[i]],mats[(0,1,2,1,0,1)[i]]),([r1[i],r1[j],tip],mats[(1,0,1,2,2,0)[i]]),([base,r0[j],r0[i]],mats[2])):
            v=np.array(vs); f=[tuple(range(len(vs)))]
            if normals(v,f)[0]@(v.mean(0)-(base+e*(v.mean(0)-base)@e))<0: f=[f[0][::-1]]
            P.append(Part('crystal',v,f,m,None,None,0.0))
    V=np.array([base]+r0+r1+[tip]); F=[(0,1+(i+1)%k,1+i) for i in range(k)]+[(1+i,1+(i+1)%k,1+k+(i+1)%k,1+k+i) for i in range(k)]+[(1+k+i,1+k+(i+1)%k,1+2*k) for i in range(k)]
    if (normals(V,F)*(V-V.mean(0))).sum()<0: F=[f[::-1] for f in F]
    P.append(Part('crystal_ink',V-U(V-V.mean(0))*0.6,F,mats[1],None,None,1.0)); return P
