# 顔の絵：正面図の座標（x, z）で描いて正面から投影する
from PIL import Image, ImageDraw
import numpy as np
S=8; WPX,HPX=200*S,320*S
def P(pts): return [((x+100)*S,(260-z)*S) for x,z in pts]
def bez(p,n=24):
    p=[np.array(q,float) for q in p]; o=[]
    for i in range(n+1):
        t=i/n; q=p
        while len(q)>1: q=[q[j]*(1-t)+q[j+1]*t for j in range(len(q)-1)]
        o.append(tuple(q[0]))
    return o
def zf(X,Y): return ((95+X/6)-200, 549-(380+Y/6))   # 6倍に拡大した正面顔の座標から
def Z(l): return [zf(*q) for q in l]
def smooth(l,n=10):
    # Catmull-Rom
    l=[np.array(q,float) for q in l]; l=[2*l[0]-l[1]]+l+[2*l[-1]-l[-2]]; o=[]
    for i in range(1,len(l)-2):
        a,b,c,d=l[i-1:i+3]
        for k in range(n):
            t=k/n; o.append(tuple(0.5*(2*b+(c-a)*t+(2*a-5*b+4*c-d)*t*t+(3*b-a-3*c+d)*t**3)))
    o.append(tuple(l[-2])); return o
# 表情：(目, 眉の上げ下げ, 眉の傾き, 口)
FACES=[('open',0,0,'line'),('shut',0,0,'line'),('open',-1.5,1.5,'shout'),('squeeze',-1,1,'grit'),('happy',3,-2,'smile'),('open',1,-1,'talk'),('wide',6,-2,'o'),('open',0,0,'smirk')]
def sheet(path,w=800,h=1280):
    im=Image.new('RGB',(w*4,h*2))
    for i,f in enumerate(FACES): im.paste(draw(None,*f).resize((w,h),Image.LANCZOS),((i%4)*w,(i//4)*h))
    import faceshade as FS
    for i in range(8): b=((i%4)*w,(i//4)*h,(i%4+1)*w,(i//4+1)*h); im.paste(FS.on(im.crop(b)),b[:2])   # 前髪の影
    im.save(path)
def draw(path,mode='open',bup=0,btilt=0,mouth='line'):
    im=Image.new('RGB',(WPX,HPX),'#fbd0ac'); 
    INK='#17121c'; SH='#d98f74'
    def eye(mir):
        nonlocal im
        lay=Image.new('RGBA',im.size,(0,0,0,0)); d=ImageDraw.Draw(lay)
        # 左画面側の目（本人の右目）を基準に
        white=smooth(Z([(272,378),(300,430),(325,466),(370,478),(430,476),(470,462),(503,440)]))+smooth(Z([(503,440),(470,400),(420,378),(340,368),(272,378)]))
        m=Image.new('L',im.size,0); ImageDraw.Draw(m).polygon(P(white),fill=255)
        e=Image.new('RGBA',im.size,'#ffffff'); ed=ImageDraw.Draw(e)
        ed.polygon(P(Z([(240,340),(540,340),(520,408),(400,398),(270,404)])),fill='#c9bfc6')   # まぶたの影
        cx,cz=zf(396,414); rx,rz=8.4,9.8
        def el(x,z,a,b,c): ed.ellipse([(x-a+100)*S,(260-z-b)*S,(x+a+100)*S,(260-z+b)*S],fill=c)
        el(cx,cz,rx+0.9,rz+0.9,'#2a0a10'); 
        N=60
        for i in range(N):   # 上が暗い赤、下が橙のグラデ
            t=(i/N)**.8; c=tuple(int(a+(b-a)*t) for a,b in zip((160,18,16),(246,92,48)))
            z0=cz+rz-2*rz*t; 
            h=2*rz/N; half=rx*np.sqrt(max(0,1-((z0-cz)/rz)**2)); ed.rectangle([(cx-half+100)*S,(260-z0)*S,(cx+half+100)*S,(260-z0+h)*S+1],fill=c)
        el(cx,cz+1.6,3.6,4.3,'#2a060c')
        el(cx+(-3.4 if mir else 3.4),cz+4.2,1.7,2.0,'#fff4e6'); el(cx-3,cz-5.2,2.4,1.5,'#ff7a5a')
        if mode in ('open','wide'): lay.paste(e,(0,0),m)
        d=ImageDraw.Draw(lay)
        # 上まつげ：太い帯、目尻の跳ね、目頭へ細る
        up=smooth(Z([(228,356),(290,350),(370,350),(440,364),(500,394),(538,424)]))
        lo=smooth(Z([(538,424),(520,434),(500,424),(460,394),(400,376),(330,370),(282,378),(292,414),(306,448),(276,414),(252,378),(228,356)]))
        if mode in ('open','wide'): d.polygon(P(up+lo),fill=INK)
        elif mode=='shut':
            d.polygon(P(smooth(Z([(236,424),(300,452),(380,470),(460,470),(540,446)]))+smooth(Z([(540,446),(465,484),(380,486),(300,468),(236,424)]))),fill=INK)
        elif mode=='happy':
            d.polygon(P(smooth(Z([(236,452),(300,404),(390,386),(470,402),(536,446)]))+smooth(Z([(536,446),(468,422),(390,408),(306,424),(236,452)]))),fill=INK)
        else:
            d.polygon(P(smooth(Z([(250,384),(340,416),(440,438),(546,440)]))+smooth(Z([(546,440),(430,470),(320,478),(256,470),(350,456),(420,446),(330,422),(250,384)]))),fill=INK)
        if mode in ('open','wide'): d.line(P(smooth(Z([(318,464),(360,478),(420,478),(470,464)]))),fill='#4a2a30',width=int(0.8*S),joint='curve')
        if mode in ('open','wide'): d.line(P(smooth(Z([(290,338),(350,334),(420,344),(480,368)]))),fill=SH,width=int(0.9*S),joint='curve')   # 二重
        # 眉
        brow=smooth(Z([(214,268),(290,280),(380,308),(470,346),(530,376),(550,396)]))+smooth(Z([(550,396),(538,414),(470,402),(380,366),(300,328),(214,268)]))
        brow=[(x,z+bup-btilt*np.clip(1-(abs(x)-14)/36,0,1)*1.6) for x,z in brow]
        d.polygon(P(brow),fill=INK)
        if mir: lay=lay.transpose(Image.FLIP_LEFT_RIGHT)
        im.paste(lay,(0,0),lay)
    eye(False); eye(True)
    d=ImageDraw.Draw(im)
    d.polygon(P(smooth([(-3.5,84),(-5,74),(-10,63),(-8,57),(-1.5,52)])+[(-2.6,64),(-3.5,84)]),fill='#e0a07e'); d.line(P([(-3.2,82),(-2.6,66),(-1.6,52)]),fill='#7a3a30',width=int(1.1*S),joint='curve')   # 鼻筋の線と、片側の影
    q=lambda l,**k: d.line(P(smooth(Z(l))),fill='#5a2c2c',width=int(k.get('w',1.0)*S),joint='curve')
    def hole(up,lo,tongue=None,teeth=None):
        poly=smooth(Z(up))+smooth(Z(lo)); d.polygon(P(poly),fill='#5c1c26')
        if teeth: d.polygon(P(smooth(Z(teeth))),fill='#fff6ee')
        if tongue: d.polygon(P(smooth(Z(tongue))),fill='#c8505a')
        d.line(P(poly),fill='#5a2c2c',width=int(0.9*S),joint='curve')
    if mouth=='line': q([(556,820),(600,808),(644,805),(690,808),(730,821)])
    elif mouth=='smirk': q([(566,816),(620,816),(680,808),(736,790)])
    elif mouth=='smile': hole([(560,792),(600,800),(645,803),(690,800),(730,792)],[(730,792),(700,836),(645,850),(590,836),(560,792)],teeth=[(580,800),(645,808),(710,800),(700,814),(645,820),(590,814),(580,800)])
    elif mouth=='talk': hole([(590,802),(645,797),(700,802)],[(700,802),(684,836),(645,846),(606,836),(590,802)],tongue=[(612,838),(645,826),(678,838),(645,846),(612,838)])
    elif mouth=='o': hole([(612,806),(645,796),(678,806)],[(678,806),(680,838),(645,852),(610,838),(612,806)])
    elif mouth=='shout': hole([(560,800),(645,786),(730,800)],[(730,800),(716,860),(645,884),(574,860),(560,800)],tongue=[(598,866),(645,846),(692,866),(645,884),(598,866)],teeth=[(572,802),(645,792),(718,802),(706,814),(645,810),(584,814),(572,802)])
    elif mouth=='grit': hole([(566,812),(645,794),(724,812)],[(724,812),(700,842),(645,838),(590,842),(566,812)],teeth=[(576,813),(645,799),(714,813),(696,836),(645,832),(594,836),(576,813)])
    im=im.resize((1000,1600),Image.LANCZOS)
    if path: im.save(path)
    return im
if __name__=='__main__': sheet('/tmp/faces.png')
