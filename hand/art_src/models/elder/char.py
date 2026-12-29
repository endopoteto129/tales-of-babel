# 長老：骨格と顔の土台はブラム、服と髪は oldo/vwear.py。白く長いひげと、床まで届く藤紫の衣
import os,sys; _d=os.path.dirname(os.path.abspath(__file__)); _b=os.path.abspath(_d+'/../bram'); sys.path+=[p for p in (_d,_d+'/../oldo',_b) if p not in sys.path]
import importlib.util as iu, numpy as np
_s=iu.spec_from_file_location('bram_char',_b+'/char.py'); BC=iu.module_from_spec(_s); _s.loader.exec_module(BC)
import jhead, bhead, bwear, jwear, hair as HB; T=bwear.T=jwear.T='/tmp/el_'
for k in 'WFB': f=getattr(bwear,k); g=(lambda f,k:lambda z:f(z)*{'W':.78,'F':.82,'B':.82}[k])(f,k); setattr(bwear,k,g); setattr(jwear,k,g)
bwear.SH=dict(S=(76,-10,704.),E=(128,-14,602.),Wr=(172,-6,494.))
import vwear as V; V.ARM=.74
from cloth import *; from cloth import sheet as _cs
KINDS=BC.KINDS; KH,HO,SC=BC.KH,BC.HO,BC.SC; NAME='elder'; HAND=V.HAND; THIN=('robe','stole'); Z=BC.Z; KIT=BC.KIT; joints,chains=BC.joints,BC.chains
SZ={'face':(1024,1024),'hair':(512,256),'shirt':(600,600),'robe':(1100,700),'robef':(400,700),'stole':(300,900),'sleeve1':(400,400),'sleeve-1':(400,400),'cape':(900,350),'hat':(500,170),'pants':(64,64),'boot':(200,200),'foot':(200,400)}
def sheet(*a,**k):
    if len(a)>1: return _cs(*a,**k)
    import eyekit; eyekit.face(a[0],BC.JC.FACE,a[0][:-len('_faces.png')])
def parts():
    jhead.draw(T+'face.png'); HB.cleantex(T+'hair.png','#e6e0dc','#b7adb0','#8d8288','#f3efea','#ffffff','#aba0a4',tipd=.6,vary=(1.,1.03,.96,1.02)); H=V.head(T+'face.png','elder')
    for p in H: p.v=p.v*KH+HO; p.ol*=.8
    # 額の上がった頭を隠す、縁に金を入れた平たい帽子（頭の単位で作り、体の単位へ直す）
    def hat(u,v): a=2*np.pi*u+np.pi; ph=np.radians(np.interp(v,[0,.45,.8,1],[1,38,60,79])); n=np.array([np.sin(a)*np.sin(ph),np.cos(a)*np.sin(ph),np.cos(ph)]); return (HB.C+HB.E*U(n)*np.interp(v,[0,.5,.8,1],[1.14,1.20,1.17,1.10]))*KH+HO+np.array([0,-1.5,0])
    s=sheet('hat',hat,60,16,'hat','inner',2.,closed=True); q,cs,sv=V.paint(s,'hat','#46396a',(900,300)); q.border(8,'b','#c9a35a'); q.line([(u,.70) for u in np.linspace(0,1,50)],2.5,'#c9a35a'); sv()
    for p in s: p.grp='head'
    H+=s; ROB='#5a4c80'; CRM='#e4d2a8'; GD='#c9a35a'; G=[('torso',V.shirt(ROB,GD,540))]
    def rb(u,v): a=.16+(2*np.pi-.32)*u; z=572+(64-572)*v; x,y=V.SK(a,z,2+4*v); k=1+.035*v*np.sin(a*9); return (x*k*.93,y*k*.93,z)
    s=sheet('robe',rb,84,34,'robe','inner',2.4); q,cs,sv=V.paint(s,'robe',ROB,(1400,900)); q.hang(np.linspace(.04,.96,15),0,.92,12,cs,4,.05); q.border(9,'lr',GD); q.border(16,'b',GD); q.line([(u,.90) for u in np.linspace(0,1,40)],3,GD); sv(); C=s
    def rf(u,v): a=-.30+.60*u; z=572+(72-572)*v; x,y=V.SK(a,z,-7); return (x*.93,y*.93,z)
    s=sheet('robef',rf,14,24,'robef','inner',2.); q,cs,sv=V.paint(s,'robef',CRM); q.hang((.3,.7),0,.9,7,cs,6); sv(); C+=s; G.append(('cloth',C))
    # 首から前へ垂れる帯
    S=[]
    for m in (1,-1):
        def st(u,v,m=m):
            z=np.interp(v,[0,1],[752,250]); x0=np.interp(z,[250,560,700,752],[52,44,46,50]); w=np.interp(z,[250,752],[34,24]); x=m*(x0+(u-.5)*w*1.1)
            if z>560: a=V.SW.thx(lambda t,k:V.torso(t,k,9),z,abs(x)); p=V.torso(a*m,z,9); return p
            f=lambda a:V.SK(a,z,13)[0]*.95; ts=np.linspace(0,1.4,40); a=np.interp(abs(x),[f(t) for t in ts],ts); r=V.SK(a,z,13); b=np.clip((560-z)/40,0,1); return (x,max(V.torso(.4,565,9)[1]*(1-b)+r[1]*.95*b,r[1]*.95),z)
        s=sheet('stole%d'%m,st,8,44,'stole','inner',2.6); S+=s; q,cs,sv=V.paint(s,'stole',CRM,(300,1200)); q.border(4,'lrb',GD)
        for v in (.12,.5,.88): q.poly([q.loc((.5,v),p) for p in ((0,16),(8,0),(0,-16),(-8,0))],'#8a5a9a'); q.line([q.loc((.5,v),p) for p in ((0,20),(11,0),(0,-20),(-11,0),(0,20))],2,GD)
        for v in (.94,.96): q.line([(0,v),(1,v)],2.5,'#8a5a9a')
        sv()
    G.append(('stole',S))
    # 肩の短いケープ
    def cp(u,v): a=.5+(2*np.pi-1.0)*u; z=768+(np.interp(abs(a-np.pi),[0,1.3,2.6],[668,690,672])-768)*v; e=v**.6; x,y=V.sect(a,34+88*e,28+54*e,-38-52*e,2.1); k=1+.02*v*np.sin(a*8); return (x*k,y*k,z)
    s=sheet('cape',cp,70,16,'cape','inner',2.4); q,cs,sv=V.paint(s,'cape','#46396a',(1200,500)); q.hang((.1,.2,.3,.42,.58,.7,.8,.9),.1,.85,8,cs,5); q.border(8,'lrb',GD); sv(); G.append(('vest',s))
    th=np.linspace(0,2*np.pi,61); p=np.array([(*V.sect(t,86,72,-68),560) for t in th]); n=np.stack([np.sin(th),np.cos(th),0*th],1); G.append(('belts',ribbon('belt',p,n,20,4,'strap',1.,True)))
    for m in (1,-1): G+=[('boot%d'%m,[p for p in V.boots(m,'#4c3a34','#2f2320') if p.v[:,2].mean()<75]),('arm%d'%m,V.arm(m,ROB,16,False,'skin'))]
    return H+[p for g,ps in G for p in V.SW.grp(ps,g)]
def specs(game=False):
    t=lambda n,mul:{'tex':T+n+'.png','mul':mul,'th':.02}; M={**bwear.specs(),**bhead.SPEC}; M={k:v for k,v in M.items() if 'tex' not in v}
    M.update({n:t(n,'#948cb0') for n in ('shirt','sleeve1','sleeve-1','robe','cape','hat','pants','boot','foot')}); M.update({n:t(n,'#c2a8a8') for n in ('stole','robef')}); M['hair']={'tex':T+'hair.png','mul':'#c0b4c4','th':.1}; M['face']={'tex':T+'face.png','mul':'#e2ac8e','th':-.35}
    for n,b,s in (('trim','#c9a35a','#8a6438'),('inner','#362c50','#241d38'),('lining','#6a5a92','#4c406e'),('strap','#6a4a34','#432e26'),('hairsh','#b6acb0','#8e848c'),('hairdark','#b6acb0','#8e848c'),('hairline','#a89ea2','#887e86'),('skin','#eab694','#b98470'),('scalp','#eab694','#b98470'),('neckd','#d9a486','#b07c68'),('gold_flat','#c9a35a','#8a6438')): M[n]={'base':b,'shade':s,'th':.02}
    return M
def base(out,Hinv,to):
    import nface; C=nface.CFG; C['brow']='#d8d0d0'; C['brow_shape']=[(4,127,9.),(14,131,15.),(32,135,17.),(50,133,15.),(74,120,7.)]; C['iris']=dict(dark='#2a2440',mid='#5a5480',light='#9a94c0',glow='#e8e4ff',pup='#121020'); C['skin']='#f6c6a4'; L='#a06a58'
    C['paint']=C['paint']+[(L,.45,24,99,14,2.),(L,.35,28,94,12,1.8),(L,.4,65,114,8,1.6),(L,.35,65,120,7,1.6),(L,.40,22,152,24,1.6),(L,.35,20,162,26,1.6),(L,.40,31,66,3,14)]; nface.build(out,Hinv,lambda q:to(np.asarray(q)*KH+HO))
def weight(p,W,L,t):
    if p.grp=='stole':
        z=p.v[:,2]; V.skirtW(p,W,t); X=np.zeros_like(W); t.spineW(z,X); k=t.ss(530,570,z)[:,None]; W[:]=W*(1-k)+X*k; return True
    if p.grp=='cloth': V.skirtW(p,W,t); return True
    return BC.weight(p,W,L,t)
