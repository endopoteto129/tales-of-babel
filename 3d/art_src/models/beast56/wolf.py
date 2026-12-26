# 狼：設定画の四面図（tripo_src/wolf_*.png, 画風Cの色）から起こす。y=330-px, z=479-py（側面図を1000x500に縮めた画素）
from shape import *
from PIL import Image,ImageDraw
BLUE='#4c5878'; DEEP='#2c3658'; CREAM='#ead3b0'; NAVY='#1e2a4c'; RG=np.random.default_rng(7)
def body():
    b=Body()
    b.add([(0,20,262,52,62),(0,-60,268,56,66),(0,-140,278,50,58),(0,-205,292,46,48),(0,-245,300,34,38)],12)   # 胴
    b.add([(0,20,275,50,58),(0,75,300,42,54),(0,125,345,36,44),(0,150,362,34,38)],14)                          # 首
    b.add([(0,148,366,36,36),(0,180,368,30,29)],10); b.add([(0,180,358,22,20),(0,212,350,15,11.5),(0,240,345,10.5,7.5)],8); b.add([(22,160,352,18,22),(26,140,350,16,24)],10); b.add([(-22,160,352,18,22),(-26,140,350,16,24)],10)
    for m in (1,-1):
        b.add([(m*42,38,262,34,54),(m*48,32,215,31,42),(m*51,24,182,24,29),(m*53,26,130,19,22),(m*54,29,80,17.5,20),(m*55,35,42,19,20)],12)
        b.add([(m*55,42,25,27,23),(m*56,68,19,27,18)],8)
        for o in (-13,-4.5,4.5,13): b.add([(m*56+o*1.3,72,19,9,12),(m*56+o*1.45,97-abs(o)*0.6,13,8.5,10.5)],4)
        b.add([(m*38,-222,285,36,62),(m*47,-220,236,35,52),(m*55,-232,196,27,38),(m*63,-272,165,19,24),(m*69,-306,138,15.5,21),(m*72,-308,95,15,18),(m*74,-306,45,17.5,19)],12)
        b.add([(m*75,-298,25,25,23),(m*76,-276,19,25,18)],8)
        for o in (-12.5,-4.2,4.2,12.5): b.add([(m*76+o*1.25,-272,19,9,12),(m*76+o*1.4,-248-abs(o)*0.6,13,8.5,10.5)],4)
    return b
def paint():   # 横から見た塗り分け
    k=2; im=Image.new('RGB',(1000*k,500*k),BLUE); d=ImageDraw.Draw(im); pl=lambda q,c=CREAM:d.polygon([(x*k,y*k) for x,y in q],fill=c)
    pl([(70,140),(96,133),(120,130),(140,122),(168,118),(196,122),(236,124),(208,133),(232,146),(206,148),(222,164),(206,164),(214,200),(236,214),(232,236),(258,250),(262,300),(150,300),(150,160),(70,160)])   # 頬から胸
    pl([(122,98),(140,86),(160,84),(148,94),(134,102)]); pl([(108,126),(120,116),(132,114),(126,124)])   # 眉、鼻筋の下
    pl([(326,232),(338,250),(352,240),(372,256),(384,244),(412,250),(438,234),(470,226),(500,216),(470,240),(505,246),(500,300),(326,300)])   # 腹
    pl([(262,322),(270,356),(278,334),(292,392),(300,346),(306,320),(314,290),(322,250),(332,262),(345,300),(345,500),(215,500),(230,400),(262,400)])   # 前脚
    pl([(618,250),(606,236),(626,300),(612,282),(622,330),(596,300),(560,262),(548,262),(580,330),(610,400),(500,400),(500,500),(690,500),(690,300),(630,262)])   # 後ろ脚
    # 毛並みの影：後ろ下へ流れる、とがった濃い面（胴、もも、肩、すね）
    for x,y,L,w in ((330,170,70,16),(372,182,80,18),(424,174,84,18),(470,186,78,16),(512,176,70,16),(400,212,70,13),(456,214,60,12),(545,190,74,20),(572,214,70,18),(536,236,60,15),(300,214,56,14),(286,250,50,12),(276,196,54,13),(590,262,46,11),(566,282,40,10)):
        pl([(x,y-w*.5),(x+L*.55,y-w*.1),(x+L,y+L*.34),(x+L*.52,y+w*.7),(x+L*.62,y+w*1.7),(x+L*.2,y+w*.8),(x+L*.16,y+w*1.5)],DEEP)
    im.save('/tmp/wolf_side.png')
    for n,b,c in (('tuft',BLUE,DEEP),('tuftd','#3d4870',DEEP),('tuftw',BLUE,CREAM),('tuftc',CREAM,'#dcc3a4')):   # 毛束：根元から先へ細く抜ける濃い筋を、中心を外して入れる
        im=Image.new('RGB',(128,256),b); d=ImageDraw.Draw(im)
        for x0,x1,y1,w in ((14,40,150,16),(52,60,96,10),(92,76,186,20),(120,96,120,12)): d.polygon([(x0-w/2,0),(x0+w/2,0),(x1,y1)],fill=c)
        im.save('/tmp/wolf_%s.png'%n)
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
    def T(path,up,w,mat,g,**k): q=tuft(path,up,w,mat,**{**({'ol':.35} if mat=='tuftc' else {}),**k}); q.grp=g; P.append(q)
    # たてがみ：首の軸に沿った輪
    ax=lambda t:np.array([0,np.interp(t,[0,1],[140,8]),np.interp(t,[0,.5,1],[372,330,300])])
    for i,t in enumerate(np.linspace(0,1,8)):
        c=ax(t); r=np.interp(t,[0,.4,1],[34,50,58]); m=12+i//2; back=U(np.array([0,-1,-0.35-0.25*t]))
        for j in range(m):
            a=2*np.pi*(j+0.5*(i%2))/m+RG.uniform(-.1,.1); o=np.array([np.sin(a),0.30*-np.cos(a),np.cos(a)]); low=np.cos(a)<-0.25; o=U(o); s0=c+o*r*0.80; L=RG.uniform(76,126)*(1.0 if not low else 0.95)
            bk=U(np.array([0,-0.25,-1.])) if low else back; flare=0.62 if not low else 0.34; q=[s0,s0+o*L*0.34+bk*L*0.22,s0+o*L*flare+bk*L*0.62,s0+o*L*(flare-0.05)+bk*L*1.02+np.array([0,0,L*(0.30 if np.cos(a)>0.2 else 0.08 if np.cos(a)>-.25 else 0)])]
            fr=low and abs(np.sin(a))<0.75; T(q,o,RG.uniform(26,38),'tuftc' if fr else 'tuftd' if (i+j)%3==0 else 'tuft','mane%d'%(0 if t<0.45 else 1))
    # 頬
    for m in (1,-1):
        for y,z,L,mt,dx,dz in ((146,372,46,'tuft',.75,.18),(150,356,50,'tuftc',.62,-.1),(152,340,46,'tuftc',.5,-.38),(138,388,40,'tuft',.6,.5),(166,334,30,'tuftc',.32,-.55)):
            s0=np.array([m*30.,y,z]); d=U(np.array([m*dx,-1,dz])); T([s0,s0+d*L*.5+np.array([m*4,0,0]),s0+d*L],(m,0.2,0.3),24,mt,'head')
    # 額と背
    for x,y,z,L in ((0,150,398,40),(12,138,400,36),(-12,138,400,36)): T([(x,y,z),(x*1.2,y-L*.5,z+10),(x*1.5,y-L,z+13)],(0,0,1),20,'tuft','head')
    for i,y in enumerate(np.linspace(-20,-235,10)):
        for x in ((-20,20) if i%2 else (0,)): z=np.interp(y,[-245,-140,-20],[336,336,334]); L=RG.uniform(54,78); T([(x,y,z-10),(x*1.2,y-L*.5,z+3),(x*1.3,y-L,z+15)],(x*0.02,0,1),30,'tuftd' if i%3==1 else 'tuft','spine%d'%(0 if y>-120 else 1))
    # 肩、わき腹、ひじ、もも、かかと
    for m in (1,-1):
        for y,z,L,mt in ((22,300,64,'tuft'),(-4,304,66,'tuft'),(38,276,60,'tuft'),(6,274,62,'tuftd'),(-24,284,60,'tuft'),(-10,250,54,'tuft')):
            s0=np.array([m*50.,y,z]); d=U(np.array([m*.22,-.62,-.72])); T([s0-d*8,s0+d*L*.5+np.array([m*9,0,0]),s0+d*L+np.array([m*5,0,0])],(m,0,.25),34,mt,'chest')
        for y,z,L,d0,mt,g in ((4,206,62,(.1,-.8,-.6),'tuftc','fl'),(10,186,50,(.05,-.6,-.8),'tuftc','fl'),(-258,240,66,(.1,-.7,-.7),'tuftc','hl'),(-256,276,70,(.1,-.7,-.7),'tuftd','hl'),(-284,172,52,(.0,-.55,-.85),'tuftc','hl')):
            s0=np.array([m*(44 if g=='fl' else 50),y,z]); d=U(np.array([m*d0[0],d0[1],d0[2]])); T([s0,s0+d*L*.5+np.array([m*2,0,0]),s0+d*L],(m*.7,-.6,.2),24,mt,g+('1' if m>0 else '-1'))
        for y,L in ((0,74),(-28,70),(-58,62),(-88,52)): s0=np.array([m*20,y,216+max(0,-y-50)*0.18]); d=U(np.array([m*.12,-.88,-.42])); T([s0,s0+d*L*.5+np.array([0,0,-3]),s0+d*L],(m*.5,0,-.8),24,'tuftc','spine0')
    # 尾
    tl=path3([(0,-238,318),(0,-292,346),(0,-370,366),(0,-446,344),(0,-508,290),(0,-548,232)],40); tr=interp([(0,14),(.15,24),(.4,38),(.65,38),(.85,22),(1,4)]); tan=U(np.gradient(tl,axis=0)); k=0
    b2=Body().add([(*tl[i],tr(i/39)*.8,tr(i/39)*.9) for i in range(0,34,3)],4); v,f,n=b2.mesh(6,0.5); q=Part('tailcore',v,f,'tuft',np.full((len(v),2),(.1,.1)),n,0.6); q.grp='tail'; P.append(q)
    for i,t in enumerate(np.linspace(0.0,0.86,11)):   # 軸に沿って流れ、下側ほど先が外へはねる
        c=tl[int(t*39)]; r=float(tr(t)); m=7 if t>.25 else 6
        for j in range(m):
            a=2*np.pi*(j+.5*(i%2))/m+RG.uniform(-.15,.15); sd=np.array([1.,0,0]); L=RG.uniform(170,240)*np.interp(t,[0,.25,.7,1],[.55,1,.95,.7]); low=max(0,-np.cos(a)); q=[]
            for s in (0,.3,.62,1.):
                x=min(1.0,t+s*L/470); k=x*39; k0=min(38,int(k)); pc=tl[k0]+(tl[k0+1]-tl[k0])*(k-k0)+tan[39]*max(0,(t+s*L/470-1.0))*470*.8; e=tan[k0]; up=np.cross(sd,e); up=up if up[2]>0 else -up; o=sd*np.sin(a)+up*np.cos(a)
                q.append(pc+o*(float(tr(x))*(.55+.55*np.sin(min(s,.6)/.6*np.pi/2))+L*s*s*(.10+.22*low)))
            e=tan[int(t*39)]; up=np.cross(sd,e); up=up if up[2]>0 else -up
            T(q,sd*np.sin(a)+up*np.cos(a),RG.uniform(50,72),'tuftd' if low>.5 or (i+j)%5==0 else 'tuft','tail',wide=.45)
    for x,z,L in ((0,0,96),(-12,8,74),(12,-6,80)): T([tl[33]+[x*.4,0,0],tl[37]+[x,0,z],tl[39]+np.array([x*1.2,-L*.5,-L*.42+z]),tl[39]+np.array([x,-L*.6,-L])],(x*.03,-1,.4),44,'tuft','tail')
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
        for y0,x0,sp in ((97,56,17.5),(-248,76,16.5)):
            for o in (-1,-.35,.35,1): c=np.array([m*x0+o*sp*1.12,y0-abs(o)*6+4,12.]); q=tuft([c,c+np.array([0,12,2.]),c+np.array([0,21,-11.])],(0,.5,1),10.5,'dark',th=.45,n=6,ol=0.3,name='claw'); q.grp=('ff' if y0>0 else 'hf')+('1' if m>0 else '-1'); P.append(q)
        for base,tip,w in (((m*50,16,318),(m*98,-72,432),40),((m*58,38,300),(m*92,22,356),24),((m*62,-22,304),(m*108,-74,346),26),((m*44,-30,318),(m*72,-92,372),20)):
            for q in crystal(base,tip,w): q.grp='chest'; P.append(q)
    for p in P:
        if not hasattr(p,'grp'): p.grp='head' if p.name in ('nose','eye','mouth') else 'skin'
    return P
def specs():
    S={'side':{'tex':'/tmp/wolf_side.png','mul':'#5c5f92','th':0.12}}
    for n,m in (('tuft','#5c5f92'),('tuftd','#5c5f92'),('tuftw','#5c5f92'),('tuftc','#c8b0ae')): S[n]={'tex':'/tmp/wolf_%s.png'%n,'mul':m,'th':0.14}
    for n,b,s in (('dark','#1d2036','#14152a'),('eye','#ffc233','#e0921e'),('white','#fffaf0','#fffaf0'),('tongue','#b8505c','#7a3348'),('earin','#e6c3b4','#a8848a'),('cr_lit','#ffe49a','#e9b650'),('cr_mid','#efb142','#c97a34'),('cr_dark','#d2693f','#9c3a3c')): S[n]={'base':b,'shade':s,'th':0.02}
    return S
# ---------- 骨と動き（export.py が使う）
SC=1.05/340; NAME='wolf'; AOK=(3.0,46.); SZ={'side':(2000,1000)}
BONES=[('Root',None,(0,0,0)),('Hips','Root',(0,-215,295)),('Spine','Hips',(0,-140,282)),('Chest','Spine',(0,-40,275)),('Neck','Chest',(0,60,300)),('Head','Neck',(0,142,362)),('Jaw','Head',(0,170,350))]
LEG={}
for m,s in ((1,'L'),(-1,'R')):
    BONES+=[('F1'+s,'Chest',(m*45,30,240)),('F2'+s,'F1'+s,(m*50,20,186)),('F3'+s,'F2'+s,(m*52,30,52)),('H1'+s,'Hips',(m*42,-222,292)),('H2'+s,'H1'+s,(m*50,-226,212)),('H3'+s,'H2'+s,(m*67,-304,146)),('H4'+s,'H3'+s,(m*73,-306,42))]
    LEG['F'+s]=['F1'+s,'F2'+s,'F3'+s]; LEG['H'+s]=['H1'+s,'H2'+s,'H3'+s,'H4'+s]
_tl=[(0,-238,318),(0,-308,352),(0,-388,365),(0,-458,336),(0,-514,282)]; BONES+=[('T%d'%i,'Hips' if i==0 else 'T%d'%(i-1),q) for i,q in enumerate(_tl)]
SEG=[('Hips',(0,-245,298),(0,-190,292),44),('Spine',(0,-150,282),(0,-70,270),54),('Chest',(0,-30,268),(0,35,266),56),('Neck',(0,72,302),(0,125,345),46),('Head',(0,160,368),(0,245,345),30)]
for m,s in ((1,'L'),(-1,'R')): SEG+=[('F1'+s,(m*46,32,226),(m*49,24,196),24),('F2'+s,(m*50,24,170),(m*52,30,74),15),('F3'+s,(m*53,40,26),(m*54,80,14),18),('H1'+s,(m*44,-226,270),(m*50,-226,226),36),('H2'+s,(m*55,-240,192),(m*63,-288,158),18),('H3'+s,(m*68,-306,134),(m*73,-307,66),14),('H4'+s,(m*74,-300,24),(m*75,-262,14),18)]
def weight(p,bi):
    """毛は根元の骨ごと1つの塊で、体はなめらかに、尾は長さに沿って"""
    V=p.v; W=np.zeros((len(V),len(bi))); g=p.grp
    if g=='tail':
        q=np.array(_tl+[(0,-548,232)],float); y=np.stack([np.linalg.norm(V[:,1:]-c,axis=1) for c in path3(q,51)[:,1:]],1).argmin(1)/10.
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
    # 溜め：前を低く沈め、腰を残す → 飛びかかり：前脚を大きく伸ばし、顎を開く → 噛みつき：体重を前脚へ → 戻り
    cr=mk(8,root=(0,-40,-58),pitch=13,chest=6,neck=12,head=-24,FL=(34,0,0),FR=(4,0,0),HL=(-10,0,0),HR=(14,0,0),tail=[16,10,4,-2,-6])
    lp=mk(44,root=(0,64,6),pitch=-9,chest=-6,neck=6,head=2,FL=(176,104,4),FR=(120,58,10),HL=(-84,2,42),HR=(-64,0,36),tail=[-6,-4,2,6,8])
    ld=mk(46,root=(0,92,-46),pitch=9,chest=6,neck=16,head=-4,yaw=6,roll=-5,FL=(170,8,-6),FR=(112,0,0),HL=(-30,10,36),HR=(-6,0,20),tail=[8,2,-4,-8,-8])
    bt=mk(2,root=(0,92,-46),pitch=10,chest=6,neck=16,head=2,yaw=-8,roll=4,FL=(160,0,0),FR=(108,0,0),HL=(20,0,12),HR=(6,0,10),tail=[22,14,6,2,0])
    O['windup']=(0.42,[(0,rest()),(0.20,cr),(0.42,dict(cr,root=(0,-50,-68),pitch=15))])
    O['attack']=(0.62,[(0,cr),(0.10,lp),(0.17,ld),(0.23,bt),(0.38,dict(bt,root=(0,80,-46))),(0.62,rest())])
    hu=mk(16,root=(0,-26,-22),pitch=-7,chest=-8,neck=-20,head=24,yaw=16,roll=7,FL=(16,14,20),tail=[-10,6,8,6,4]); O['hurt']=(0.4,[(0,rest()),(0.07,hu),(0.2,dict(hu,root=(0,-22,-20))),(0.4,rest())])
    return O
