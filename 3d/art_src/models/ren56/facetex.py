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
def draw(path):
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
        cx,cz=zf(396,414); rx,rz=9.0,10.2
        def el(x,z,a,b,c): ed.ellipse([(x-a+100)*S,(260-z-b)*S,(x+a+100)*S,(260-z+b)*S],fill=c)
        el(cx,cz,rx+0.9,rz+0.9,'#2a0a10'); 
        N=60
        for i in range(N):   # 上が暗い赤、下が橙のグラデ
            t=i/N; c=tuple(int(a+(b-a)*t) for a,b in zip((150,14,22),(255,104,48)))
            z0=cz+rz-2*rz*t; 
            h=2*rz/N; half=rx*np.sqrt(max(0,1-((z0-cz)/rz)**2)); ed.rectangle([(cx-half+100)*S,(260-z0)*S,(cx+half+100)*S,(260-z0+h)*S+1],fill=c)
        el(cx,cz+1.6,3.6,4.3,'#2a060c')
        el(cx+(-3.4 if mir else 3.4),cz+4.2,2.2,2.5,'#fff4e6'); el(cx-3,cz-5.2,2.6,1.7,'#ff9a5c')
        lay.paste(e,(0,0),m); d=ImageDraw.Draw(lay)
        # 上まつげ：太い帯、目尻の跳ね、目頭へ細る
        up=smooth(Z([(228,356),(290,350),(370,350),(440,364),(500,392),(545,418)]))
        lo=smooth(Z([(545,418),(524,440),(500,424),(460,394),(400,376),(330,370),(282,378),(292,414),(306,448),(276,414),(252,378),(228,356)]))
        d.polygon(P(up+lo),fill=INK)
        d.line(P(smooth(Z([(318,464),(360,478),(420,478),(470,464)]))),fill='#4a2a30',width=int(0.8*S),joint='curve')
        d.line(P(smooth(Z([(290,338),(350,334),(420,344),(480,368)]))),fill=SH,width=int(0.9*S),joint='curve')   # 二重
        # 眉
        brow=smooth(Z([(214,268),(290,280),(380,308),(470,346),(538,378)]))+smooth(Z([(545,412),(470,384),(380,344),(300,308),(214,268)]))
        d.polygon(P(brow),fill=INK)
        if mir: lay=lay.transpose(Image.FLIP_LEFT_RIGHT)
        im.paste(lay,(0,0),lay)
    eye(False); eye(True)
    d=ImageDraw.Draw(im)
    d.polygon(P(smooth(Z([(612,560),(590,600),(574,630),(600,672),(628,700)]))+smooth(Z([(628,700),(624,650),(620,600),(612,560)]))),fill=SH)
    d.polygon(P(Z([(620,650),(627,650),(636,710),(630,712)])),fill=INK)
    mo=smooth(Z([(556,820),(600,808),(644,805),(690,808),(730,821)])); d.line(P(mo),fill='#5a2c2c',width=int(1.0*S),joint='curve')
    im=im.resize((1000,1600),Image.LANCZOS); im.save(path)
if __name__=='__main__': draw('/tmp/face.png')
