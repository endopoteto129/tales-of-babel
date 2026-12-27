import numpy as np
from scipy.ndimage import gaussian_filter, gaussian_filter1d
from core import *
# 正面図・側面図から読んだ寸法表（あご先 z=0）
W=interp([(-2,3),(0,8),(3,11),(8,16.5),(14,23.5),(29,38),(36,45),(52,60),(66,68),(80,71.5),(100,75),(125,80),(150,83),(180,80),(205,71),(225,55),(238,38),(246,21),(250,6)])
F=interp([(-2,78),(0,82),(7,88),(14,90),(22,90),(31,95.5),(36,94.5),(44,99),(54,99),(68,98),(80,97),(92,95),(105,99),(125,101),(150,97),(180,86),(205,71),(225,51),(238,32),(246,14),(250,-2)])
B=interp([(-2,74),(0,64),(4,56),(9,44),(20,30),(33,16),(48,8),(60,2),(68,-30),(80,-68),(100,-100),(130,-114),(155,-116),(185,-108),(210,-90),(228,-66),(240,-44),(246,-28),(250,-12)])
NOSE=[(50,99),(54,103),(60,112),(66,118),(70,117.5),(80,109),(90,101),(99,95)]
NECK=(41,45); NCY=0.0; NR=(50,99); SCALP=138.0; EAR=(82,-10,92)   # 首の前後位置、鼻の範囲、頭皮を髪の下へ収め始める高さ、耳の位置
def ell(X,Y,Z,c,r): return ((X-c[0])/r[0])**2+((Y-c[1])/r[1])**2+((Z-c[2])/r[2])**2<1
P_FACE=2.35; M_FACE=26.0; HB=[(50,7),(56,9.5),(66,7.5),(80,5),(99,3.5)]   # 顔の正面の平らさ、顔の幅が最大になる前後位置、鼻の幅（鼻の範囲を50〜99に直した高さ）
SOCK=(-39,86,27,15,4.0); CHIN=9.0   # 目のくぼみ（中心x, z, 半幅, 半高さ, 深さ）、あご先を丸める高さ
S45=None; LIPS=(38,13,5.,1.8); CHINB=(8,14,7.,1.5); DENT=(23,12,4.5,-1.4); SMO=5.; LOWM=.45; JAWK=.9; UY=0.   # JAWK=あごの後ろ半分をすぼめる強さ。大きいほど、下から見た輪郭が卵形になる。 LOWM=あごの幅がいちばん広くなる前後位置（0=後ろ、1=正面）。前に寄せるほど、下から見たあごが丸くなる。S45=斜め45度から見た奥側の輪郭（高さごとの半径）。頬の張りの位置を決める。口元・あご先・くちびるの下のくぼみ=(高さ, 横幅, 縦幅, 出っ張り)
def section_p(w,m,fr,s45,z):
    """高さごとの輪の丸みを、斜め45度の輪郭が s45 になるように決める。正面の幅と横顔だけで決めると、頬が目の横で張り、あごがこける"""
    c=np.linspace(0,1,400)[None]; lo=np.full(len(w),1.15); hi=np.full(len(w),5.)
    for _ in range(26):
        p=((lo+hi)/2)[:,None]; g=((w[:,None]*c+m[:,None]+(fr-m)[:,None]*(1-c**p)**(1/p)).max(1))/np.sqrt(2)<s45; lo=np.where(g,p[:,0],lo); hi=np.where(g,hi,p[:,0])
    f=np.arange(z[0],z[-1],1.); return np.interp(z,f,gaussian_filter1d(np.interp(f,z,(lo+hi)/2),3.,mode='nearest'))
def head():
    """高さごとの輪を積んだ顔。正面は平らに近く、目の外側で横へ回る。鼻と目のくぼみは前後の押し引きで作る"""
    z=np.unique(np.r_[-1.2+15.2*np.linspace(0,1,12)**1.7,np.linspace(14,48,15),np.linspace(48,116,46),np.linspace(116,250,20)] if S45 is None else np.r_[-1.2+15.2*np.linspace(0,1,18)**1.6,np.linspace(14,50,33),np.linspace(50,116,58),np.linspace(116,250,30)]); fine=np.arange(-6,256,.5)
    sm=lambda f:np.interp(z,fine,gaussian_filter1d(f(np.clip(fine,-2,250)),4.0,mode='nearest'))
    w,fr,bk=sm(W),sm(F),sm(B); rd=np.sqrt(np.clip(1-((CHIN-z)/(CHIN+1.4)).clip(0,1)**2,.02,1)); w=w*rd; cc=fr-12; fr=cc+(fr-cc)*(.35+.65*rd); b9=np.interp(CHIN,z,bk); bk=np.where(z<CHIN,cc-(cc-b9)*rd,bk); low=bk+(fr-bk)*(.28 if S45 is None else LOWM)
    m=np.where(z<60,low,np.interp(z,[60,84,120,170],[np.interp(60,z,low),M_FACE,M_FACE-4,-8])); m=np.minimum(m,fr-14)
    pf=np.interp(z,[-2,JAW_Z,JAW_Z+26,125,170,250],[P_JAW-.05,P_JAW,P_FACE,P_FACE,2.1,2.0])
    if S45 is not None: m=np.minimum(np.interp(z,fine,gaussian_filter1d(np.interp(fine,z,m),6.,mode='nearest')),fr-14)
    if S45 is not None: pf=section_p(w,m,fr,np.interp(z,fine,gaussian_filter1d(interp(S45)(np.clip(fine,2,250)),SMO,mode='nearest')),z)
    c=np.r_[np.linspace(0,.16,9),np.linspace(.16,.86,22 if S45 is None else 38)[1:],[.9,.94,.97,.99,1.0]]; c=np.r_[-c[:0:-1],c]; bt=np.linspace(np.pi/2,3*np.pi/2,34)[1:-1]
    nf,na=len(c),len(c)+len(bt); V=np.zeros((len(z),na,3)); V[:,:,2]=z[:,None]
    V[:,:nf,0]=w[:,None]*c; fy=(1-np.abs(c)[None,:]**pf[:,None])**(1/pf[:,None]); V[:,:nf,1]=m[:,None]+(fr-m)[:,None]*fy
    sb=np.sin(bt)[None]; kb_=1+JAWK*(0 if S45 is None else 1)*np.clip((66-z)/34,0,1)[:,None]; V[:,nf:,0]=w[:,None]*np.sign(sb)*np.abs(sb)**kb_; V[:,nf:,1]=m[:,None]+(m-bk)[:,None]*np.cos(bt)
    x=V[:,:nf,0]; Z=z[:,None]
    # 鼻：細い稜線。鼻先だけ少し広い
    q=np.clip((z-NR[0])/(NR[1]-NR[0]),0,1); R=interp(NOSE)(np.clip(z,*NR)); hb=interp(HB)(50+49*q); hgt=np.maximum(R-fr,0)*np.clip(np.minimum((z-NR[0]+2)/4,(NR[1]+8-z)/10),0,1)
    r=np.abs(x)/hb[:,None]; V[:,:nf,1]+=hgt[:,None]*np.where(r<1,(1-r**1.35),0)
    if S45 is not None:   # 口元・くちびるの下・あご先は、横いっぱいの段にせず真ん中だけを動かす
        for zc,sx,sz,h in (LIPS,DENT,CHINB): V[:,:nf,1]+=h*np.exp(-(x/sx)**2-((Z-zc)/sz)**2)
    # 目のくぼみ：まぶたの線より内側を奥へ
    for s in (1,-1):
        e=((x-s*SOCK[0])/SOCK[2])**2+((Z-SOCK[1])/SOCK[3])**2; V[:,:nf,1]-=SOCK[4]*np.clip(1.25-e,0,1)**.8*(np.abs(x)>7)
    n0=len(z); V=V.reshape(-1,3); F_=[]
    for i in range(n0-1):
        for j in range(na): k=(j+1)%na; F_.append((i*na+j,i*na+k,(i+1)*na+k,(i+1)*na+j))
    for i,o in ((0,1),(n0-1,-1)):
        V=np.vstack([V,V[i*na:(i+1)*na].mean(0)]); q_=len(V)-1; F_+=[((i*na+j,q_,i*na+(j+1)%na) if o>0 else (i*na+j,i*na+(j+1)%na,q_)) for j in range(na)]
    v=V; f=F_
    if (normals(v,f)*(v-[0,0,110])).sum()<0: f=[t[::-1] for t in f]
    import hair as HR
    d=v-HR.C; r=np.linalg.norm(d,axis=1); lim=0.93/np.sqrt(((d/r[:,None]/HR.E)**2).sum(1)); kk=np.clip((v[:,2]-SCALP)/14,0,1); k2=np.where(r>lim,1+(lim/r-1)*kk,1); v=HR.C+d*k2[:,None]
    kb=np.clip((EAR[1]-4-v[:,1])/14,0,1)*np.clip((v[:,2]-34)/10,0,1)*np.clip((SCALP-v[:,2])/20,0,1); v=v*np.c_[1-.10*kb,1-.06*kb,np.ones(len(v))]   # 耳の後ろの地肌が、髪のすき間からとがって見えないように引っ込める
    n=normals(v,f)
    # 影の境目が顔を汚さないよう、顔の前半分の法線は大きな楕円の法線に置き換える
    e=np.stack([v[:,0]/95**2,(v[:,1]+10)/120**2,(v[:,2]-95)/190**2],1); e/=np.linalg.norm(e,axis=1,keepdims=True)
    k=np.clip((v[:,1]-5)/25,0,1)
    n=n*(1-k[:,None])+e*k[:,None]; n/=np.linalg.norm(n,axis=1,keepdims=True)
    uv=np.stack([(v[:,0]+100)/200,(v[:,2]+60)/320],1); b_=v[:,1]<20; uv[b_,0]=np.where(v[b_,0]>0,.99,.01)   # 横から後ろは絵の端（肌色）を引き伸ばす
    p=Part('head',v,f,'face',uv,n)
    # あごの裏＝あご先から耳の下へ引いた線より後ろ
    p.under=0. if S45 is None else (lambda t:t*t*(3-2*t))(np.clip((np.interp(v[:,1]-UY,[-20,0,20,35,50,65,72,78],[60,52,39,28,18,10,6,1])-v[:,2]+1.5)/4,0,1)); p.olw=1-0.45*((np.abs(v[:,0])<12)&(v[:,2]>NR[0]-3)&(v[:,2]<NR[1]+3)&(v[:,1]>85)); return p
NBD=(-10,14,7); NMAT='skin'; NTOP=62.; P_JAW=2.05; JAW_Z=34.   # 首に落ちるあごの影の境目（中央の高さ、前の下がり、左右の傾き）と、その材質
def neck():
    """首。あごの下に落ちる影は、いつも影色になる別の面として作る（斜めの境目）"""
    a=np.linspace(0,2*np.pi,32,endpoint=False); bd=NBD[0]-NBD[1]*np.cos(a)-NBD[2]*np.sin(a); out=[]
    for nm,zz,sh in (('neck',[np.full(32,-60.),np.full(32,-45.),bd],None),('neck_sh',[bd,bd*.4+10],2.0),('neck_in',[bd*.4+10,np.full(32,40.),np.full(32,NTOP)],2.0)):
        V=np.array([(NECK[0]*np.sin(t),NCY+4-8*np.clip((z[i]+60)/100,0,1)+NECK[1]*np.cos(t),z[i]) for z in zz for i,t in enumerate(a)]); F_=[(i*32+j,i*32+(j+1)%32,(i+1)*32+(j+1)%32,(i+1)*32+j) for i in range(len(zz)-1) for j in range(32)]
        if (normals(V,F_)*((V-[0,NCY,0])*[1,1,0])).sum()<0: F_=[t[::-1] for t in F_]
        n=(V-[0,NCY,0])*[1,1,0]; n/=np.linalg.norm(n,axis=1,keepdims=True)
        if sh: t=np.clip((V[:,2]-np.tile(bd,len(zz)))/26,0,1)[:,None]; n=n*(1-t)+np.array([0,0,-1.])*t   # 上へ行くほど、ふさぐ板と同じ真下向きに。面の向きの差から画面処理の線が出ないように
        p=Part(nm,V,F_,NMAT if sh else 'skin',None,n/np.linalg.norm(n,axis=1,keepdims=True)); p.th=sh
        if nm=='neck_in': p.ol=0.   # 頭の中へ入る部分の輪郭線が、あごの横やうなじへ細い線になって抜けないように
        out.append(p)
    # 顔の内側に立てる板。うなじの下からのぞいた時に、目の穴の向こうの空や白目が見えないように
    t=np.linspace(0,2*np.pi,24,endpoint=False); V=np.r_[[[0,10.,70]],np.c_[54*np.sin(t),np.full(24,10.),70+46*np.cos(t)]]; F_=[(0,1+j,1+(j+1)%24) for j in range(24)]
    if normals(V,F_)[:,1].mean()>0: F_=[q[::-1] for q in F_]
    p=Part('shield',V,F_,NMAT,None,np.tile([0,0,-1.],(25,1)),0.); p.th=2.; out.append(p); return out
def plate(rx,y0,y1,z=((-70,26),(-20,38),(20,34),(45,20),(60,12)),m=40):
    """土台の顔は後ろと下が開いているので、首とあごの間をふさぐ影色の板。後ろの低い所から、頭の中が見えないようにする"""
    a=np.linspace(0,2*np.pi,m,endpoint=False); c=(y0+y1)/2; V=[[0,c,0]]+[[rx*k*np.sin(t)*(1-.35*max(np.cos(t),0)),c+(y1-y0)/2*k*np.cos(t),0] for k in (.5,1.) for t in a]; V=np.array(V); V[:,2]=np.interp(V[:,1],*zip(*z))
    F_=[(0,1+j,1+(j+1)%m) for j in range(m)]+[(1+j,1+m+j,1+m+(j+1)%m,1+(j+1)%m) for j in range(m)]
    if normals(V,F_)[:,2].mean()>0: F_=[t[::-1] for t in F_]
    p=Part('plate',V,F_,NMAT,None,np.tile([0,0,-1.],(len(V),1)),0.); p.th=2.; return p
EARL=[(3,22),(-4,28),(-12,27),(-19,18),(-20,4),(-15,-10),(-7,-24),(-1,-31),(4,-29),(5,-18),(3,-4),(4,10)]; EARK=1.0   # 耳の輪郭（横図から。y, z）
def ears():
    from scipy.interpolate import CubicSpline
    q=np.array(EARL+EARL[:1],float); m=26; c=CubicSpline(np.arange(len(q)),q,bc_type='periodic')(np.linspace(0,len(q)-1,m,endpoint=False)); o=np.array([-6,1.]); out=neck()
    def mk(ls,cap):
        V=[np.c_[np.full(m,x),o+(c-o)*k] for k,x in ls]; F=[(i*m+j,i*m+(j+1)%m,(i+1)*m+(j+1)%m,(i+1)*m+j) for i in range(len(ls)-1) for j in range(m)]; V=np.concatenate(V)
        if cap is not None: V=np.vstack([V,[cap,*o]]); F+=[((len(ls)-1)*m+j,(len(ls)-1)*m+(j+1)%m,len(V)-1) for j in range(m)]
        return V,F
    for nm,ls,cap,sh in (('ear',[(.7,-9),(.96,-3),(1,1),(.94,4),(.8,4.4),(.7,2.5)],None,None),('ear_in',[(.7,2.5),(.4,.6)],0.2,2.0)):
        V,F=mk(ls,cap)
        for sd in (1,-1):
            a=.5; w=V*EARK; x=w[:,0]*np.cos(a)-(w[:,1]-4)*np.sin(a); y=w[:,0]*np.sin(a)+(w[:,1]-4)*np.cos(a)+4; w=np.c_[(x+EAR[0]-3)*sd,y+EAR[1]+8,w[:,2]+EAR[2]]
            f=F if sd>0 else [t[::-1] for t in F]
            if nm=='ear' and ((normals(w,f)[2*m:3*m]*(w[2*m:3*m]-w[2*m:3*m].mean(0))).sum()<0): f=[t[::-1] for t in f]
            if nm=='ear_in' and (normals(w,f)[-1]*[sd,0,0]).sum()<0: f=[t[::-1] for t in f]
            p=Part('%s%d'%(nm,sd),w,f,'skin',None,None,1.0 if nm=='ear' else 0.0); p.th=sh; out.append(p)
    return out
