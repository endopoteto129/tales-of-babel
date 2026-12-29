# ミナ（村の子ども）：骨格と顔の土台はシエラ（元はソナ）、頭を大きくして子どもの比率に。赤い服と生成りの前掛け、茶の二つ結び
import os,sys; _d=os.path.dirname(os.path.abspath(__file__)); _b=os.path.abspath(_d+'/../sierra'); sys.path+=[p for p in (_d,_b) if p not in sys.path]
import importlib.util as iu, numpy as np
_s=iu.spec_from_file_location('sierra_char',_b+'/char.py'); XC=iu.module_from_spec(_s); _s.loader.exec_module(XC)
import face, shead, swear, wear as S, body as RB, hairs as SH, hair as HB, head as Hd; T=swear.T=S.T='/tmp/mi_'
from cloth import *; from cloth import sheet as _cs, path3; from core import *; from facetex import smooth
BIG=1.42; HJ=np.array([0,-12,830.]); KH=XC.KH*BIG; HO=HJ+(XC.HO-HJ)*BIG; SC=XC.SC; NAME='mina'; HAND=RB.HAND; THIN=('dress','apron','frill'); KINDS={'lash':2.7,'hair':.55}; Z=dict(XC.Z); KIT=XC.KIT; joints=XC.joints
SZ={'face':(1024,1024),'hair':(512,256),'dress':(900,700),'apron':(500,600),'shirt':(500,500),'boot':(300,300),'foot':(250,500),'sleeve1':(250,250),'sleeve-1':(250,250)}
def sheet(*a,**k): return _cs(*a,**k) if len(a)>1 else XC.sheet(a[0])
S.F=interp([(560,50),(655,45),(720,50),(752,48),(772,44),(785,38),(797,29),(812,24),(830,22)]); RED_='#c0483c'; CRM='#f3e3c6'; DK='#7c2a2a'
def DS(a,z,g=0): v=np.clip((655-z)/300,0,1); x,y=S.sect(a,48+92*v**.8+g,46+66*v**.8+g,-36-76*v**.8-g,2.0); return x,y
def hair():
    h=Hd.head(); h.f=[f for f in h.f if max(h.v[i][1] for i in f)<-24]; h.ol=0.; h.mat='neckd'; h.th=2.; h.n=np.tile([0,0,-1.],(len(h.v),1)); P=[h,Hd.plate(54,-62,58)]+Hd.neck()+SH.hair(); X=[]
    for s in (1,-1):   # 耳の後ろの二つ結び
        o=np.array([s*132,-46,96.])
        for k,(dx,dy,l) in enumerate(((44,6,-84),(66,-10,-62),(24,-24,-90),(50,24,-56),(74,8,-30))): X+=HB.blade(40,[o+[-s*22,0,16],o,o+[s*dx*.7,dy*.5,-8],o+[s*dx,dy,l*.6],o+[s*(dx*.7),dy,l]],mat='hair',under='hairsh',ink=(.1,.4),mass=.75,th=.55,wide=.5,root=.4,tp=1.2,n=22,gf=(lambda o:lambda v:U(np.asarray(v)-o-[0,0,-20]))(o))
        for m in (1,-1): q=path3(np.array([o+[s*2,0,4],o+[s*8,m*14,10],o+[s*9,m*26,10],o+[s*7,m*26,-2],o+[s*4,m*12,-4],o+[s*2,0,2]],float),20); X+=ribbon('bow',q,np.tile([s*.7,0,.7],(20,1)),np.interp(np.linspace(0,1,20),[0,.4,.6,1],[6,17,17,6]),2,'rribbon',1.)
    HB.lockuv([p for p in X if p.mat=='hair'],('hair',)); return P+X
def parts():
    face.draw('/tmp/face_s.png'); SH.goggletex(); SH.ribtex(); HB.cleantex('/tmp/hair_s.png','#a8643a','#7a4028','#532a20','#c07c4a','#ecb27a','#6e3a28',tipd=.6,vary=(1,.94,1.05,.98)); H=hair()
    for p in H: p.v=p.v*KH+HO; p.ol*=.8; p.grp='head'; p.mat='hair' if p.mat in('hairl1','hairl2') else p.mat
    s=sheet('shirt',lambda u,v:S.torso(2*np.pi*u+np.pi,806+(640-806)*v,2-4*np.exp(-((806+(640-806)*v-735)/28)**2)*0),48,30,'shirt',closed=True); q=Paint(s[0].grid,RED_,(700,700)); cs=tones(RED_)
    for m in (0,1):
        f=lambda l:[(1-u,v) if m else (u,v) for u,v in l]
        for l in ([(.42,1),(.40,.8),(.34,.65)],[(.20,.4),(.25,.55),(.33,.62)]): q.fold(f(l),6,cs,-1 if m else 1)
    q.border(5,'t',CRM); q.save(T+'shirt.png'); G=[('shirt',s)]
    p=np.array([S.torso(t,790,3) for t in np.linspace(.12,2*np.pi-.12,40)]); G[0][1].extend(ribbon('frillc',p+np.array([0,0,3]),np.array([U(np.array([k[0],k[1]+8,34.])) for k in p]),15,3,'cream',1.)); a=np.array([0,33,784.]); G[0][1].extend(S.gemq(a+[m*9,0,0],(0,.9,.4),9,6,'rribbon',3) if 0 else [S.gemq(a+np.array([m*8,2,0]),(0,.9,.4),9,6,'gold',3) for m in (1,-1)])
    def ds(u,v): a=2*np.pi*u+np.pi; z=655+(362-655)*v; x,y=DS(a,z,0); k=1+.05*v*np.sin(a*10); return (x*k,y*k,z)
    s=sheet('dress',ds,81,28,'dress','redin',2.4,closed=True); q=Paint(s[0].grid,RED_,(1200,900)); q.hang(np.linspace(.03,.97,16),0,.85,10,cs,4); us=np.linspace(0,1,40); q.line([(u,.92) for u in us],5,CRM); q.line([(u,.97) for u in us],8,DK); q.save(T+'dress.png'); C=s
    C+=_cs('frill',lambda u,v:(lambda a,z:(*[c*(1+.05*np.sin(a*10)*(655-z)/293) for c in DS(a,z,-5)],z))(2*np.pi*u+np.pi,385-42*v),121,6,'cream','creamsh',1.4,closed=True)
    def ap(u,v): a=(2*u-1)*.85*(.8+.2*v); z=652+(405-652)*v+10*abs(2*u-1)**3; x,y=DS(a,z,6+2*v); return (x,y,z)
    s=sheet('apron',ap,28,22,'apron','creamsh',2.2); q=Paint(s[0].grid,CRM,(600,700)); q.hang((.15,.35,.65,.85),0,.8,7,tones(CRM,(.86,.72,1.02)),3); q.border(4,'lrb','#c8a078'); q.poly([(.30,.32),(.70,.32),(.67,.62),(.33,.62)],'#e6cda4'); q.line([(.30,.32),(.70,.32)],2.5,'#a87850')
    for o,c in (((.42,.47),'#c0483c'),((.58,.47),'#d8943a')):   # ポケットの花の刺しゅう
        for k in range(5): t=k*1.257; q.poly([q.loc(o,(6*np.cos(t)+4*np.cos(b),6*np.sin(t)+4*np.sin(b))) for b in np.linspace(0,6.3,9)],c)
        q.poly([q.loc(o,(3*np.cos(b),3*np.sin(b))) for b in np.linspace(0,6.3,9)],'#f7d27a')
    q.save(T+'apron.png'); C+=s; G.append(('coat',C)); th=np.linspace(0,2*np.pi,49); p=np.array([(*DS(t,652,5),651) for t in th]); n=np.stack([np.sin(th),np.cos(th),0*th],1); B=ribbon('belt',p,n,17,3.5,'cream',1.,True)
    for m in (1,-1): q=path3(np.array([(0,-48,651),(m*18,-58,662),(m*36,-58,664),(m*38,-54,648),(m*16,-54,642),(0,-48,649)],float),22); B+=ribbon('bow',q,np.tile([0,-.7,.7],(22,1)),np.interp(np.linspace(0,1,22),[0,.4,.6,1],[8,22,22,8]),2.2,'cream',1.)
    G.append(('belts',B))
    for m in (1,-1):
        L_=tube('leg%d'%m,[(m*50,4,545,28,34),(m*51,6,500,33,39),(m*55,0,400,28,34),(m*58,-6,345,25,30),(m*66,-9,310,26,29),(m*75,-13,262,28,28),(m*77,-14,200,19,19)],'cream',22,30); bt=[p for p in S.boots(m)]
        Sh=np.array([m*72,-20,768.]); E=np.array([m*124,-28,655.]); Wr=np.array([m*170,-26,565.]); d=U(E-Sh); e=U(Wr-E); k=lambda t:Sh+d*t
        A=tube('sleeve%d'%m,[(*(k(-20)+np.array([-m*17,4,0])),5,12),(*(k(-14)+np.array([-m*10,3,0])),20,28),(*k(6),33,38),(*k(34),38,42),(*k(58),33,36),(*k(66),24,27),(*k(72),27,30),(*k(75),22,24)],'sleeve%d'%m,28,30,wob=lambda u,v:.04*np.sin(u*6.28*7)*np.clip((v-.4)/.2,0,1),cap=False); q=Paint(A[0].grid,CRM,(400,400)); q.gather(.86,-1,12,(.2,.4),tones(CRM,(.86,.72,1.))[:2],3); q.save(T+'sleeve%d.png'%m)
        A+=tube('fore%d'%m,[(*k(60),19,21),(*k(100),18,20),(*(E+e*2),18,19.5),(*(E+e*40),16,17),(*(E+e*80),12,13),(*Wr,9.5,11)],'skin',18,22); g=RB.glove(m,Wr,e); K=.92
        for p in g: p.v=Wr+(p.v-Wr)*K; p.mat='skin'
        g=[p for p in g if p.name.startswith(('hand','glove'))]; h=HAND[m]; f=lambda q:Wr+(q-Wr)*K; HAND[m]=dict(h,fing=[[f(q) for q in r] for r in h['fing']],thumb=[f(q) for q in h['thumb']]); G+=[('leg%d'%m,L_),('boot%d'%m,bt),('arm%d'%m,A+g)]
    return H+[p for g,ps in G for p in S.grp(ps,g)]
def specs(game=False):
    t=lambda n,mul:{'tex':T+n+'.png','mul':mul,'th':.02}; M={**shead.SPEC,**swear.specs()}; M={k:v for k,v in M.items() if 'tex' not in v}
    M.update({n:t(n,'#a88090') for n in ('shirt','dress')}); M.update({n:t(n,'#cdb0a8') for n in ('apron','sleeve1','sleeve-1')}); M.update({n:t(n,'#a89098') for n in ('boot','foot')}); M['hair']={'tex':'/tmp/hair_s.png','mul':'#b08c94','th':.1}; M['face']={'tex':'/tmp/face_s.png','mul':'#e2a88f','th':-.35}
    for n,b,s in (('hairsh','#7c442c','#58301f'),('hairdark','#8a4e32','#623624'),('hairline','#6a3a28','#4c2a20'),('rribbon','#d8943a','#9c5e28'),('redin',DK,'#521c22'),('gold_flat',CRM,'#c9a898')): M[n]={'base':b,'shade':s,'th':.02}
    return M
def base(out,Hinv,to):
    import nface; C=nface.CFG; C['brow']='#7a4630'; C['brow_shape']=[(18,116,2.),(28,119,3.4),(42,120,3.4),(54,117.5,2.6),(64,113,.8)]; C['iris']=dict(dark='#3a1a10',mid='#9a5428',light='#e0a052',glow='#ffe8b0',pup='#1c0c08'); C['paint']=C['paint']+[('#ff8a70',.12,48,62,16,11)]; nface.build(out,Hinv,lambda q:to(np.asarray(q)*KH+HO))
def chains(P):
    return [('Skirt%s%d'%(s,i),'Hips',[(lambda x,y:(m*x,y,z))(*DS(th,z,0)) for z in (645,560,460,360)]) for m,s in ((1,'L'),(-1,'R')) for i,th in enumerate((.35,1.15,1.95,2.8))]
def weight(p,W,L,t):
    if p.grp!='coat': return XC.weight(p,W,L,t)
    # スカートは骨の列の間を角度でなめらかに混ぜる（近い列だけで決めると、前の真ん中で左右が裂ける）
    V=p.v; sk=[c for c in t.CH if c[0].startswith('Skirt')]; g=np.linspace(-np.pi,np.pi,181); A=np.array([(.35,1.15,1.95,2.8)[int(c[0][-1])]*(1 if c[0][5]=='L' else -1) for c in sk])
    P=np.array([DS(q,V[:,2],0) for q in g]); th=g[np.argmin((P[:,0]-V[:,0])**2+(P[:,1]-V[:,1])**2,0)]
    o=np.argsort(A); a=A[o]; e=np.r_[a[-1]-2*np.pi,a,a[0]+2*np.pi]; D=np.zeros((len(sk),len(V)))
    for j,i in enumerate(o):
        l,c,r=e[j],e[j+1],e[j+2]; d=(th-c+np.pi)%(2*np.pi)-np.pi; D[i]=np.where(d<0,np.clip(1+d/(c-l),0,1),np.clip(1-d/(r-c),0,1))
    D/=D.sum(0); T=[np.interp(-V[:,2],(-645,-560,-460,-360),(0,1,2,3))]*len(sk); t.chainW(V,sk,W,DT=(D,T)); return True
