# 詠唱する魔導師(設定画 concept/13_mage.png)
from kit import *; import soldier as S
ROBE=hx('#40385f'); PURL=hx('#8444b0')
def hood(m):
    H=B('Head'); c=np.array([0,1.70,0.]); H2=lambda P:(lambda t:{'Head':t,'UpperChest':1-t})(ss(1.50,1.60,P[:,1]))
    f=loft([(1.47,.150,.105,.120,-.02),(1.53,.120,.105,.115,-.01),(1.60,.142,.150,.150,.0),(1.70,.150,.165,.175,.0),(1.80,.122,.150,.160,-.010),(1.87,.074,.098,.115,-.030),(1.925,.022,.030,.050,-.055),(1.945,.003,.003,.003,-.065)],ex=2.1)
    # 前を開ける：高さごとの開き角。上はとがる
    op=lambda y:np.interp(y,[1.47,1.53,1.60,1.68,1.76,1.83,1.875],[.12,.42,.80,.86,.70,.36,.0]); n=33
    def g(u,v,o=0.): u=np.asarray(u,float); v=np.asarray(v,float); y=1.945-.475*v; a=op(y)+(2*np.pi-2*op(y))*u; P=f(a,y,o); P[...,2]+=.030*np.exp(-((np.minimum(u,1-u))/.07)**2)*ss(1.50,1.62,y); return P
    u,v=np.meshgrid(np.linspace(0,1,41),np.linspace(0,1,22)); m.grid(g(u,v),ROBE,0,H2,c); m.grid(g(u,v,-.010),PURL*.75,0,H2,None,ol=0.)
    q=np.linspace(.15,1,30); [line(m,g,np.stack([0*q+e,q],1),.022,GOLD,H2,smooth=False) for e in (.004,.996)]
    for s in (1,-1): e=0. if s>0 else 1.; line(m,g,[(e+s*.03,.24),(e+s*.09,.36),(e+s*.17,.34),(e+s*.18,.24)],.022,GOLD,H2,taper=True,h=.2); line(m,g,[(e+s*.02,.32),(e+s*.05,.46),(e+s*.10,.50)],.018,GOLD,H2,taper=True,h=.2)
    G=lambda u,v,o=0.:f(np.pi+(np.asarray(u,float)-.5)*1.6,1.90-.36*np.asarray(v,float),o); crest(m,G,H2,(.5,.62),(.55,.34),.013)
    # 影の顔。目だけ光る
    F=loft([(1.52,.055,.050,.05,.012),(1.58,.082,.085,.07,.012),(1.66,.098,.108,.08,.012),(1.75,.092,.104,.08,.012),(1.82,.05,.06,.05,.012),(1.835,.003,.003,.003,.012)]); a,y=np.meshgrid(np.linspace(0,2*np.pi,25)[:-1],np.linspace(1.52,1.835,14)); m.grid(F(a,y),VOID,4,H,(0,1.68,.01),True,ol=0.)
    e=lambda u,v,o=0.:F((np.asarray(u,float)-.5)*2.,1.80-.2*np.asarray(v,float),o+.003)
    for s in (1,-1): line(m,e,[(.5+s*.10,.60),(.5+s*.20,.50),(.5+s*.33,.36)],.024,GLOWP,H,kind=2,taper='both',h=.1)
def mantle(m):
    f=loft([(1.20,.300,.200,.200,-.02),(1.30,.285,.185,.185,-.02),(1.40,.225,.150,.155,-.02),(1.46,.150,.110,.120,-.02),(1.50,.110,.095,.105,-.015)],ex=2.5)
    # 肩掛けは T ポーズの腕の上に乗るので、体の面(前後)と腕の面(左右)に分ける
    W=lambda P:(lambda a,x:{'UpperChest':1-a,'LeftShoulder':a*.35*(x>0),'RightShoulder':a*.35*(x<=0),'LeftUpperArm':a*.65*(x>0),'RightUpperArm':a*.65*(x<=0)})(ss(.10,.22,np.abs(P[:,0])),P[:,0])
    for s in (1,-1):
        q=limb(s,[(.02,.075,.135),(.10,.090,.140),(.20,.100,.128),(.30,.105,.118),(.40,.118,.128)]); g=plate(m,q,-2.0,2.0,.02,lambda u:.33+.055*SN(u,1.)+.02*np.abs(2*u-1),ROBE,W,0,nu=29,nv=9,trim=.016,out=(s*.2,AY-.05,AZ),sides='b')
        crest(m,g,W,(.5,.68),(.20,.26),.012)
    fr=loft([(1.27,.12,.150,.140,-.02),(1.40,.13,.135,.135,-.02),(1.50,.115,.105,.110,-.015)]); X=B('UpperChest'); b=plate(m,fr,2.2,4.08,1.50,lambda u:1.31-.08*(1-np.abs(2*u-1)),ROBE,X,0,nu=17,nv=7,trim=.015,sides='blr',out=(0,1.4,-.02)); crest(m,b,X,(.5,.62),(.40,.34),.012)
    # 胸の宝石と留め具と鎖
    for s in (1,-1):
        c=np.array([s*.078,1.415,.118]); tube(m,[(*c,.020,.020),(*(c+[0,0,.014]),.013,.013)],GOLD,1,X,8); 
        t=np.linspace(0,1,12)
        for d,r in ((.045,.0055),(.070,.0055)): tube(m,[(c[0]*(1-a),1.412-d*np.sin(np.pi*a/2),.130+.012*np.sin(np.pi*a/2),r,r) for a in t],GOLD,1,X,6,ol=.5)
    gem(m,(0,1.425,.128),.028,.042,.020,GLOWP,X,frame=.55)
def robe(m):
    f=loft([(.98,.150,.118,.118,-.012),(1.10,.152,.124,.116,-.012),(1.25,.178,.140,.124,-.014),(1.38,.180,.128,.124,-.02),(1.47,.110,.090,.095,-.02)],ex=2.2); g=plate(m,f,-np.pi,np.pi,1.47,.98,ROBE,torsoW,0,nu=37,nv=12,trim=0,out=(0,1.2,-.01))
    p=plate(m,lambda a,y,o=0.:f(a,y,o+.006),-.42,.42,1.40,.985,PUR,torsoW,0,nu=11,nv=8,trim=.012,sides='lr',out=(0,1.2,-.01))
    S.belt(m,.96); W=skirtW(.80,.42,ln=.42,c=.22)
    k=loft([(.12,.345,.300,.330,-.01),(.30,.300,.262,.285,-.01),(.55,.245,.212,.228,-.01),(.80,.190,.158,.166,-.01),(.99,.150,.120,.122,-.012)],ex=2.1); fold=lambda a,y,n,q:q*np.sin(np.asarray(a,float)*n)*np.clip((.95-np.asarray(y,float))/.6,0,1)
    plate(m,lambda a,y,o=0.:k(a,y,o-.020+fold(a,y,13,.020)),-np.pi,np.pi,.95,lambda u:.135+.014*np.sin(u*30),PURL,W,0,nu=73,nv=14,trim=0,out=(0,.6,-.01),sway=.02)
    K=lambda a,y,o=0.:k(a,y,o+.004+fold(a,y,8,.010))
    for a0,a1,c0 in ((.40,1.60,0),(1.50,2.78,0),(-1.60,-.40,0),(-2.78,-1.50,0),(2.66,3.62,1)):
        y1=(lambda u:.27-.02*np.sin(np.pi*u)) if not c0 else (lambda u:.25-.07*(1-np.abs(2*u-1))); g=plate(m,lambda a,y,o=0.,c0=c0:K(a,y,o+.008*c0),a0,a1,.985,y1,ROBE,W,0,nu=21,nv=16,trim=.017,sides='blr',out=(0,.6,-.01),sway=.018)
        if c0: crest(m,g,W,(.5,.74),(.50,.19),.010,sway=.018)
        else:
            e=(1 if a0>0 else 0) if abs(a0)<1.55 and abs(a1)<1.65 else None
            for x0,d in ((.08,1),(.92,-1)): line(m,g,[(x0,.90),(x0+d*.16,.86),(x0+d*.30,.74),(x0+d*.24,.66)],.022,GOLD,W,taper=True,h=.2,sway=.018); line(m,g,[(x0,.84),(x0+d*.10,.78),(x0+d*.10,.68)],.018,GOLD,W,taper=True,h=.2,sway=.018)
    g=plate(m,lambda a,y,o=0.:K(a,y,o+.012),-.36,.36,.985,lambda u:.235-.075*(1-np.abs(2*u-1)),PUR,W,0,nu=15,nv=16,trim=.018,sides='blr',out=(0,.6,-.01),sway=.018); crest(m,g,W,(.5,.76),(.60,.19),.010,sway=.018)
    X=B('Hips'); gem(m,(0,.905,.158),.020,.034,.014,GLOWP,X,frame=.5); gem(m,(0,.835,.172),.012,.022,.010,GLOWP,skirtW(.5,0),frame=.5)
    # 赤い布：腰の前から右わきへ垂れ、背中へ回る
    r=lambda a,y,o=0.:K(a,y,o+.022+.010*np.sin(np.asarray(y,float)*40+np.asarray(a,float)*3)); plate(m,r,-1.75,-.25,lambda u:.985-.01*u,lambda u:.93-.36*(1-u)**1.2,RED,W,0,nu=17,nv=9,trim=.013,sides='b',out=(0,.6,-.01),sway=.02); plate(m,r,.25,1.1,.985,lambda u:.93-.16*np.sin(np.pi*u*.6),RED,W,0,nu=11,nv=5,trim=.012,sides='b',out=(0,.6,-.01))
    q=loft([(.62,.30,.25,.262,-.01),(.95,.20,.16,.190,-.012),(1.20,.19,.15,.158,-.014),(1.42,.20,.14,.150,-.02)]); plate(m,lambda a,y,o=0.:q(a,y,o+.010*np.sin(np.asarray(a,float)*16)),-2.75,-2.05,1.40,lambda u:.50+.16*u,RED,capeW,0,nu=13,nv=14,trim=.013,sides='b',out=(0,1,0),sway=.03)
def sleeves(m):
    for s in (1,-1):
        n='Left' if s>0 else 'Right'; W=armW(s)
        # 袖は手首へ向かって下(Tポーズでは -Y)と後ろへ大きく広がる
        def f(a,x,o=0.): x=np.asarray(x,float); a=np.asarray(a,float); r=np.interp(x,[.12,.22,.36,.47,.60,.74],[.088,.082,.076,.084,.105,.125])+o; d=np.interp(x,[.12,.45,.60,.74],[0,.012,.075,.150])*np.clip(-np.cos(a),0,1)**1.2; z=np.interp(x,[.45,.74],[1.,1.15]); return np.stack([s*x+0*a,AY+np.cos(a)*(r*np.where(np.cos(a)>0,np.interp(x,[.45,.74],[1.,.62]),1.))-d,AZ+np.sin(a)*r*z*.92],-1)
        e=lambda u:.715+.045*np.abs(2*u-1)**1.5
        g=plate(m,f,-np.pi,np.pi,.13,e,ROBE,W,0,nu=33,nv=16,trim=.020,sides='b',out=(s*.45,AY-.02,AZ)); plate(m,lambda a,x,o=0.:f(a,x,o-.010),-np.pi,np.pi,.42,lambda u:e(u)-.004,PURL,W,0,nu=33,nv=9,trim=0,ol=0.,out=(s*.45,AY-.02,AZ))
        for q in (.27,.73):
            for d in (1,-1): line(m,g,[(q+d*.01,.93),(q+d*.10,.90),(q+d*.14,.80),(q+d*.09,.74)],.018,GOLD,W,taper=True,h=.2); line(m,g,[(q+d*.01,.80),(q+d*.05,.72),(q+d*.04,.64)],.015,GOLD,W,taper=True,h=.2)
            line(m,g,[(q,.93),(q,.76),(q,.60)],.022,GOLD,W,taper='both',h=.2)
        tube(m,[(s*.60,AY,AZ,.040,.040),(s*.74,AY,AZ,.032,.032)],DARK,0,armW(s),12); 
        for x in (.722,.742): tube(m,[(s*x,AY,AZ,.041,.041),(s*(x+.010),AY,AZ,.041,.041)],GOLD,1,B(n+'LowerArm'),12)
def build():
    m=Mesh(); S.suit(m,.92,DARK,arms=False); boots(m,.96); hands(m,1.,DARK,plate_=False); robe(m); sleeves(m); mantle(m); hood(m); return m
if __name__=='__main__': import sys; build().pack(sys.argv[1])
