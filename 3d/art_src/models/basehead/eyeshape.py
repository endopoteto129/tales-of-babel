# 目の開きを設定画の形に合わせ、まぶたの線・まつ毛・白目に落ちる影を、開きの縁に沿った帯として作る
# 帯は縁の点と同じ量だけ動くので、まばたきや表情でも線がまぶたから離れない
import numpy as np, basehead as B
from PIL import Image
from scipy.interpolate import PchipInterpolator as PI, LinearNDInterpolator as LI, NearestNDInterpolator as NI
rgb=lambda h:np.array([int(h[i:i+2],16) for i in (1,3,5)],float)
def loop(d):
    """肌の面の、本人の左目の縁を一周する点の番号"""
    v,f=d['v'],d['f']; _,ix,w=np.unique(np.round(v,6),axis=0,return_index=True,return_inverse=True); w=w.ravel(); fw=w[f]; pos=v[ix]
    E=np.sort(np.vstack([fw[:,[0,1]],fw[:,[1,2]],fw[:,[2,0]]]),1); u,n=np.unique(E,axis=0,return_counts=True); adj={}
    for i,j in u[n==1]: adj.setdefault(i,[]).append(j); adj.setdefault(j,[]).append(i)
    seen=set()
    for s in adj:
        if s in seen: continue
        L=[s]; seen.add(s)
        while True:
            q=[k for k in adj[L[-1]] if k not in seen]
            if not q: break
            L.append(q[0]); seen.add(q[0])
        q=pos[L]
        if q[:,0].min()>8 and q[:,1].mean()>30: return ix[L]
def split(v,L):
    """縁を、目頭から目尻への上まぶたと下まぶたに分ける"""
    q=v[L]; a,b=int(q[:,0].argmin()),int(q[:,0].argmax()); n=len(L); f=lambda i,j:[L[k%n] for k in range(i,j+1 if j>=i else j+n+1)]; A,C=f(a,b),f(b,a)[::-1]
    return (A,C) if v[A][:,2].mean()>v[C][:,2].mean() else (C,A)
def surf(v,c,r=34):
    """目のまわりの顔の丸み y(x,z)。二次の面"""
    x=np.abs(v[:,0]); k=(np.hypot((x-c[0])/r,(v[:,2]-c[1])/r)<1)&(v[:,1]>30); F=lambda x,z:np.stack([np.ones_like(x),x,z,x*x,x*z,z*z],-1); q=np.linalg.lstsq(F(x[k],v[k,2]),v[k,1],rcond=None)[0]; return lambda x,z:F(np.abs(x),z)@q
def reshape(P,e):
    """縁を e['up'] / e['lo']（目頭から目尻へ (x,z)）の形へ動かし、まわりの面もなめらかに連れていく"""
    d=P['skin']; v=d['v']; L=loop(d); U,D=split(v,L); T={}
    for I,c in ((U,e['up']),(D,e['lo'])):
        q=v[I]; s=np.r_[0,np.cumsum(np.linalg.norm(np.diff(q[:,[0,2]],axis=0),axis=1))]; s/=s[-1]; c=np.array(c,float); t=np.r_[0,np.cumsum(np.linalg.norm(np.diff(c,axis=0),axis=1))]; t/=t[-1]
        for i,a in zip(I,np.stack([PI(t,c[:,0])(s),PI(t,c[:,1])(s)],1)): T[i]=a
    I=np.array(list(T)); src=v[I][:,[0,2]].copy(); dst=np.array([T[i] for i in I]); mv=dst-src; S=surf(v,src.mean(0)); R=e.get('reach',20.)
    def fn(p):
        p=p.copy(); sg=np.where(p[:,0]<0,-1.,1.); x=np.abs(p[:,0]); k=np.where((np.abs(x-src[:,0].mean())<60)&(np.abs(p[:,2]-src[:,1].mean())<50)&(p[:,1]>0))[0]
        for a in range(0,len(k),4000):
            i=k[a:a+4000]; g=np.hypot(x[i,None]-src[None,:,0],p[i,2,None]-src[None,:,1]); w=1/(g+.25)**3.5; m=(w@mv)/w.sum(1,keepdims=True); n=g.min(1); t=np.clip(1-n/R,0,1); t=t*t*(3-2*t); m*=t[:,None]
            m[:,0]*=np.clip((x[i]-1)/8,0,1); y0=S(x[i],p[i,2]); p[i,0]+=sg[i]*m[:,0]; p[i,2]+=m[:,1]; p[i,1]+=np.clip(S(x[i]+m[:,0],p[i,2])-y0,-6,6)
        return p
    return fn
def irisfit(P,e):
    """瞳を e['iris']=(x,z,横半径,縦半径) に置き、白目の丸みのすぐ前へ沿わせる"""
    cx,cz,rx,rz=e['iris']; w=P['white']['v']; w=w[w[:,0]>0]; c=(w[:,0].mean(),w[:,2].mean()); S=surf(w,c,60)
    al=np.asarray(P['iris']['tex'])[...,3]; H,W=al.shape
    for k,dy in (('iris',1.),('high',1.7)):
        d=P[k]; v=d['v']; i=np.clip((d['uv']*[W,H]).astype(int),0,[W-1,H-1]); sg=np.where(v[:,0]<0,-1.,1.); x=np.abs(v[:,0]); q=P['iris']; qu=np.clip((q['uv']*[W,H]).astype(int),0,[W-1,H-1]); on=(al[qu[:,1],qu[:,0]]>60)&(qu[:,1]<H*.85)&(q['v'][:,0]>0)
        if k=='iris': o=q['v'][on]; box=(o[:,0].min(),o[:,0].max(),o[:,2].min(),o[:,2].max())
        a,b,c0,c1=box; v[:,0]=sg*(cx+(x-(a+b)/2)*2*rx/(b-a)); v[:,2]=cz+(v[:,2]-(c0+c1)/2)*2*rz/(c1-c0); v[:,1]=S(np.abs(v[:,0]),v[:,2])+dy
        for m in d['m'].values(): m*=0
def lines(P,e,path,ink,wine,rim,crease=None):
    """まぶたの線とまつ毛。P['line'] を置き換える。絵は横=帯の内から外、縦=種類"""
    d=P['skin']; v=d['v']; L=loop(d); U,D=split(v,L); near=(v[:,0]>0)&(v[:,1]>20)&(np.hypot(v[:,0]-v[L][:,0].mean(),v[:,2]-v[L][:,2].mean())<60); xz=v[near][:,[0,2]]; yf=LI(xz,v[near,1]); yn=NI(xz,v[near,1]); mf={k:(LI(xz,m[near]),NI(xz,m[near])) for k,m in d['m'].items()}
    def at(q): y=yf(q); return np.where(np.isnan(y),yn(q),y)
    def mo(k,q): a=mf[k][0](q); return np.where(np.isnan(a),mf[k][1](q),a)
    V,T,F,M,o=[],[],[],{k:[] for k in d['m']},0
    c=v[L][:,[0,2]].mean(0)
    def ribbon(q,ms,row):   # q: (n,k,3) 帯の点, ms: 表情ごとの動き
        nonlocal o
        n,k=q.shape[:2]; V.append(q.reshape(-1,3)); T.append(np.stack(np.broadcast_arrays(np.linspace(.02,.98,k)[None],np.full((n,1),(row+.5)/4)),-1).reshape(-1,2)); g=[]
        for i in range(n-1):
            for j in range(k-1): a=o+i*k+j; g+=[(a,a+1,a+k+1),(a,a+k+1,a+k)]
        g=np.array(g); z=q.reshape(-1,3); fn=np.cross(z[g[:,1]-o]-z[g[:,0]-o],z[g[:,2]-o]-z[g[:,0]-o])[:,1].sum(); F.append(g if fn>0 else g[:,::-1]); o+=n*k
        for a in M: M[a].append(ms[a].reshape(-1,3))
    def band(I,wid,row,sgn,inn=.7):
        q=v[I]; p=q[:,[0,2]]; s=np.r_[0,np.cumsum(np.linalg.norm(np.diff(p,axis=0),axis=1))]; s/=s[-1]; t=np.gradient(p,axis=0); t/=np.linalg.norm(t,axis=1,keepdims=True); n=np.stack([-t[:,1],t[:,0]],1)*sgn; w=np.maximum(PI(*np.array(wid,float).T)(s),.02); R=[]; X={k:[] for k in M}
        for a in (-inn,0.,.35,.7,1.):
            r=p+n*(a if a<0 else (a*w)[:,None]); y=q[:,1]+.5 if a<=0 else np.maximum(at(r)+.55,0); R.append(np.stack([r[:,0],y,r[:,1]],1))
            for k in M: X[k].append(d['m'][k][I] if a<=0 else mo(k,r)*a+d['m'][k][I]*(1-a))
        ribbon(np.stack(R,1),{k:np.stack(X[k],1) for k in M},row); return p,n,w,s
    U,D=np.array(U),np.array(D); p,n,w,s=band(U,e['wu'],0,1.); 
    def spike(I,p,n,w,s,at_,dx,wide,row,bend=.12):   # 根もとの幅 wide から先へ細る1本
        i=int(np.abs(s-at_).argmin()); a=p[i]+n[i]*w[i]*.45; dx=np.array(dx,float); nn=np.array([-dx[1],dx[0]])/np.linalg.norm(dx); t=np.linspace(0,1,9)[:,None]; mid=a+dx/2+nn*bend*np.linalg.norm(dx); c_=(1-t)**2*a+2*t*(1-t)*mid+t*t*(a+dx); h=wide/2*(1-t[:,0])**.8+.03
        R=[];X={k:[] for k in M}
        for u in (-1,-.4,.4,1): r=c_+nn*(u*h)[:,None]; y=at(r)+.6+1.6*t[:,0]; R.append(np.stack([r[:,0],y,r[:,1]],1)); [X[k].append(np.repeat(d['m'][k][I[i]][None],9,0)) for k in M]
        ribbon(np.stack(R,1),{k:np.stack(X[k],1) for k in M},row)
    for q in e.get('spu',[]): spike(U,p,n,w,s,*q,0)
    p,n,w,s=band(D,e['wl'],1,-1.,.3)
    for q in e.get('spl',[]): spike(D,p,n,w,s,*q,1)
    # 上まぶたが白目と瞳に落とす影
    q=v[U]; W=P['white']['v']; W=W[W[:,0]>0]; S=surf(W,(W[:,0].mean(),W[:,2].mean()),60); h=e.get('shade',5.)*np.sin(np.pi*np.clip(np.linspace(.04,.97,len(U)),0,1))**.6; R=[]; X={k:[] for k in M}
    for a in (0,.33,.66,1.): z=q[:,2]+.4-h*a; R.append(np.stack([q[:,0],S(q[:,0],z)+2.2,z],1)); [X[k].append(d['m'][k][U]) for k in M]
    ribbon(np.stack(R,1),{k:np.stack(X[k],1) for k in M},2)
    V_,T_,F_=np.vstack(V),np.vstack(T),np.vstack(F); k=len(V_); mir=np.array([-1,1,1.]); P['line']=dict(v=np.vstack([V_,V_*mir]),uv=np.vstack([T_,T_]),f=np.vstack([F_,F_[:,::-1]+k]),m={a:np.vstack([np.vstack(M[a]),np.vstack(M[a])*mir]) for a in M}); P.pop('lash',None)
    u=np.linspace(0,1,256); I=np.zeros((256,256,4)); g=lambda a,b:np.clip((u-a)/(b-a),0,1)[:,None]
    I[:64,:,:3]=rgb(ink)*(1-g(.62,1))+rgb(wine)*g(.62,1); I[:64,:,3]=255*np.clip((1-u)/.10,0,1)      # 上：外の縁だけ赤みへ
    I[64:128,:,:3]=rgb(rim); I[64:128,:,3]=235*np.clip((1-u)/.25,0,1)
    I[128:192,:,:3]=rgb('#4a3558'); I[128:192,:,3]=255*.62*(1-u)**1.2
    Image.fromarray(I.astype('uint8')).save(path)
def lid(P):
    """上まぶたの縁 z(x)。二重の線を引く高さに使う"""
    d=P['skin']; U,_=split(d['v'],loop(d)); q=d['v'][U]; i=np.argsort(q[:,0]); return lambda x:np.interp(np.abs(x),q[i,0],q[i,2]),q[:,0].min(),q[:,0].max()
