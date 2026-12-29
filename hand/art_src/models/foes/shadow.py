# 砦の影(設定画 concept/14_shadow.png)。兵士の鎧を太くし、角、毛皮、破れた外套、大きな左の籠手、大剣を足す
from kit import *; import soldier as S
K=1.22
def helm(m):
    H=B('Head'); k=1.06; c=np.array([0,1.69,.012]); S.helmet(m,k,H,visor=False)
    F=S.loft([(1.53,.060,.095,.08,.012),(1.60,.098,.128,.1,.012),(1.70,.122,.150,.13,.012),(1.77,.120,.146,.13,.012)]); G=lambda a,y,o=0.:(lambda p,d:p+np.stack([0*d,0*d,.020*np.clip(1-np.abs(d)/.35,0,1)],-1))(F(a,y,o),np.asarray(a,float))
    for s in (1,-1):   # 頬当て。真ん中に縦のすき間、上に目のすき間
        p=plate(m,G,s*.10,s*1.45,lambda u:1.672+.022*u,lambda u:1.530+.075*u,NAVY,H,nu=13,nv=6,trim=.012,out=c); q=plate(m,G,s*0.,s*1.5,lambda u:1.80,lambda u:1.700+.030*u,NAVY,H,nu=15,nv=4,trim=.013,out=c)
        e=lambda u,v,o=0.,s=s:G(s*(.10+np.asarray(u,float)*.75),1.690+.024*np.asarray(u,float)+(np.asarray(v,float)-.5)*.05,o-.006); line(m,e,[(.05,.5),(.45,.46),(.95,.5)],.022,GLOWR,H,kind=2,taper='both',h=.1)
    u,v=np.meshgrid(np.linspace(-1.5,1.5,21),np.linspace(1.54,1.74,8)); m.grid(G(u,v,-.016),VOID,4,H,c,ol=0.)
    for i,(x,y,z,h,w) in enumerate(((0,1.765,.150,.17,.034),(.055,1.775,.136,.10,.026),(-.055,1.775,.136,.10,.026),(.098,1.78,.100,.075,.024),(-.098,1.78,.100,.075,.024))): blade(m,[(x,y-.035,z+.012),(x*1.1,y+h*.35,z+.012),(x*1.25,y+h*.7,z-.02),(x*1.35,y+h,z-.055)],w,.014,GOLD,1,H,up=(0,0,1))
    for s in (1,-1):   # 角：横へ出て、前上へ巻く
        P=np.array([(.10,1.765,.0),(.20,1.755,-.01),(.30,1.775,.0),(.365,1.845,.02),(.365,1.930,.045),(.315,1.985,.06)]); from scipy.interpolate import CubicSpline; t=np.linspace(0,1,26); C=CubicSpline(np.linspace(0,1,6),P)(t); r=np.interp(t,[0,.2,.7,1],[.052,.050,.030,.003])*(1+.05*np.sin(t*75)); tube(m,[(s*x,y,z,q,q) for (x,y,z),q in zip(C,r)],hx('#3a3148'),1,H,12)
        for i in (3,6,9,12,15,18): d=(C[i+1]-C[i-1]); d/=np.linalg.norm(d); a,b=C[i]-d*.005,C[i]+d*.005; q=r[i]*1.09; tube(m,[(s*a[0],a[1],a[2],q,q),(s*b[0],b[1],b[2],q,q)],GOLD,1,H,12,ol=.5)
def cracks(m,g,W,c,n=5,w=.013,col=GLOWR,seed=1,r=.16):   # 一点から枝分かれするひび
    q=np.random.default_rng(seed)
    for i in range(n):
        a=i*2*np.pi/n+q.uniform(-.3,.3); p=[np.array(c,float)]
        for j in range(4): p.append(p[-1]+np.array([np.cos(a)*.42,np.sin(a)])*r*q.uniform(.6,1.)/2.4); a+=q.uniform(-.8,.8)
        line(m,g,p,w*q.uniform(.8,1.2),col,W,kind=2,taper=True,h=.1,smooth=False); line(m,g,[p[2],p[2]+np.array([np.cos(a+1.4)*.4,np.sin(a+1.4)])*r*.35],w*.7,col,W,kind=2,taper=True,h=.1,smooth=False)
def fur(m):   # 肩と背中の毛皮
    q=np.random.default_rng(5); W=lambda P:(lambda a,x:{'UpperChest':1-a,'LeftShoulder':a*(x>0),'RightShoulder':a*(x<=0)})(ss(.10,.24,np.abs(P[:,0]))*.8,P[:,0])
    f=S.loft([(1.40,.285*K,.150*K,.185*K,-.02),(1.47,.225*K,.120*K,.160*K,-.02),(1.53,.150*K,.095*K,.120*K,-.015),(1.57,.110*K,.085*K,.095*K,-.01)],ex=2.4)
    for lay in range(4):
        for a in np.linspace(.62,2*np.pi-.62,30+lay*4):
            a+=q.uniform(-.06,.06); b=.5+.5*np.cos(a-np.pi); y=1.56-.036*lay; p=f(a,y,.004); out=np.array([np.sin(a),0,np.cos(a)]); ln=(.085+.055*b**3+.02*q.random())*(1.+.1*lay); dn=np.array([0,-1,0]); lat=np.array([np.cos(a),0,-np.sin(a)])*q.uniform(-.02,.02)
            blade(m,[p-out*.01,p+out*.036+dn*ln*.25,p+out*.050+dn*ln*.65+lat,p+out*.040+dn*ln*1.1+lat*2],.030,.013,FUR*(.80+.24*q.random())*(1 if lay else .93),3,W,up=(0,.3,0)+out*.2)
def cape(m):
    q=np.random.default_rng(11); n=57; tear=np.interp(np.linspace(0,1,n),np.linspace(0,1,n),[0]*n); u0=np.linspace(0,1,n); t=.16*np.abs(np.modf(u0*9.)[0]-.5)*2; t+=.10*np.interp(u0,np.linspace(0,1,14),q.random(14))
    f=S.loft([(.10,.43,.20,.42,-.02),(.45,.38,.20,.36,-.02),(.90,.31,.18,.27,-.02),(1.25,.27,.16,.22,-.02),(1.46,.23,.13,.185,-.02)],ex=2.2); g=lambda a,y,o=0.:f(a,y,o+(.018*np.sin(np.asarray(a,float)*15)+.010*np.sin(np.asarray(a,float)*31+1))*np.clip((1.45-np.asarray(y,float))/.7,0,1))
    y1=lambda u:.10+np.interp(u,u0,t); P=plate(m,g,1.62,2*np.pi-1.62,1.46,y1,RED,capeW,0,nu=n,nv=26,trim=0,out=(0,.9,0),sway=.06); plate(m,lambda a,y,o=0.:g(a,y,o-.006),1.62,2*np.pi-1.62,1.46,y1,RED*.5,capeW,0,nu=n,nv=26,trim=0,out=(0,.9,0),sway=.06,ol=0.)
    crest(m,P,capeW,(.5,.70),(.16,.17),.022,sway=.06)
    for a,b in (((.18,.55),(.24,.70)),((.80,.45),(.77,.62)),((.33,.78),(.35,.90)),((.66,.74),(.69,.88))): line(m,P,[a,((a[0]+b[0])/2+.012,(a[1]+b[1])/2),b],.040,VOID,capeW,kind=4,taper='both',h=.06,sway=.06)
def fist(m,k=1.75):   # 大きな左の籠手。手の骨を中心に、形だけ大きくする
    n0=len(m.V); hands(m,1.25,DARK,sides=(1,)); c=np.array([.7389,1.4395,-.066])
    for i in range(n0,len(m.V)): m.V[i]=c+(m.V[i]-c)*np.array([1.28,1.5,1.42])
def build():
    m=Mesh(); suit=S.suit(m,K,DARK,kl=1.25); boots(m,1.30); hands(m,1.22,sides=(-1,)); fist(m)
    S.cloths(m,K,L=(),side=False)
    W=skirtW(.80,.35,c=.2); f=S.loft([(.25,.40,.33,.36,-.01),(.55,.335,.275,.295,-.01),(.80,.265,.212,.225,-.01),(.99,.205,.160,.165,-.01)],ex=2.2); fo=lambda a,y,o=0.:f(a,y,o+.012*np.sin(np.asarray(a,float)*13)*np.clip((.95-np.asarray(y,float))/.5,0,1)); q=np.random.default_rng(2)
    for s in (1,-1):   # 破れた赤い下布と、紺の裾
        t=.14*np.abs(np.modf(np.linspace(0,1,33)*5.)[0]-.5)*2; plate(m,lambda a,y,o=0.:fo(a,y,o-.022),s*.05,s*2.3,.95,lambda u,t=t:.28+np.interp(u,np.linspace(0,1,33),t),RED*.95,W,0,nu=33,nv=12,trim=0,out=(0,.6,0),sway=.03); g=plate(m,fo,s*.50,s*1.75,.97,lambda u:.36+.03*np.sin(np.pi*u),NAVYL*.92,W,0,nu=21,nv=12,trim=.017,sides='blr',out=(0,.6,0),sway=.02)
        for x0,d in ((.08,1),): line(m,g,[(x0,.90),(x0+d*.16,.86),(x0+d*.30,.74),(x0+d*.24,.64)],.026,GOLD,W,taper=True,h=.2,sway=.02); line(m,g,[(x0,.82),(x0+d*.10,.76),(x0+d*.10,.62)],.020,GOLD,W,taper=True,h=.2,sway=.02)
    S.cloths(m,K,L=((-.29,.29,.985,.50,.11,.030),),side=False,col=NAVY); S.tasset(m,K); S.belt(m,K); gem(m,(0,1.004,.165),.030,.036,.016,GOLD,B('Hips'),kind=1)
    g=S.cuirass(m,K,deco=False); cracks(m,g,torsoW,(.53,.34),7,.030,seed=4,r=.42); cracks(m,g,torsoW,(.42,.40),5,.020,seed=8,r=.26); S.collar(m,K*.98); helm(m)
    for s in (1,-1):
        S.pauldron(m,s,K*1.06,crack=GLOWR,rows=3); S.greave(m,s,1.24); S.vambrace(m,s,1.18,crack=None if s<0 else GLOWP,big=1. if s<0 else 1.32)
    # 左の籠手：紫のひびと、肘へのとがった板
    n='LeftLowerArm'; v=limb(1,[(.44,.125,.130),(.55,.118,.122),(.68,.098,.102),(.735,.112,.116)]); L=plate(m,v,-np.pi,np.pi,lambda u:.50-.06*np.abs(np.sin(2*np.pi*u)),.735,NAVY,B(n),nu=33,nv=8,trim=.016,sides='tb',out=(.6,AY,AZ)); cracks(m,L,B(n),(.50,.45),6,.018,GLOWP,3,.42); cracks(m,L,B(n),(.25,.5),5,.016,GLOWP,6,.36); cracks(m,L,B(n),(.78,.5),5,.016,GLOWP,9,.36)
    for a in (-1.2,-.4,.4,1.2): c,s_=np.cos(a),np.sin(a); blade(m,[(.52,AY+c*.12,AZ+s_*.125),(.45,AY+c*.155,AZ+s_*.16),(.375,AY+c*.175,AZ+s_*.18)],.032,.016,NAVY,1,B(n),up=(0,-s_,c)); blade(m,[(.53,AY+c*.135,AZ+s_*.14),(.46,AY+c*.17,AZ+s_*.175),(.385,AY+c*.182,AZ+s_*.187)],.010,.008,GOLD,1,B(n),up=(0,-s_,c))
    fur(m); cape(m); sword(m,B('RightHand'),ln=1.22,w=.078,big=1.35,crack=GLOWR); return m
if __name__=='__main__': import sys; build().pack(sys.argv[1])
