# 設定画の顔6枚の輪郭と目、口から、向きと顔の丸みを一緒に求める。結果は face_fit.npz（face.py が読む）
# 横顔の中央の線と正面の幅は動かさず、頬と口のわきの前後(dy)と、あごの線の高さ(dz)だけを直す
import sys,os,numpy as np; from scipy.optimize import least_squares
import face,lay
# 名前: 輪郭の点（描かれた線の中央）、目と口の点（重み付き。Noneはその軸を使わない）、最初の向き(横,縦,傾き,縮尺)
D=dict(
 smug2=([(1486,150),(1489,156),(1491.5,162),(1492.5,170),(1491.5,178),(1489.5,185),(1486,193),(1482.5,201),(1480,206),(1470,209.3),(1458,208),(1445,206.5),(1435,204.5),(1425,201.5)],dict(eR=(1424.5,139),eL=(1475.5,142.5),m=(1462,171)),(-36,-14,-12,.75)),
 smug1=([(1493,119),(1496,127),(1499,134),(1500.2,141),(1499,149),(1496,158),(1493,167),(1489.5,176),(1487,182.5),(1475,184.5),(1465,183.8),(1455,182.8),(1445,181),(1435,179),(1426,176)],dict(eR=(1427.5,109.5),eL=(1481.5,115),m=(1467,141.5)),(-36,-14,-12,.75)),
 shock=([(1494,413),(1495.5,419),(1498.5,426),(1499.2,434),(1498,441),(1495,449),(1490,458),(1485.5,466),(1482,473),(1470,476.7),(1460,475.8),(1450,474.5),(1440,471.5),(1430,468.5)],dict(eR=(1426.5,407),eL=(1482,401),m=(1469,None)),(-38,-5,-12,.74)),
 front=([(219.2,138.3),(221.7,142.5),(225,146.7),(231.7,157.5),(235,165),(239.2,169.6),(245,172.9),(251.7,175.4),(258.3,178.3),(265.4,180.7),(271.7,177.5),(278.3,172.5),(285,166.3),(290.8,160.4),(294.2,155),(295.7,150)],dict(eR=(239.6,139.6),eL=(281.3,130),m=(264.2,160.8),n=(255,149)),(-10,0,-12,.5)),
 chant=([(1386.2,633),(1387,642),(1390,650),(1393,658),(1396.5,665),(1401.5,671.5),(1408,676.5),(1416,682),(1425,687.5),(1431,691.5),(1435.7,694),(1441,691),(1448,687),(1455,682.5),(1462,677),(1468,670.5),(1472.5,663),(1475,657),(1478.5,648),(1480.5,640)],dict(eR=(1405,None),eL=(1463.5,None),n=(1435.7,652)),(0,3,0,.64)))
GX=np.array([10.,24,38,52,66]); GZ=np.arange(4.,100,14); SG=(13.,13.)
def dense(P,n=5):
    s=P['skin']; t=s['v'][s['f']]; t=t[(np.abs(t[...,0]).max(1)<72)&~((np.abs(t[...,0]).max(1)>56)&(t[...,1].min(1)<14))&(t[...,1].min(1)>-15)&(t[...,2].max(1)<128)&(t[...,2].min(1)>-12)]; r=np.random.RandomState(0); q=r.rand(n,len(t),2); q=np.where(q.sum(2,keepdims=True)>1,1-q,q); return np.vstack([t.mean(1),(t[None,:,0]+q[...,:1]*(t[None,:,1]-t[None,:,0])+q[...,1:]*(t[None,:,2]-t[None,:,0])).reshape(-1,3)])
def mat(q): y,p,ro,s=q[:4]; rt,up=lay.basis(y,p); c,k=np.cos(np.radians(ro)),np.sin(np.radians(ro)); return s*np.stack([c*rt+k*up,k*rt-c*up])
pr=lambda q,X:X@mat(q).T+np.array(q[4:6])
def basis(X):
    """|x|と高さの格子に置いた、なめらかな山。顔の前だけに効き、中央の線では0"""
    a=np.abs(X[:,0]); B=np.exp(-((a[:,None]-GX)/SG[0])**2)[:,:,None]*np.exp(-((X[:,2:]-GZ)/SG[1])**2)[:,None,:]; return B.reshape(len(X),-1)*(np.maximum(face.F.ss(1,9,a),.8*face.F.ss(34,14,X[:,2]))*face.F.ss(-5,25,X[:,1]))[:,None]
def move(p,C):
    q=p.copy(); B=basis(p); q[:,1]+=B@C[:,0]; return q
PW=float(os.environ.get('PW','.6'))
class V:
    def __init__(s,k): c,l,q=D[k]; s.k=k; s.c=np.array(c,float); s.o=np.array([s.c[:,0].mean(),s.c[:,1].mean()-6]); d=s.c-s.o; s.a=np.arctan2(d[:,1],d[:,0]); s.r=np.hypot(*d.T); t=np.gradient(s.c,axis=0); n=np.stack([t[:,1],-t[:,0]],1); n/=np.linalg.norm(n,axis=1,keepdims=True); n*=np.sign((n*d).sum(1))[:,None]; s.n=n; s.l=l; j=np.argmax(s.c@(np.array([.75,1.]) if k[:2]!='ch' and k!='front' else np.array([0,1.]))); s.w=1+1.6*np.exp(-(np.linalg.norm(s.c-s.c[j],axis=1)/6)**2); s.q0=np.array(q[:3],float); s.q=np.array(q,float)
    def hit(s,q,X):
        Y=pr(q,X)-s.o; a=np.arctan2(Y[:,1],Y[:,0]); R=np.hypot(*Y.T); I=[]
        for b in s.a: m=np.flatnonzero(np.abs((a-b+np.pi)%(2*np.pi)-np.pi)<.045); I.append(m[R[m].argmax()] if len(m) else 0)
        I=np.array(I); return I,R[I]+3.4*q[3]*.5
    def pts(s,q):
        W=lay.P3(); W['n']=(0,115,68); Y=pr(q,np.array([W[k] for k in s.l],float)); return np.array([(Y[i,j]-v[j])*(1.3 if k[0]=='e' else .8) for i,(k,v) in enumerate(s.l.items()) for j in (0,1) if v[j] is not None])
    def pose(s,X):
        if len(s.q)==4: s.q=np.r_[s.q,0,0]; T=pr(s.q,X); s.q[4:]=s.c.mean(0)-pr(s.q,X[np.abs(X[:,2]-40)<40]).mean(0)
        u=(s.n*np.stack([np.cos(s.a),np.sin(s.a)],1)).sum(1); g=lambda q:np.r_[(s.hit(q,X)[1]-s.r)*u*s.w,s.pts(q)*1.2,(np.array(q[:3])-s.q0)*((.45,.45,.15) if s.k[:2]!='sm' else (.45,PW,.15))]; o=least_squares(g,s.q,diff_step=.012,x_scale=[10,10,10,.08,5,5],max_nfev=18,loss='soft_l1',f_scale=2.); s.q=o.x; s.u=u
    def err(s,X): return (s.hit(s.q,X)[1]-s.r)*s.u
def fit(P,rounds=4,reg=.12,smooth=float(os.environ.get('SM','1.5'))):
    X0=dense(P); B0=basis(X0); n=B0.shape[1]; C=np.zeros((n,2)); S=[V(k) for k in D]; X=X0[::3]; B=B0[::3]; BZ=B*0
    g=len(GX),len(GZ); L=[]
    for i in range(g[0]):
        for j in range(g[1]):
            for di,dj in ((1,0),(0,1)):
                if i+di<g[0] and j+dj<g[1]: r=np.zeros(n); r[i*g[1]+j]=1; r[(i+di)*g[1]+j+dj]=-1; L.append(r)
    L=np.array(L)*smooth*.25; c=np.array([(0.,87,z) for z in range(0,34,4)]); R=np.vstack([L,np.eye(n)*reg,basis(c)*1.2])   # 最後は、横顔のあごの線をなるべく動かさない重み
    for it in range(rounds+1):
        Y=move(X,C); [s.pose(Y) for s in S]; E={s.k:s.err(Y) for s in S}; print(it,{k:(round(float(np.sqrt((e**2).mean())),2),round(float(np.abs(e).max()),1)) for k,e in E.items()},flush=True)
        if it==rounds: break
        A=[];b=[]
        for s in S:
            I,_=s.hit(s.q,Y); M=mat(s.q); w=s.w*np.exp(-(np.abs(E[s.k])/8)**2)
            for i,e,nn,ww in zip(I,E[s.k],s.n,w): d=nn@M; A.append(ww*np.r_[B[i]*d[1],BZ[i]*d[2]]); b.append(ww*(-e+B[i]@C[:,0]*d[1]+BZ[i]@C[:,1]*d[2]))
        A=np.array(A); Z=np.zeros_like(R); K=np.vstack([A,np.hstack([R,Z]),np.hstack([Z,R*1.5])]); x=np.linalg.lstsq(K,np.r_[b,np.zeros(len(K)-len(b))],rcond=None)[0]; C=C*.35+.65*np.stack([x[:n],x[n:]],1)
    return C,S,E
if __name__=='__main__':
    f=lay.C.replace('/../../concept/','')+'/face_fit.npz'; old=dict(np.load(f)) if os.path.exists(f) and 'again' in sys.argv else None
    P=face.shape(fit=bool(old)); C,S,E=fit(P); C=C+(old['C'] if old else 0); np.savez(f,C=C,**{'q_'+s.k:s.q for s in S}); print('前後の動き 最大',np.abs(C[:,0]).max().round(1),'高さ',np.abs(C[:,1]).max().round(1))
    for s in S: print(s.k,s.q.round(2),E[s.k].round(1).tolist(),s.pts(s.q).round(1).tolist())
