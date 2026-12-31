# 髪の輪郭を、設定画の3枚（正面・横・反転した後ろ姿）の輪郭へ寄せる。xvfb-run -a python3 fit.py
import numpy as np,match as M,hair,face,view as V,os,sys
from scipy.spatial import cKDTree as KD
from scipy import ndimage as N
M.BYAW[0]=180+hair.BY; HERE=os.path.dirname(os.path.abspath(__file__))
def edge(R,v,hairmask):
    """輪郭の点（頭の単位）。hairmask=髪と肌の境目も含める"""
    m=(R==1) if hairmask else (R>0); m=N.binary_opening(m,iterations=2) if hairmask else m; e=m&~N.binary_erosion(m); y,x=np.nonzero(e); u=(x-540)/3; z=140-(y-540)/3; cx=-80+V.CHIN if v=='side' else 0; q=np.stack([u+cx,z],1); k=q[:,1]>6
    if v=='side': k&=~((q[:,0]>40)&(q[:,1]<90))&~((q[:,0]>52)&(q[:,0]<90)&(q[:,1]>84)&(q[:,1]<137))&~((q[:,0]>-32)&(q[:,0]<8)&(q[:,1]<116)&(q[:,1]>50))&~((q[:,0]>-12)&(q[:,1]<70))
    if v=='front': a=np.abs(q[:,0]); k&=~((a<64)&(a>18)&(q[:,1]<128)&(q[:,1]>74))&~((a<50)&(q[:,1]<76))
    if v=='back': k&=~((q[:,0]>44)&(q[:,1]<62))
    return q[k][::3]
def smooth(f,R,n):
    """束ごとに、流れに沿って・幅の方向にならす（ぎざぎざにしない）"""
    o=f.copy(); i=0
    for (nm,p),k in zip(R,n):
        c=91 if nm=='base' else 12
        if nm=='loop': o[i:i+k]=0; i+=k; continue
        g=f[i:i+k].reshape(-1,c,2); g=N.gaussian_filter1d(g,1.1,axis=0,mode='nearest'); o[i:i+k]=N.gaussian_filter1d(g,2.,axis=1,mode='wrap').reshape(-1,2); i+=k
    return o
def run(face_parts,its=12,rad=13.,sg=8.):
    R=hair.parts(False); n=[len(p['v']) for _,p in R]; O=np.vstack([p['v'] for _,p in R]); D=dict(front=np.zeros_like(O),side=np.vstack([p['vs'] for _,p in R]),back=np.vstack([p['vb'] for _,p in R])); S0=D['side'].copy(); B0=D['back'].copy()
    for v in ('front','side','back'):
        a=np.radians(M.cam(v)['yaw']); rt=np.array([np.cos(a),-np.sin(a),0]); fp=face_parts(M.cam(v)['yaw']); A=M.aregions(v); T=[edge(A,v,h) for h in (0,1)]
        for it in range(its):
            X=O+D['front']+(D[v] if v!='front' else 0); i=0; ps=[]
            for (_,p),k in zip(R,n): ps.append(dict(p,v=X[i:i+k],rid=1)); i+=k
            B=M.regions(M.mrender(fp+ps,v)); P=[];G=[]
            for h in (0,1):
                s=T[h]; m=edge(B,v,h); d,j=KD(s).query(m); k=d<rad; P.append(m[k]); G.append((s[j]-m)[k]); d2,j2=KD(m).query(s); k=d2<rad; P.append(m[j2][k]); G.append((s-m[j2])[k])
                if it in (0,its-1): print(v,it,'髪と肌' if h else '外の形','平均',round(np.r_[d,d2].clip(0,40).mean(),2),'95%',round(np.percentile(np.r_[d,d2],95),1))
            P=np.vstack(P); G=np.vstack(G); q=np.stack([X@rt,X[:,2]],1); t=KD(P); d,j=t.query(q,k=60); w=np.exp(-(d/sg)**2/2)+1e-9; f=(G[j]*w[...,None]).sum(1)/w.sum(1)[:,None]*np.exp(-(d[:,0]/22)**2)[:,None]*.7; f=smooth(f,R,n); D[v]+=f[:,:1]*rt+f[:,1:]*[0,0,1]
    np.savez_compressed(HERE+'/hair_fit.npz',d=D['front'].astype('f4'),s=(D['side']-S0).astype('f4'),b=(D['back']-B0).astype('f4'))
if __name__=='__main__':
    if len(sys.argv)>1: import pickle; P=pickle.load(open(sys.argv[1],'rb'))
    else: P=face.shape(); face.paint(P,face.CFG,'/tmp/r2/fc')
    run(lambda y:face.scene(P,'/tmp/r2/fc',{},y)+[hair.neck()])
