# 設定画の顔の輪郭と目、口から、向きと顔の丸みを一緒に求める。結果は face_fit.npz（face.py が読む）
# 横顔の中央の線と正面の幅は動かさず、頬と口のわきの前後(dy)と、あごの線の高さ(dz)だけを直す
import sys,os,numpy as np; from scipy.optimize import least_squares
import face,lay
# 名前: 輪郭の点（描かれた線の中央）、目と口の点（重み付き。Noneはその軸を使わない）、最初の向き(横,縦,傾き,縮尺)
D=dict(
 grin=([(1445,150),(1442.5,159.2),(1440.1,164.7),(1436.9,169.7),(1433.8,174.1),(1430.9,178.3),(1428,182.2),(1425.3,186.3),(1422.6,190.7),(1420.2,195.5),(1417.5,197.3),(1410,195.3),(1400,191.5),(1390,187.3),(1380,183),(1370,178.5),(1361,174)],dict(eR=(1388,102.5),eL=(1435,126),n=(1431,141)),(-43,-18,0,.84)),
 blush=([(1435.8,690),(1433,694.8),(1430.2,699),(1424.8,706.4),(1422.3,709.9),(1419.6,713.1),(1416.7,716.2),(1413.6,719.4),(1405.5,722.4),(1399,719.8),(1393.3,716.5),(1385,711.8),(1378,707.6),(1370.9,703.3),(1367.5,700.9),(1364,698),(1356.6,690),(1351.5,682.5)],dict(eR=(1361.5,667),eL=(1408.5,649.5),m=(1401,697),n=(1377,683)),(22,8,-16,.66)),
 front=([(257.6,114),(258.3,118),(259.7,123),(262,127),(265.1,130.2),(267.6,132.7),(270.1,134.6),(272.3,136.2),(276,139.2),(280,142),(283.8,143.8),(287.3,144.6),(291.3,143.6),(293.3,142),(295.2,140.4),(297,138.7),(298.7,136.8),(300.3,134.8),(302.2,132.7),(304.2,130.2),(307.6,125.5),(310.3,120),(311.8,113),(312.6,107)],dict(eR=(265,104),eL=(300.5,99.3),m=(287,127.3),n=(281.5,117.5)),(6,9,-7,.46)))
SH=dict(shout=([(1334,428),(1336.6,434),(1339.7,440.2),(1342.9,446.2),(1346.6,451.4),(1350.3,455.9),(1422.3,454.1),(1426,449),(1429,443),(1431,436)],dict(eR=(1349.5,415.5),eL=(1402,407.5),n=(1366,438)),(20,4,-10,.68)))   # 口を大きく開けた絵は、向きだけを求める（あごが下がるため）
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
PW=float(os.environ.get("PW","1.5"))
class V:
    def __init__(s,k): c,l,q={**D,**SH}[k]; s.k=k; s.c=np.array(c,float); s.o=np.array([s.c[:,0].mean(),s.c[:,1].mean()-6]); d=s.c-s.o; s.a=np.arctan2(d[:,1],d[:,0]); s.r=np.hypot(*d.T); t=np.gradient(s.c,axis=0); n=np.stack([t[:,1],-t[:,0]],1); n/=np.linalg.norm(n,axis=1,keepdims=True); n*=np.sign((n*d).sum(1))[:,None]; s.n=n; s.l=l; j=np.argmax(s.c@(np.array([.75,1.]) if k=='grin' else np.array([0,1.]))); s.w=1+1.6*np.exp(-(np.linalg.norm(s.c-s.c[j],axis=1)/6)**2); s.q0=np.array(q[:3],float); s.q=np.array(q,float)
    def hit(s,q,X):
        Y=pr(q,X)-s.o; a=np.arctan2(Y[:,1],Y[:,0]); R=np.hypot(*Y.T); I=[]
        for b in s.a: m=np.flatnonzero(np.abs((a-b+np.pi)%(2*np.pi)-np.pi)<.045); I.append(m[R[m].argmax()] if len(m) else 0)
        I=np.array(I); return I,R[I]+3.4*q[3]*.5
    def pts(s,q):
        W=lay.P3(); W['n']=(0,115,66); Y=pr(q,np.array([W[k] for k in s.l],float)); return np.array([(Y[i,j]-v[j])*((2.2 if s.k=='grin' else 1.3) if k[0]=='e' else .8) for i,(k,v) in enumerate(s.l.items()) for j in (0,1) if v[j] is not None])
    def pose(s,X):
        if len(s.q)==4: s.q=np.r_[s.q,0,0]; T=pr(s.q,X); s.q[4:]=s.c.mean(0)-pr(s.q,X[np.abs(X[:,2]-40)<40]).mean(0)
        u=(s.n*np.stack([np.cos(s.a),np.sin(s.a)],1)).sum(1); g=lambda q:np.r_[(s.hit(q,X)[1]-s.r)*u*s.w,s.pts(q)*1.2,(np.array(q[:3])-s.q0)*((.45,.45,.15) if s.k!='grin' else (.3,PW,PW))]; o=least_squares(g,s.q,diff_step=.012,x_scale=[10,10,10,.08,5,5],max_nfev=18,loss='soft_l1',f_scale=2.); s.q=o.x; s.u=u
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
    P=face.shape(fit=bool(old)); C,S,E=fit(P); C=C+(old['C'] if old else 0); h=V('shout'); h.pose(move(dense(face.shape(fit=False)),C)); S.append(h); E['shout']=h.err(move(dense(face.shape(fit=False)),C)); np.savez(f,C=C,**{'q_'+s.k:s.q for s in S}); print('前後の動き 最大',np.abs(C[:,0]).max().round(1),'高さ',np.abs(C[:,1]).max().round(1))
    for s in S: print(s.k,s.q.round(2),E[s.k].round(1).tolist(),s.pts(s.q).round(1).tolist())
