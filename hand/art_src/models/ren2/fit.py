# 髪の輪郭を、設定画の正面と横の輪郭へ寄せる。形は一つだけなので、正面で左右と高さ、横で前後と高さを直す
# xvfb-run -a python3 fit.py [顔の pickle]
import numpy as np,match as M,hair,face,view as V,os,sys
from scipy.spatial import cKDTree as KD
from scipy import ndimage as N
HERE=os.path.dirname(os.path.abspath(__file__))
def edge(R,v):
    m=(R>0); e=m&~N.binary_erosion(m); y,x=np.nonzero(e); q=np.stack([(x-540)/3+(-80+V.CHIN if v=='side' else 0),140-(y-540)/3],1); k=q[:,1]>8
    if v=='side': k&=~((q[:,0]>-12)&(q[:,1]<104))
    if v=='front': k&=~((np.abs(q[:,0])<42)&(q[:,1]<40))
    return q[k][::3]
def run(fp,its=18,rad=30.,sg=9.):
    R=hair.parts(False); n=[len(p['v']) for _,p in R]; O=np.vstack([p['v'] for _,p in R]); D=np.zeros_like(O); T={v:edge(M.aregions(v),v) for v in ('front','side')}
    for it in range(its):
        for v in T:
            a=np.radians(M.cam(v)['yaw']); rt=np.array([np.cos(a),-np.sin(a),0]); X=O+D; i=0; ps=[]
            for (_,p),k in zip(R,n): ps.append(dict(p,v=X[i:i+k],rid=1)); i+=k
            s=T[v]; m=edge(M.regions(M.mrender(fp[v]+ps,v)),v); d,j=KD(s).query(m); k=d<rad; P=[m[k]]; G=[(s[j]-m)[k]]; d2,j2=KD(m).query(s); k=d2<rad; P.append(m[j2][k]); G.append((s-m[j2])[k])
            if it in (0,its-1): print(v,it,'平均',round(np.r_[d,d2].mean(),2),'95%',round(np.percentile(np.r_[d,d2],95),1))
            P=np.vstack(P); G=np.vstack(G); q=np.stack([X@rt,X[:,2]],1); d,j=KD(P).query(q,k=50); w=np.exp(-(d/sg)**2/2)+1e-9; f=(G[j]*w[...,None]).sum(1)/w.sum(1)[:,None]*np.exp(-(d[:,0]/16)**2)[:,None]*.6; i=0
            for (nm,p),k in zip(R,n):   # 断面は一緒に動かし、流れに沿ってならす。束の形を保つため
                if nm in ('base','loop'): f[i:i+k]=0; i+=k; continue
                g=f[i:i+k].reshape(-1,12,2); c=g.mean(1,keepdims=True); g=c+.45*(g-c); g=N.gaussian_filter1d(g,1.8,axis=0,mode='nearest'); f[i:i+k]=g.reshape(-1,2); i+=k
            D+=f[:,:1]*rt+f[:,1:]*[0,0,1]
    np.savez_compressed(HERE+'/hair_fit.npz',d=D.astype('f4'))
if __name__=='__main__':
    if len(sys.argv)>1: import pickle; P=pickle.load(open(sys.argv[1],'rb'))
    else: P=face.shape(); face.paint(P,face.CFG,'/tmp/r2/fc')
    run({v:face.scene(P,'/tmp/r2/fc',{},M.cam(v)['yaw'])+[hair.neck()] for v in ('front','side')})
