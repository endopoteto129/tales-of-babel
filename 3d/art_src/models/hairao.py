# 髪の房どうしの重なりにできる暗がりを、頂点ごとに求める（0=開けている、1=奥まっている）
import numpy as np
def bake(P,mats,cell=.8,reach=9.,rays=28):
    """P=部品の列（体の単位）。mats=髪の材質名。戻り値 {部品の番号: 頂点ごとの暗さ}"""
    H=[i for i,p in enumerate(P) if p.mat in mats and len(p.f)]
    if not H: return {}
    S=[]
    for i in H:   # 面の上に点をまいて、細かい升目に「髪がある」と印を付ける
        p=P[i]; T=np.array([(q[0],q[k],q[k+1]) for q in p.f for k in range(1,len(q)-1)]); a,b,c=(p.v[T[:,k]] for k in range(3)); L=np.max([np.linalg.norm(b-a,axis=1),np.linalg.norm(c-a,axis=1),np.linalg.norm(c-b,axis=1)],0); n=np.ceil(L/(cell*.8)).astype(int).clip(1,40)
        for m in np.unique(n): g=np.array([(u/m,v/m) for u in range(m+1) for v in range(m+1-u)]); k=n==m; S.append((a[k,None]+(b-a)[k,None]*g[None,:,:1]+(c-a)[k,None]*g[None,:,1:]).reshape(-1,3))
    S=np.concatenate(S); lo=S.min(0)-reach-cell*3; N=np.ceil((S.max(0)+reach+cell*3-lo)/cell).astype(int); G=np.zeros(N,bool); G[tuple(((S-lo)/cell).astype(int).T)]=True
    k=np.arange(rays)+.5; ph=np.arccos(1-k/rays*.92); th=np.pi*(1+5**.5)*k; D=np.stack([np.cos(th)*np.sin(ph),np.sin(th)*np.sin(ph),np.cos(ph)],1); w=D[:,2]+.15; out={}
    for i in H:
        p=P[i]; n=np.asarray(p.n if p.n is not None else np.tile([0,0,1.],(len(p.v),1)),float); n=n/np.maximum(np.linalg.norm(n,axis=1,keepdims=True),1e-9); a=np.cross(n,np.where(np.abs(n[:,2:])<.9,[[0,0,1.]],[[1.,0,0]])); a/=np.maximum(np.linalg.norm(a,axis=1,keepdims=True),1e-9); b=np.cross(n,a); o=np.zeros(len(p.v))
        for d,wt in zip(D,w):
            r=a*d[0]+b*d[1]+n*d[2]; hit=np.zeros(len(o))
            for t in np.arange(cell*1.6,reach,cell*.9): q=tuple(((p.v+n*cell*.9+r*t-lo)/cell).astype(int).T); hit=np.maximum(hit,G[q]*(1-t/reach*.7))
            o+=hit*wt
        out[i]=o/w.sum()
    a=np.concatenate(list(out.values())); print("髪の暗がり",np.percentile(a,[10,30,50,70,90]).round(2)); return out
