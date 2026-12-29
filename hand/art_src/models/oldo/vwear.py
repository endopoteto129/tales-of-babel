# 村の男たち（鍛冶屋のオルド、長老）の服と髪。体の寸法と関節はブラム(bram/bwear.py)と同じ
import numpy as np, bwear as BW, jwear as J, jhead as JH, hair as HB, head as H, faceshade as FS, body as RB, wear as SW
from cloth import *; from cloth import path3; from facetex import smooth; from core import *
T=BW.T; sect=SW.sect; torso=BW.torso; SK=BW.SK; HAND=RB.HAND
def paint(s,n,base,size=(700,700),k=(.74,.54,1.18)): q=Paint(s[0].grid,base,size); return q,tones(base,k),lambda:q.save(T+n+'.png')
def shirt(col,trim,zlow=470,g=0.):
    s=sheet('shirt',lambda u,v:torso(2*np.pi*u+np.pi,772+(zlow-772)*v,g+5*np.clip(v*3-1.7,0,1)),52,40,'shirt',closed=True); q,cs,sv=paint(s,'shirt',col,(1000,1000)); vz=lambda z:(772-z)/(772-zlow); h=lambda l:[q.loc((.5,vz(z)),(x,0)) for x,z in l]
    for m in (1,-1):
        for l in ([(70,570),(76,610),(82,650)],[(84,690),(70,655),(52,640)],[(30,560),(36,600),(48,630)],[(60,720),(48,700),(40,672)]): q.fold(h([(m*x,z) for x,z in l]),8,cs,m)
    q.poly(h([(-24,772),(24,772),(17,745),(3,712),(-3,712),(-17,745)]),'#eab088')
    for m in (1,-1): q.line(h([(m*25,772),(m*18,745),(m*3,712)]),4,trim)
    q.line(h([(-8,730),(8,724)]),2,trim); q.line(h([(8,730),(-8,724)]),2,trim); sv(); P=s
    p=np.array([torso(t,766,1.) for t in np.linspace(.62,2*np.pi-.62,40)]); return P+ribbon('collar',p,np.array([BW.nr(k,766) for k in p]),13,3,'trim',.9)
def leg(m,col):
    P=[p for p in BW.leg(m)]; q,cs,sv=paint(P,'pants',col); q.crush(q.toward((0,1,0),.45),.10,4,.30,.16,10,cs,21); q.bunch(.62,.97,11,10,cs,24); sv(); return P
def boots(m,col,dk):
    a=(J.NAVY_,J.GOLD,J.ORG,J.CRM); J.NAVY_,J.GOLD,J.ORG,J.CRM=col,dk,dk,dk; P=J.boots(m); J.NAVY_,J.GOLD,J.ORG,J.CRM=a; return [p for p in P if not p.name.startswith(('knee','instep','buckle'))]
ARM=1.   # 腕の太さと手の大きさの倍率（長老は細くする）
def skirtW(p,W,t):
    """裾を骨の列の間の角度でなめらかに混ぜる。近い列だけで決めると、前の真ん中で左右の段差が出る"""
    V=p.v; sk=[c for c in t.CH if c[0].startswith('Skirt')]; an=lambda q:np.arctan2(q[...,0],q[...,1]); A=an(np.array([c[2][1] for c in sk],float)); th=an(V); o=np.argsort(A); a=A[o]; e=np.r_[a[-1]-2*np.pi,a,a[0]+2*np.pi]; D=np.zeros((len(sk),len(V)))
    for j,i in enumerate(o):
        l,c,r=e[j],e[j+1],e[j+2]; d=(th-c+np.pi)%(2*np.pi)-np.pi; D[i]=np.where(d<0,np.clip(1+d/(c-l),0,1),np.clip(1-d/(r-c),0,1))
    D/=np.maximum(D.sum(0),1e-6); zs=[-q[2] for q in sk[0][2]]; t.chainW(V,sk,W,DT=(D,[np.interp(-V[:,2],zs,range(len(zs)))]*len(sk)))
def arm(m,col,wide=0.,bare=True,glove='glove'):
    S,E,Wr=[np.array(BW.SH[k])*[m,1,1] for k in ('S','E','Wr')]; d=U(E-S); e=U(Wr-E); k=lambda t:E+e*t; L=np.linalg.norm(Wr-E); P=[]
    pts=[(*(S-d*22+np.array([-m*14,0,-6])),10,18),(*(S-d*6+np.array([0,0,-4])),30,38),(*(S+d*20),38,45),(*(S+d*60),37,42),(*(S+d*96),34,38)]
    pts+=[(*(E-e*4),35,39),(*k(8),37,41),(*k(20),35,38),(*k(22),27,30)] if bare else [(*(E),35,40),(*k(40),34+wide*.4,38+wide*.4),(*k(84),34+wide,38+wide),(*k(L-14),36+wide*1.3,40+wide*1.3)]
    pts=[(*q[:3],q[3]*ARM,q[4]*ARM) for q in pts]; s=tube('sleeve%d'%m,pts,'sleeve%d'%m,28,34,wob=lambda u,v:.03*np.sin(v*26+np.sin(u*6.28)*2)*np.clip((v-.4)/.2,0,1),cap=False); P+=s; q,cs,sv=paint(s,'sleeve%d'%m,col); q.crush(q.toward((0,1,0),.7),.66,4,.32,.16,8,cs,28+m); q.crush(q.toward((-m,.3,-.5),.4),.35,4,.32,.3,9,cs,25+m)
    if not bare:   # 袖口の内側：腕まで閉じる裏地。ないと中の輪郭線が黒い穴に見える
        q.border(9,'b','#c9a35a'); r=wide*1.3; li=tube('cuffi%d'%m,[(*k(L-15),(35+r)*ARM,(39+r)*ARM),(*k(L-19),(33+r)*ARM,(37+r)*ARM),(*k(L-34),17*ARM,19*ARM)],'lining',28,6,cap=False)
        for p in li: p.f=[f[::-1] for f in p.f]; p.n=-p.n; P.append(p)   # tube は面を外へ向けるので裏返す
    sv(); P+=tube('fore%d'%m,[(*k(6),29*ARM,32*ARM),(*k(30),30.5*ARM,33.5*ARM),(*k(60),27*ARM,29.5*ARM),(*k(90),21*ARM,23*ARM),(*k(L+2),17*ARM,19*ARM)],'skin',22,16)
    g=RB.glove(m,Wr,e); K=1.2*(ARM*.5+.5); h=HAND[m]; f=lambda q:Wr+(q-Wr)*K; HAND[m]=dict(h,fing=[[f(q) for q in r] for r in h['fing']],thumb=[f(q) for q in h['thumb']])
    for p in g:
        if p.name.startswith(('hand','glove')): p.v=f(p.v); p.mat=glove; P.append(p)
    if glove=='glove': P+=tube('cuffg%d'%m,[(*k(L-38),24,26),(*k(L-34),27,29.5),(*k(L-14),23,25),(*k(L+2),18.5,21)],'glove',20,8)
    return P
def panel(nm,a0,a1,z0,z1,g,base,seed=1,border='#3a2620',size=(900,900),nv=26,spread=1.,wv=2.):
    def f(u,v): z=z0+(z1-z0)*v; a=a0+(a1-a0)*(.5+(u-.5)*(.84+.16*v*spread)); x,y=SK(a,z,g+3*v); o=wv*v*np.sin(u*np.pi*5+1.); return (x+np.sin(a)*o,y+np.cos(a)*o,z)
    s=sheet(nm,f,34,nv,nm,'inner',2.6); q,cs,sv=paint(s,nm,base,size); q.hang((.12,.3,.5,.7,.88),0,.85,9,cs,seed); q.border(6,'lrb',border); return s,q,sv
def head(base,style,z0=0):
    """style: 'smith'=短い黒髪と濃いひげ, 'elder'=額の上がった白髪と長いひげ"""
    JH.setup(); JH.LK.clear(); JH.cap(); L=JH.LK; rg=np.random.default_rng(5); C,E_=HB.C,HB.E; K=dict(mass=.6,ink=(.0,.2),wide=.4,root=.5,tp=1.05,n=20,ku=.1,horn=.3,under='hairsh',th=.36)
    if style=='elder': L[:]=[p for p in L if p.name!='cap' and p.name!='capd'] or []
    def d(a,ph): a,ph=np.radians(a),np.radians(ph); return U(np.array([np.sin(a)*np.sin(ph),np.cos(a)*np.sin(ph),np.cos(ph)]))
    def lk(a,p0,p1,w,l,kick,up=0.,da=0.):
        S=[C+E_*d(a+da*t*t,p0+(p1-p0)*t)*np.interp(t,[0,.4,1],[l-.05,l,l+.01]) for t in (0,.35,.7,1)]; q=U(U(S[-1]-S[-2])*.8+U((S[-1]-C)/E_)*.5); L.extend(HB.blade(w,S+[S[-1]+q*kick*.55+[0,0,up*.3],S[-1]+q*kick+[0,0,up]],mat='hair',**K))
    sg=lambda a:1 if a<180 else -1
    if style=='smith':
        for i,a in enumerate(np.linspace(100,260,10)): lk(a,60,112+5*(i%2),42,1.02,6)
        for i,a in enumerate(np.linspace(84,276,9)): lk(a,30,88+10*(i%2),48,1.05,7,0,rg.uniform(4,14)*sg(a))
        for i,a in enumerate(np.linspace(0,324,10)): lk(a,2,46+8*(i%2),50,1.08,8,4,rg.uniform(-10,10))
        for a in (-60,-36,-12,12,36,60): lk(a,14,40,46,1.09,12,14,a*.1)   # 前髪は後ろへなで上げる
    else:   # 頭頂は地肌。耳の上から後ろへ、肩まで届く白髪
        V=JH.LK
        for i,a in enumerate(np.linspace(80,280,13)):
            r=np.radians(a); x,y=np.sin(r),np.cos(r); z1=(20,-8,10,-14)[i%4]; L.extend(HB.blade(46,[C+E_*d(a,42)*1.0,C+E_*d(a,68)*1.05,(x*88,-14+y*112,110),(x*92,-18+y*108,60),(x*(96+4*(i%2)),-24+y*104,z1)],mat='hair',**{**K,**dict(n=26,wide=.5)}))
    # ひげ：もみあげから輪郭に沿い、あごの先で束になる
    ln=16 if style=='smith' else 118; f=lambda w,p,**k:L.extend(HB.blade(w,p,**{**K,**dict(mat='beard',under='hairsh',ink=(.1,.4),n=22),**k}))
    W_=lambda z:float(H.W(z)); 
    def fp(a,z,g=0.): r=np.radians(a); zz=max(z,6.); return np.array([np.sin(r)*(float(H.W(zz))+g),22+np.cos(r)*(float(H.F(zz))-22+g),z])
    for lay,(dz,g) in enumerate(((-16,3),(0,6))):   # 奥の段、手前の段。あごの面に沿って生え、先は中央へ寄る
        for i,a in enumerate(np.linspace(-84,84,13 if lay else 12)):
            c=1-abs(a)/84; z0=np.interp(abs(a),[0,25,45,65,84],[31,33,48,72,100])+dz*.6; z1=np.interp(c,[0,.35,.7,1],[44,8,-14-ln*.55,-16-ln])+(6 if i%2 else -4); zm=(z0+z1)/2; e=np.clip((8-z1)/60,0,1)
            t=fp(a*(1-.35*e),z1,g+2); t[1]-=10*e; f(30,[fp(a,z0,g-3),fp(a,z0*.7+z1*.3,g+2),fp(a*(1-.12*e),zm*.6+z1*.4,g+4),t],th=.42,wide=.45,root=.6)
    for s in (1,-1): f(18,[(s*1,109,62),(s*12,108,59),(s*25,101,50),(s*36,90,36),(s*39,82,20-ln*.2)],th=.55)   # 口ひげ
    h=list(L); 
    for p in h:
        if p.mat=='beard': p.mat='hair'
    HB.lockuv(h,('hair',)); FS.bake(h,path=base,tint=(.90,.72,.66),dz=-9.,soft=4,fade=(56,78)); hd=H.head()
    if style=='smith': hd.f=[q for q in hd.f if max(hd.v[i][1] for i in q)<-24]
    else: hd.f=[q for q in hd.f if max(hd.v[i][1] for i in q)<-24 or min(hd.v[i][2] for i in q)>172]; hd.mat='scalp'; hd.uv=None
    P=[hd,H.plate(60,-70,60)]+H.neck()+h
    for p in P: p.grp='head'
    return P
