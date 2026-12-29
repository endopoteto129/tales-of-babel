# 鎧の兵士(設定画 concept/12_soldier.png)
from kit import *
def helmet(m,k=1.,H=B('Head'),visor=True):
    c=np.array([0,1.69,.012]); f=loft([(1.545,.088*k,.080*k,.100*k,.0),(1.60,.098*k,.100*k,.112*k,.0),(1.68,.110*k,.126*k,.126*k,.0),(1.75,.108*k,.124*k,.124*k,0.),(1.80,.086*k,.100*k,.100*k,-.002),(1.83,.055*k,.064*k,.064*k,-.004),(1.845,.004,.004,.004,-.004)],cz=.012)
    u,v=np.meshgrid(np.linspace(0,2*np.pi,33)[:-1],np.r_[np.linspace(1.545,1.80,14),1.815,1.83,1.84,1.845]); m.grid(f(u,v),NAVY,1,H,c,True)
    g=lambda u,v,o=0.:f(np.asarray(u,float)*np.pi,1.845-np.asarray(v,float)*.30,o)   # u: -1..1 で一周、v: 上から下
    for s in (1,-1): line(m,g,[(s*.12,.16),(s*.28,.24),(s*.30,.40)],.012,GOLD,H,taper='both'); line(m,g,[(s*1.,.55),(s*.75,.58),(s*.52,.60)],.011,GOLD,H)
    line(m,g,[(u,.86) for u in np.linspace(.42,1.58,24)],.013,GOLD,H)
    if not visor: return g
    # 面頬：鼻筋で前へとがる。上はVの字の眉庇、下はあご先へすぼまる
    def F(a,y,o=0.):
        y=np.asarray(y,float); t=np.clip((1.755-y)/.215,0,1); r=np.interp(t,[0,.25,.7,1],[.137,.140,.112,.062])*k+o; p=np.abs(a)/1.25; nose=.030*k*np.clip(1-p*2.2,0,1); return np.stack([np.sin(a)*r*np.interp(t,[0,.3,1],[.93,.92,.80]),y+0*a,.012+np.cos(a)*(r+nose)+.004],-1)
    top=lambda u:1.728+.030*np.abs(2*u-1)**1.; bot=lambda u:1.535+.085*np.abs(2*u-1)**1.2
    p=plate(m,F,-1.25,1.25,top,bot,NAVY,H,nu=27,nv=9,trim=.014,out=c)
    for i in range(-4,5):
        if i==0: continue
        u=.5+i*.082; line(m,p,[(u,.20),(.5+(u-.5)*.86,.74)],.0125,VOID,H,kind=4,h=.12,smooth=False)
    line(m,p,[(.5,.02),(.5,.98)],.013,GOLD,H,smooth=False)
    B_=lambda a,y,o=0.:F(a,y,o+.010); q=plate(m,B_,-1.3,1.3,lambda u:1.765+.012*np.abs(2*u-1)+.030*np.clip(1-np.abs(2*u-1)*4,0,1),lambda u:1.722+.034*np.abs(2*u-1),NAVY,H,nu=27,nv=4,trim=.013,out=c)
    for s in (1,-1): blade(m,[(s*.128*k,1.745,.02),(s*.150*k,1.775,-.02),(s*.150*k,1.81,-.07)],.020,.006,GOLD,1,H,up=(1,0,0))
    blade(m,[(0,1.735,.166*k),(0,1.80,.160*k),(0,1.88,.120*k)],.026,.010,GOLD,1,H,up=(0,0,1)); gem(m,(0,1.772,.172*k),.012,.026,.010,GLOWP,H,frame=.5)
    return g
def plume(m,H=B('Head')):   # 赤い房：頭頂から立ち上がり、後ろの左へ流れる
    tube(m,[(0,1.835,-.015,.024,.024),(0,1.875,-.03,.020,.020)],GOLD,1,H,10)
    r=np.random.default_rng(7)
    for i in range(22):   # 内側(暗い)から外側(明るい)へ重ねる
        t=(i%11)/10; lay=i//11; a=(t-.5)*2.; x=np.sin(a*1.2); l=(.82+.30*r.random())*(1. if lay else .86); h=(.085 if lay else .05)*np.cos(a*.9); c=RED*(1.0+.35*r.random() if lay else .62)
        blade(m,[(x*.012,1.862,-.03),(x*.035+.01,1.915+h,-.075-.02*l),(x*.055+.05,1.915+h*.7,-.18*l-.03),(x*.075+.10,1.80+h*.2-.02*r.random(),-.27*l-.03),(x*.07+.12+.03*r.random(),1.66-.10*l*(1-abs(a)*.4),-.25*l-.03-.03*r.random())],.040,.016,np.clip(c,0,1),3,H,up=(1,.2,0),sway=.035)
def cuirass(m,k=1.,crack=False,deco=True):
    f=loft([(1.055,.150*k,.116*k,.112*k,-.012),(1.12,.152*k,.122*k,.114*k,-.012),(1.24,.182*k,.150*k,.124*k,-.012),(1.33,.192*k,.152*k,.128*k,-.016),(1.42,.168*k,.120*k,.118*k,-.024),(1.475,.105*k,.082*k,.092*k,-.024)],ex=2.35)
    def F(a,y,o=0.): p=f(a,y,o); d=np.angle(np.exp(1j*np.asarray(a,float))); p[...,2]+=.022*k*np.clip(1-np.abs(d)/.32,0,1)*ss(1.08,1.22,y); return p
    g=plate(m,F,-np.pi,np.pi,1.475,lambda u:1.075-.030*np.clip(1-np.abs(2*u-1)*4,0,1),NAVY,torsoW,nu=49,nv=14,trim=.013,sides='b',out=(0,1.25,-.01))
    L=lambda q,w,t=False,col=GOLD,kd=1,h=.45:[line(m,g,[(.5+s*x,y) for x,y in q],w*k,col,torsoW,kind=kd,taper=t,h=h) for s in (1,-1)]
    L([(.02,.60),(.10,.52),(.17,.40),(.21,.10)],.012); L([(.0,.80),(.08,.70),(.22,.60)],.011)   # 胸の合わせ目と腹の段
    if deco:
        L([(0,.44),(.035,.33),(.075,.27),(.105,.17)],.028,True); L([(0,.33),(.022,.24),(.05,.20)],.022,True); line(m,g,[(.5,.10),(.5,.34),(.5,.62)],.036*k,GOLD,torsoW,taper='both')
    for s in (1,-1):   # 背中(uは0と1が背骨)
        b=0. if s>0 else 1.; line(m,g,[(b,.72),(b+s*.10,.55),(b+s*.20,.42)],.012*k,GOLD,torsoW); line(m,g,[(b,.45),(b+s*.05,.30),(b+s*.10,.24)],.024*k,GOLD,torsoW,taper=True)
    line(m,g,[(0,.10),(0,.35),(0,.62)],.034*k,GOLD,torsoW,taper='both')
    # 腹の段
    h=plate(m,lambda a,y,o=0.:f(a,np.maximum(y,1.056),o-.004)*np.array([1,0,1])+np.stack([0*a,y+0*a,0*a],-1),-np.pi,np.pi,1.09,1.0,NAVY,torsoW,nu=37,nv=4,trim=.010,sides='b',out=(0,1.05,-.01))
    return g
def collar(m,k=1.,col=NAVY,lin=RED):
    f=loft([(1.445,.100*k,.080*k,.092*k,-.020),(1.50,.092*k,.088*k,.092*k,-.012),(1.575,.112*k,.108*k,.108*k,-.005)]); W=B('UpperChest',.75,'Neck',.25)
    plate(m,f,.20,2*np.pi-.20,lambda u:1.565-.035*np.abs(2*u-1)**4,1.45,col,W,nu=33,nv=5,trim=.012,sides='tlr',out=(0,1.5,-.015)); plate(m,lambda a,y,o=0.:f(a,y,o-.008),.22,2*np.pi-.22,lambda u:1.560-.035*np.abs(2*u-1)**4,1.45,lin,W,0,nu=33,nv=4,trim=0)
def belt(m,k=1.):
    f=loft([(.97,.168*k,.128*k,.130*k,-.012),(1.03,.160*k,.122*k,.124*k,-.012)],ex=2.2); W=B('Hips',.75,'Spine',.25); plate(m,f,-np.pi,np.pi,1.03,.978,BRN,W,0,nu=37,nv=3,trim=.004,tcol=BRN*.6,sides='tb',out=(0,1,-.01))
    z=.128*k; [tube(m,[(x*.030,1.004+y*.030,z,.006,.006) for x,y in q],GOLD,1,W,6) for q in (((-1,1),(1,1)),((1,1),(1,-1)),((1,-1),(-1,-1)),((-1,-1),(-1,1)))]; tube(m,[(0,1.03,z,.005,.005),(0,.98,z,.005,.005)],GOLD,1,W,6)
def pauldron(m,s,k=1.,crack=GLOWP,rows=2,big=1.):
    n='Left' if s>0 else 'Right'; W=B(n+'UpperArm',.62,n+'Shoulder',.38); r=big*k
    f=limb(s,[(.10,.070*r,.085*r),(.16,.112*r,.118*r),(.24,.124*r,.130*r),(.32,.114*r,.122*r),(.39,.128*r,.134*r)])
    for i in range(rows-1,0,-1):   # 下の段から
        q=limb(s,[(.30,.078*r,.086*r),(.44,.082*r,.090*r)]); plate(m,q,-1.75,1.75,.30,lambda u,i=i:.385+.035*i+.022*SN(u,2),NAVY,B(n+'UpperArm'),nu=17,nv=4,trim=.010*k,out=(s*.36,AY-.03,AZ))
    g=plate(m,f,-1.9,1.9,.125,lambda u:.335+.055*SN(u,1.5)+.016*np.abs(np.sin(2*np.pi*u)),NAVY,W,nu=27,nv=9,trim=.015*k,out=(s*.24,AY-.04,AZ))
    # 首の側に立つ縁
    e=limb(s,[(.09,.150*r,.140*r),(.15,.112*r,.118*r)]); plate(m,e,-1.35,1.35,lambda u:.150-.055*SN(u,.8),.150,NAVY,W,nu=19,nv=3,trim=.013*k,out=(s*.24,AY-.02,AZ))
    if crack is not None:
        L=lambda q,w,t=True:line(m,g,q,w*k,crack,W,kind=2,taper=t,h=.12)
        L([(.50,.30),(.52,.55),(.60,.78)],.010); L([(.51,.50),(.44,.62),(.36,.66)],.009); L([(.55,.66),(.66,.62),(.74,.70)],.008); L([(.50,.32),(.42,.24)],.007)
    line(m,g,[(.5,.05),(.5,.26)],.014*k,GOLD,W,taper=True)
def vambrace(m,s,k=1.,crack=GLOWP,big=1.):
    n='Left' if s>0 else 'Right'; r=k*big; W=B(n+'LowerArm'); f=limb(s,[(.40,.078*r,.082*r),(.47,.070*r,.074*r),(.55,.068*r,.070*r),(.66,.052*r,.056*r),(.70,.056*r,.060*r),(.735,.066*r,.070*r)])
    g=plate(m,f,-np.pi,np.pi,lambda u:.485-.075*np.clip(1-np.abs(2*u-.8)*2.4,0,1),.675,NAVY,W,nu=25,nv=9,trim=.012*k,sides='tb',out=(s*.58,AY,AZ))
    plate(m,f,-np.pi,np.pi,.690,lambda u:.735+.012*np.cos(2*np.pi*(u-.5)*2),NAVY,W,nu=25,nv=3,trim=.010*k,sides='tb',out=(s*.71,AY,AZ))
    blade(m,[(s*.50,AY+.02,AZ-.070*r),(s*.44,AY+.02,AZ-.092*r),(s*.385,AY+.015,AZ-.098*r)],.022*r,.012,GOLD,1,W)
    if crack is not None:
        L=lambda q,w:line(m,g,q,w*k,crack,W,kind=2,taper=True,h=.12); L([(.42,.15),(.44,.45),(.42,.80)],.012); L([(.44,.40),(.36,.26),(.33,.14)],.009); L([(.44,.48),(.51,.34),(.53,.20)],.009)
def greave(m,s,k=1.,star=True):
    n='Left' if s>0 else 'Right'; W=B(n+'LowerLeg'); x0=s*.089
    f=loft([(.10,.056*k,.064*k,.058*k,-.028),(.16,.052*k,.058*k,.056*k,-.024),(.30,.068*k,.076*k,.076*k,-.012),(.42,.074*k,.086*k,.080*k,-.006),(.50,.080*k,.094*k,.080*k,0.)],cx=x0); R=lambda a,y,o=0.:(lambda p,d:p+np.stack([0*d,0*d,.016*k*np.clip(1-np.abs(d)/.5,0,1)],-1))(f(a,y,o),np.asarray(a,float))
    g=plate(m,R,-2.0,2.0,lambda u:.455+.035*np.cos(np.pi*(2*u-1)),lambda u:.165-.030*np.sin(np.pi*u),NAVY,W,nu=23,nv=9,trim=.012*k,out=(x0,.3,-.01)); line(m,g,[(.5,.05),(.5,.95)],.012*k,GOLD,W,smooth=False)
    for q in (1,-1): line(m,g,[(.5+q*.04,.30),(.5+q*.13,.16),(.5+q*.24,.10)],.010*k,GOLD,W,taper=True)
    plate(m,lambda a,y,o=0.:R(a,y,o+.010),-2.6,2.6,.165,lambda u:.115-.035*SN(u,2),NAVY,W,nu=23,nv=3,trim=.010*k,out=(x0,.15,-.02))
    # 膝当て：上下にとがる
    K=B(n+'LowerLeg',.5,n+'UpperLeg',.5); h=loft([(.42,.084*k,.100*k,.08*k,0.),(.53,.088*k,.112*k,.08*k,.004),(.64,.088*k,.104*k,.08*k,.004)],cx=x0); H=lambda a,y,o=0.:(lambda p,d:p+np.stack([0*d,0*d,.022*k*np.clip(1-np.abs(d)/.7,0,1)],-1))(h(a,y,o),np.asarray(a,float))
    t=plate(m,H,-1.25,1.25,lambda u:.565+.070*np.clip(1-np.abs(2*u-1)*1.6,0,1),lambda u:.505-.075*np.clip(1-np.abs(2*u-1)*1.6,0,1),NAVY,K,nu=19,nv=7,trim=.012*k,out=(x0,.53,0))
    if star:
        for q in ([(.5,.10),(.5,.90)],[(.30,.5),(.70,.5)]): line(m,t,[q[0],((q[0][0]+q[1][0])/2,(q[0][1]+q[1][1])/2),q[1]],.020*k,GOLD,K,taper='both')
    # もも当て
    T=B(n+'UpperLeg'); plate(m,loft([(.60,.090*k,.098*k,.084*k,0.),(.80,.108*k,.112*k,.100*k,0.)],cx=x0),-1.7,1.7,.76,lambda u:.625+.020*np.abs(2*u-1),NAVY,T,nu=19,nv=4,trim=.010*k,out=(x0,.7,0))
def tasset(m,k=1.):
    f=loft([(.70,.255*k,.205*k,.215*k,-.01),(.85,.215*k,.170*k,.180*k,-.01),(.99,.172*k,.134*k,.138*k,-.01)],ex=2.2)
    for lay,(y0,y1,o) in enumerate(((.885,.735,0.),(.985,.845,.012))):
        for s in (1,-1):
            for a0,a1 in ((.42,1.50),(1.62,2.62)):
                g=plate(m,lambda a,y,q=0.,o=o:f(a,y,q+o),s*a0,s*a1,y0,lambda u,y1=y1:y1-.028*np.sin(np.pi*u),NAVY,skirtW(.55,0.),nu=13,nv=5,trim=.012*k,out=(0,.86,-.01),bulge=.006)
                if not lay: line(m,g,[(.5,.30),(.5,.80)],.012*k,GOLD,skirtW(.55,0.),taper='both')
def cloths(m,k=1.,L=((-.31,.31,.985,.53,.10,.024),(2.83,3.45,.985,.53,.10,.024)),side=True,col=RED):
    f=loft([(.30,.330*k,.270*k,.300*k,-.01),(.55,.275*k,.222*k,.240*k,-.01),(.80,.215*k,.172*k,.182*k,-.01),(.99,.165*k,.130*k,.134*k,-.01)],ex=2.2)
    if side:
        for s in (1,-1):
            for a0,a1,yb in ((.40,1.15,.52),(1.05,1.95,.44),(1.85,2.85,.50)):
                fo=lambda a,y,o=0.,yb=yb:f(a,y,o-.012+.012*np.sin(np.asarray(a)*14)*np.clip((.9-np.asarray(y))/.4,0,1)); plate(m,fo,s*a0,s*a1,.95,lambda u,yb=yb:yb+.10*np.abs(2*u-1)**.8,col*.88,skirtW(.85),0,nu=17,nv=9,trim=.011*k,sides='b',out=(0,.7,-.01),sway=.025)
    out=[]
    for a0,a1,y0,y1,pt,o in L:
        fo=lambda a,y,q=0.,o=o:f(a,y,q+o+.006*np.sin(np.asarray(a)*18)*np.clip((.95-np.asarray(y))/.4,0,1)); g=plate(m,fo,a0,a1,y0,lambda u,y1=y1,pt=pt:y1-pt*(1-np.abs(2*u-1)),col,skirtW(.62,.3,c=.45),0,nu=15,nv=12,trim=.014*k,sides='blr',out=(0,.7,-.01),sway=.03); crest(m,g,skirtW(.62,.3,c=.45),c=(.5,.76),s=(.72,.17),w=.011*k,sway=.03); out.append(g)
    return out
def build():
    m=Mesh(); suit(m,1.,DARK); boots(m); hands(m); cloths(m); tasset(m); belt(m); cuirass(m); collar(m); helmet(m); plume(m)
    for s in (1,-1): pauldron(m,s); vambrace(m,s); greave(m,s)
    sword(m,B('RightHand')); return m
if __name__=='__main__': import sys; build().pack(sys.argv[1])
