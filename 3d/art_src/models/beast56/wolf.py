# 狼：設定画の四面図（tripo_src/wolf_*.png, 画風Cの色）から起こす。y=330-px, z=479-py（側面図を1000x500に縮めた画素）
from shape import *
from PIL import Image,ImageDraw
BLUE='#5a678c'; CREAM='#f3e0cd'; NAVY='#1e2a4c'; RG=np.random.default_rng(7)
def body():
    b=Body()
    b.add([(0,20,262,52,62),(0,-60,268,56,66),(0,-140,278,50,58),(0,-205,292,46,48),(0,-245,300,34,38)],12)   # 胴
    b.add([(0,20,275,50,58),(0,75,300,42,54),(0,125,345,36,44),(0,150,362,34,38)],14)                          # 首
    b.add([(0,148,366,36,36),(0,180,368,30,29)],10); b.add([(0,180,358,22,20),(0,212,350,15,11.5),(0,240,345,10.5,7.5)],8); b.add([(22,160,352,18,22),(26,140,350,16,24)],10); b.add([(-22,160,352,18,22),(-26,140,350,16,24)],10)
    for m in (1,-1):
        b.add([(m*40,36,262,26,46),(m*46,30,215,24,34),(m*49,23,182,18,22),(m*51,26,130,13.5,16),(m*52,28,80,12.5,15),(m*53,34,42,14,16)],12)
        b.add([(m*53,40,24,21,20),(m*54,64,17,21,15)],8)
        for o in (-13,-4.5,4.5,13): b.add([(m*54+o,66,17,7,10),(m*54+o*1.12,88-abs(o)*0.5,11,6.5,8.5)],4)
        b.add([(m*36,-225,285,28,52),(m*46,-222,236,27,42),(m*54,-232,196,20,30),(m*62,-272,165,14,19),(m*68,-306,138,11.5,17),(m*71,-308,95,11,14),(m*73,-306,45,13,16)],12)
        b.add([(m*74,-300,24,20,20),(m*75,-280,17,20,15)],8)
        for o in (-12.5,-4.2,4.2,12.5): b.add([(m*75+o,-280,17,7,10),(m*75+o*1.12,-257-abs(o)*0.5,11,6.5,8.5)],4)
    return b
def paint():   # 横から見た塗り分け
    k=2; im=Image.new('RGB',(1000*k,500*k),BLUE); d=ImageDraw.Draw(im); pl=lambda q,c=CREAM:d.polygon([(x*k,y*k) for x,y in q],fill=c)
    pl([(70,140),(96,133),(120,130),(140,122),(168,118),(196,122),(236,124),(208,133),(232,146),(206,148),(222,164),(206,164),(214,200),(236,214),(232,236),(258,250),(262,300),(150,300),(150,160),(70,160)])   # 頬から胸
    pl([(122,98),(140,86),(160,84),(148,94),(134,102)]); pl([(108,126),(120,116),(132,114),(126,124)])   # 眉、鼻筋の下
    pl([(326,232),(338,250),(352,240),(372,256),(384,244),(412,250),(438,234),(470,226),(500,216),(470,240),(505,246),(500,300),(326,300)])   # 腹
    pl([(262,322),(270,356),(278,334),(292,392),(300,346),(306,320),(314,290),(322,250),(332,262),(345,300),(345,500),(215,500),(230,400),(262,400)])   # 前脚
    pl([(596,170),(606,196),(612,214),(600,206),(618,250),(606,236),(626,300),(612,282),(622,330),(596,300),(560,262),(548,262),(580,330),(610,400),(500,400),(500,500),(690,500),(690,150),(610,150)])   # 後ろ脚
    im.save('/tmp/wolf_side.png')
    for n,b,c,t in (('tuft',BLUE,None,0),('tuftw',BLUE,CREAM,0.34),('tuftc',CREAM,None,0)):
        im=Image.new('RGB',(128,256),b); d=ImageDraw.Draw(im)
        if c: d.polygon([(0,0),(128,0),(128,60),(100,256*t),(84,70),(64,256*t*1.25),(44,70),(28,256*t),(0,60)],fill=c)
        d.line([(64,60),(64,200)],fill='#46527a' if b==BLUE else '#d9bfae',width=5); im.save('/tmp/wolf_%s.png'%n)
def eye(b,m):   # 目：斜めのつり目を顔の面に貼る
    o=np.array([m*70,230,390.]); c=np.array([m*20,186,374.]); d=U(c-o); r=U(np.cross(d,[0,0,1.])); r=r if r[1]>0 else -r; u=np.cross(r,d); u=u if u[2]>0 else -u; P=[]   # r=鼻の方, u=上
    def poly(q,mat,h):
        V=[];N=[]
        for x,y in q: p,n=b.hit(c-d*40+r*x+u*y,d); V.append(p-d*h); N.append(n)
        ctr=np.mean([[x,y] for x,y in q],0); p,n=b.hit(c-d*40+r*ctr[0]+u*ctr[1],d); V.append(p-d*(h+0.3)); k=len(q); F=[(i,(i+1)%k,k) for i in range(k)]; V=np.array(V)
        if normals(V,F)[-1]@d>0: F=[f[::-1] for f in F]
        P.append(Part('eye',V,F,mat,None,None,0.0))
    poly([(17,-6),(8,-7),(-4,-5),(-14,3),(-20,12),(-6,10),(6,4),(15,-2)],'dark',0.8); poly([(11,-4),(5,-5.5),(-4,-3.5),(-10,3),(-9,6.5),(-1,5.5),(6,1.5)],'eye',1.6); poly([(2.4,-3.6),(-1.2,-2.4),(-2.6,2),(-1,4.6),(1.6,2)],'dark',2.2); poly([(-3,2),(-5.5,2),(-5,4.4),(-3,4.4)],'white',2.8); return P
def parts():
    paint(); b=body(); v,f,n=b.mesh(3.6,0.34); uv=np.stack([(330-v[:,1])/1000,1-(479-v[:,2])/500],1); p=Part('body',v,f,'side',uv,n,1.0); P=[p]
    def T(path,up,w,mat,g,**k): q=tuft(path,up,w,mat,**k); q.grp=g; P.append(q)
    # たてがみ：首の軸に沿った輪
    ax=lambda t:np.array([0,np.interp(t,[0,1],[140,8]),np.interp(t,[0,.5,1],[372,330,300])])
    for i,t in enumerate(np.linspace(0,1,7)):
        c=ax(t); r=np.interp(t,[0,.4,1],[34,50,58]); m=10+i//2; back=U(np.array([0,-1,-0.35-0.25*t]))
        for j in range(m):
            a=2*np.pi*(j+0.5*(i%2))/m+RG.uniform(-.1,.1); o=np.array([np.sin(a),0.30*-np.cos(a),np.cos(a)]); low=np.cos(a)<-0.25; o=U(o); s0=c+o*r*0.80; L=RG.uniform(66,104)*(1.0 if not low else 0.95)
            bk=U(np.array([0,-0.25,-1.])) if low else back; flare=0.62 if not low else 0.34; q=[s0,s0+o*L*0.34+bk*L*0.22,s0+o*L*flare+bk*L*0.62,s0+o*L*(flare-0.05)+bk*L*1.02+np.array([0,0,L*(0.30 if np.cos(a)>0.2 else 0.08 if np.cos(a)>-.25 else 0)])]
            fr=low and abs(np.sin(a))<0.75; T(q,o,RG.uniform(34,44),'tuftc' if fr else 'tuftw' if (i+j)%3==0 else 'tuft','mane%d'%(0 if t<0.45 else 1))
    # 頬
    for m in (1,-1):
        for y,z,L,mt,dx,dz in ((146,372,46,'tuft',.75,.18),(150,356,50,'tuftc',.62,-.1),(152,340,46,'tuftc',.5,-.38),(138,388,40,'tuft',.6,.5),(166,334,30,'tuftc',.32,-.55)):
            s0=np.array([m*30.,y,z]); d=U(np.array([m*dx,-1,dz])); T([s0,s0+d*L*.5+np.array([m*4,0,0]),s0+d*L],(m,0.2,0.3),24,mt,'head')
    # 額と背
    for x,y,z,L in ((0,150,398,40),(12,138,400,36),(-12,138,400,36)): T([(x,y,z),(x*1.2,y-L*.5,z+10),(x*1.5,y-L,z+13)],(0,0,1),20,'tuft','head')
    for i,y in enumerate(np.linspace(-20,-235,10)):
        for x in ((-20,20) if i%2 else (0,)): z=np.interp(y,[-245,-140,-20],[336,336,334]); L=RG.uniform(54,78); T([(x,y,z-10),(x*1.2,y-L*.5,z+3),(x*1.3,y-L,z+15)],(x*0.02,0,1),30,'tuftw' if i%3==1 else 'tuft','spine%d'%(0 if y>-120 else 1))
    # 肩、わき腹、ひじ、もも、かかと
    for m in (1,-1):
        for y,z,L,mt in ((22,300,64,'tuft'),(-4,304,66,'tuft'),(38,276,60,'tuft'),(6,274,62,'tuftw'),(-24,284,60,'tuft'),(-10,250,54,'tuft')):
            s0=np.array([m*50.,y,z]); d=U(np.array([m*.22,-.62,-.72])); T([s0-d*8,s0+d*L*.5+np.array([m*9,0,0]),s0+d*L+np.array([m*5,0,0])],(m,0,.25),34,mt,'chest')
        for y,z,L,d0,mt,g in ((4,206,62,(.1,-.8,-.6),'tuftc','fl'),(10,186,50,(.05,-.6,-.8),'tuftc','fl'),(-258,240,66,(.1,-.7,-.7),'tuftc','hl'),(-256,276,70,(.1,-.7,-.7),'tuftw','hl'),(-284,172,52,(.0,-.55,-.85),'tuftc','hl')):
            s0=np.array([m*(44 if g=='fl' else 50),y,z]); d=U(np.array([m*d0[0],d0[1],d0[2]])); T([s0,s0+d*L*.5+np.array([m*2,0,0]),s0+d*L],(m*.7,-.6,.2),24,mt,g+('1' if m>0 else '-1'))
        for y,L in ((0,74),(-28,70),(-58,62),(-88,52)): s0=np.array([m*20,y,216+max(0,-y-50)*0.18]); d=U(np.array([m*.12,-.88,-.42])); T([s0,s0+d*L*.5+np.array([0,0,-3]),s0+d*L],(m*.5,0,-.8),24,'tuftc','spine0')
    # 尾
    tl=path3([(0,-238,318),(0,-310,314),(0,-420,292),(0,-515,240),(0,-582,176),(0,-606,98)],40); tr=interp([(0,12),(.15,20),(.4,32),(.65,31),(.85,17),(1,3)]); tan=U(np.gradient(tl,axis=0)); k=0
    b2=Body().add([(*tl[i],tr(i/39)*.8,tr(i/39)*.9) for i in range(0,34,3)],4); v,f,n=b2.mesh(6,0.5); q=Part('tailcore',v,f,'tuft',np.full((len(v),2),(.1,.1)),n,0.6); q.grp='tail'; P.append(q)
    for i,t in enumerate(np.linspace(0.02,0.88,12)):
        c=tl[int(t*39)]; e=tan[int(t*39)]; r=float(tr(t)); m=6
        for j in range(m):
            a=2*np.pi*(j+.5*(i%2))/m; sd=np.array([1.,0,0]); up=np.cross(sd,e); up=up if up[2]>0 else -up; o=sd*np.sin(a)+up*np.cos(a); L=RG.uniform(120,185)*np.interp(t,[0,.3,1],[.6,1,.8]); s0=c+o*r*.55; i2=min(39,int(t*39)+int(L/15)); e2=tan[i2]
            T([s0,s0+o*r*.55+e*L*.4,s0+o*r*.62+e*L*.4+e2*L*.32,s0+o*r*(.55+.5*RG.random())+e*L*.4+e2*L*.66],o,RG.uniform(40,54),'tuftc' if t>0.6 else 'tuftw' if t>0.38 or (i+j)%5==0 else 'tuft','tail')
    T([tl[33],tl[36],tl[39]+np.array([0,4,-22])],(0,-1,0),40,'tuftc','tail')
    # 耳
    for m in (1,-1):
        for off,w,mt,s in ((0,46,'tuft',1.0),(15,27,'earin',.80)):
            base=np.array([m*25,146+off,388.]); tip=base+np.array([m*17,-6,72])*s; T([base-np.array([0,0,10]),base+np.array([m*13,3,32])*s,tip],(m*.25,1,.1),w,mt,'head',th=0.14 if off else 0.42,wide=0.28)
    # 鼻、口の線、目
    jb=Body().add([(0,172,347,12,7),(0,200,337,12,7),(0,229,335,8,5)],5); v,f,n=jb.mesh(2.2,.6); q=Part('jaw',v,f,'side',np.stack([(330-v[:,1])/1000,1-(479-v[:,2])/500],1),n,.8); q.grp='jaw'; P.append(q)   # 下あご。閉じているときは上あごに隠れる
    mb=Body().add([(0,172,346,12,7),(0,205,342,10,3.5),(0,226,340,6,2)],3); v,f,n=mb.mesh(2,.6); q=Part('tongue',v,f,'tongue',None,n,0.); q.grp='jaw'; P.append(q)
    for m in (1,-1):
        for x,y,z,L,g,s in ((7.5,234,343,13,'head',-1),(6.5,226,338,10,'jaw',1),(11,216,344,7,'head',-1),(12.5,204,345,7,'head',-1),(9,212,338,6,'jaw',1)): q=tuft([(m*x,y,z-s*3),(m*x,y+1,z+s*L*.5),(m*x*.95,y-1,z+s*L)],(m*.4,1,0),5.5 if L>9 else 4.5,'white',th=.5,n=6,wide=.12,ol=.3,name='tooth'); q.grp=g; P.append(q)
    nb=Body().add([(4.5,250,347,6.5,5.5),(-4.5,250,347,6.5,5.5)],4); v,f,n=nb.mesh(1.6,0.6); P.append(Part('nose',v,f,'dark',None,n,0.5))
    for m in (1,-1):
        l=[]
        for y,z in ((243,341.5),(234,341),(222,341.5),(208,343),(196,346),(187,351)): p,nn=b.hit((m*70,y,z),(-m,0,0)); l.append((p,nn))
        from cloth import ribbon
        P+=ribbon('mouth',np.array([p for p,_ in l]),np.array([n for _,n in l]),2.0,0.8,'dark',0.0); P+=eye(b,m)
        # 爪
        for y0,x0,sp in ((88,54,13),(-257,75,12.5)):
            for o in (-1,-.35,.35,1): c=np.array([m*x0+o*sp*1.12,y0-abs(o)*6+4,12.]); q=tuft([c,c+np.array([0,9,1.]),c+np.array([0,15,-9.])],(0,.5,1),8,'dark',th=.45,n=6,ol=0.3,name='claw'); q.grp=('ff' if y0>0 else 'hf')+('1' if m>0 else '-1'); P.append(q)
        for base,tip,w in (((m*50,16,318),(m*98,-72,432),40),((m*58,38,300),(m*92,22,356),24),((m*62,-22,304),(m*108,-74,346),26),((m*44,-30,318),(m*72,-92,372),20)):
            for q in crystal(base,tip,w): q.grp='chest'; P.append(q)
    for p in P:
        if not hasattr(p,'grp'): p.grp='head' if p.name in ('nose','eye','mouth') else 'skin'
    return P
def specs():
    S={'side':{'tex':'/tmp/wolf_side.png','mul':'#7f7da8','th':0.02}}
    for n,m in (('tuft','#7f7da8'),('tuftw','#7f7da8'),('tuftc','#c0a0a4')): S[n]={'tex':'/tmp/wolf_%s.png'%n,'mul':m,'th':0.05}
    for n,b,s in (('dark','#1d2036','#14152a'),('eye','#ffc233','#e0921e'),('white','#fffaf0','#fffaf0'),('tongue','#b8505c','#7a3348'),('earin','#e6c3b4','#a8848a'),('cr_lit','#ffe49a','#e9b650'),('cr_mid','#efb142','#c97a34'),('cr_dark','#d2693f','#9c3a3c')): S[n]={'base':b,'shade':s,'th':0.02}
    return S
# ---------- 骨と動き（export.py が使う）
SC=1.05/340; NAME='wolf'; SZ={'side':(2000,1000)}
BONES=[('Root',None,(0,0,0)),('Hips','Root',(0,-215,295)),('Spine','Hips',(0,-140,282)),('Chest','Spine',(0,-40,275)),('Neck','Chest',(0,60,300)),('Head','Neck',(0,142,362)),('Jaw','Head',(0,170,350))]
LEG={}
for m,s in ((1,'L'),(-1,'R')):
    BONES+=[('F1'+s,'Chest',(m*45,30,240)),('F2'+s,'F1'+s,(m*50,20,186)),('F3'+s,'F2'+s,(m*52,30,52)),('H1'+s,'Hips',(m*42,-222,292)),('H2'+s,'H1'+s,(m*50,-226,212)),('H3'+s,'H2'+s,(m*67,-304,146)),('H4'+s,'H3'+s,(m*73,-306,42))]
    LEG['F'+s]=['F1'+s,'F2'+s,'F3'+s]; LEG['H'+s]=['H1'+s,'H2'+s,'H3'+s,'H4'+s]
_tl=[(0,-238,318),(0,-330,312),(0,-430,288),(0,-520,236),(0,-580,176)]; BONES+=[('T%d'%i,'Hips' if i==0 else 'T%d'%(i-1),q) for i,q in enumerate(_tl)]
SEG=[('Hips',(0,-245,298),(0,-190,292),44),('Spine',(0,-150,282),(0,-70,270),54),('Chest',(0,-30,268),(0,35,266),56),('Neck',(0,72,302),(0,125,345),46),('Head',(0,160,368),(0,245,345),30)]
for m,s in ((1,'L'),(-1,'R')): SEG+=[('F1'+s,(m*46,32,226),(m*49,24,196),24),('F2'+s,(m*50,24,170),(m*52,30,74),15),('F3'+s,(m*53,40,26),(m*54,80,14),18),('H1'+s,(m*44,-226,270),(m*50,-226,226),36),('H2'+s,(m*55,-240,192),(m*63,-288,158),18),('H3'+s,(m*68,-306,134),(m*73,-307,66),14),('H4'+s,(m*74,-300,24),(m*75,-262,14),18)]
def weight(p,bi):
    """毛は根元の骨ごと1つの塊で、体はなめらかに、尾は長さに沿って"""
    V=p.v; W=np.zeros((len(V),len(bi))); g=p.grp
    if g=='tail':
        q=np.array(_tl+[(0,-606,98)],float); y=np.stack([np.linalg.norm(V[:,1:]-c,axis=1) for c in path3(q,51)[:,1:]],1).argmin(1)/10.
        for i in range(5): W[:,bi['T%d'%i]]=np.maximum(0,1-np.abs(np.clip(y,0.5,4.5)-0.5-i))
        return W
    fix={'head':'Head','jaw':'Jaw','mane0':'Neck','chest':'Chest','ff1':'F3L','ff-1':'F3R','hf1':'H4L','hf-1':'H4R'}
    if g in fix: W[:,bi[fix[g]]]=1; return W
    R=V if g=='skin' else np.repeat(p.root[None],len(V),0)
    for n,a,b,r in SEG:
        a,b=np.array(a,float),np.array(b,float); t=np.clip((R-a)@(b-a)/((b-a)@(b-a)),0,1); d=np.linalg.norm(R-a-t[:,None]*(b-a),axis=1)/r
        if n[-1] in 'LR': d=np.where(R[:,0]*a[0]<0,9,d)
        W[:,bi[n]]=1/(0.15+d)**7
    return W
def rest(): return dict(root=(0,0,0),pitch=0,chest=0,neck=0,head=0,yaw=0,roll=0,tail=[0]*5,wag=[0]*5,**{k:(0,0,0) for k in ('FL','FR','HL','HR')})
def clips():   # 名前: (長さ, [(時刻, 姿勢)])。足は休止位置からのずれ(y,z)と爪先の傾き
    S,Cs=np.sin,np.cos; O={}
    def mk(jaw=0,**k): d=rest(); d.update(k); d['x']={'Jaw':(jaw,0,0)}; return d
    n=12; O['idle']=(2.4,[(2.4*i/n,mk(root=(0,0,-2.5+2.5*Cs(a)),chest=1.5*S(a),neck=2*S(a-.6),head=-2*S(a-1.0),yaw=3*S(a),tail=[4*S(a-.5*j) for j in range(5)],wag=[7*S(a-.7*j) for j in range(5)])) for i in range(n+1) for a in [2*np.pi*i/n]])
    def step(f,st,h):   # f:0..1  前半は接地して後ろへ、後半は持ち上げて前へ
        f%=1
        return (st*(1-4*f),0,0) if f<0.5 else (-st+2*st*(1-Cs((f-.5)*2*np.pi))/2,h*S((f-.5)*2*np.pi),32*S((f-.5)*2*np.pi))
    n=16; O['walk']=(0.56,[(0.56*i/n,mk(root=(0,0,-14+7*Cs(4*np.pi*f+.6)),pitch=2.5*S(4*np.pi*f),neck=6+3*S(4*np.pi*f),head=-4-3*S(4*np.pi*f),FL=step(f,62,48),HR=step(f+.04,62,44),FR=step(f+.5,62,48),HL=step(f+.54,62,44),tail=[6-2*j+4*S(4*np.pi*f-.6*j) for j in range(5)],wag=[5*S(2*np.pi*f-.7*j) for j in range(5)])) for i in range(n+1) for f in [i/n]])
    cr=mk(8,root=(0,-34,-62),pitch=9,chest=4,neck=14,head=-24,FL=(24,0,0),FR=(10,0,0),HL=(-6,0,0),HR=(8,0,0),tail=[14,8,2,-4,-6])
    O['windup']=(0.42,[(0,rest()),(0.20,cr),(0.42,dict(cr,root=(0,-44,-72),pitch=11))])
    lp=mk(34,root=(0,56,24),pitch=-15,chest=-9,neck=-6,head=10,FL=(120,96,-30),FR=(98,74,-30),HL=(-66,-4,40),HR=(-52,0,34),tail=[22,10,4,0,-4])
    bt=mk(6,root=(0,78,-34),pitch=11,chest=5,neck=16,head=16,FL=(86,0,0),FR=(66,0,0),HL=(24,0,10),HR=(6,0,10),tail=[16,10,6,2,0])
    O['attack']=(0.62,[(0,cr),(0.11,lp),(0.22,bt),(0.36,dict(bt,root=(0,66,-38))),(0.62,rest())])
    hu=mk(16,root=(0,-26,-22),pitch=-7,chest=-8,neck=-20,head=24,yaw=16,roll=7,FL=(16,14,20),tail=[-10,6,8,6,4]); O['hurt']=(0.4,[(0,rest()),(0.07,hu),(0.2,dict(hu,root=(0,-22,-20))),(0.4,rest())])
    return O
