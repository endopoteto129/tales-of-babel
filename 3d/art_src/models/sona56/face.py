# ソナの顔。座標は設定画02（頭部図）：x=本人の左+, z=あご先から上+
from facetex import P,smooth,S,WPX,HPX
from PIL import Image,ImageDraw
import numpy as np, faceshade as FS
FACES=[('open',0,0,'line'),('shut',0,0,'line'),('open',-2,4,'shout'),('squeeze',-1,4,'grit'),('happy',2,-1,'smile'),('open',1,0,'talk'),('wide',5,-1,'o'),('open',1,0,'smirk')]
INK='#1c1420'; SH='#dd9478'
SKIN='#fdd6ba'; RING='#0d3a48'; IR0=(20,96,116); IR1=(118,232,214); PUP='#0a2834'; GL='#c8fff2'; BROW='#5d4c50'
def sheet(path,w=800,h=1280):
    im=Image.new('RGB',(w*4,h*2))
    for i,f in enumerate(FACES): im.paste(draw(None,*f).resize((w,h),Image.LANCZOS),((i%4)*w,(i//4)*h))
    for i in range(8): b=((i%4)*w,(i//4)*h,(i%4+1)*w,(i//4+1)*h); im.paste(FS.on(im.crop(b)),b[:2])   # 前髪の影
    im.save(path)
EYE=None; BLUSH=None; NOSE=None; LINE=1.0   # 頬の赤み（色）、鼻の点（色）、口の線の太さ
def draw(path,mode='open',bup=0,btilt=0,mouth='line'):
    im=Image.new('RGB',(WPX,HPX),SKIN)
    def eye(mir):   # 画面左の目（本人の右目）を描いて、反対側は左右反転
        lay=Image.new('RGBA',im.size,(0,0,0,0)); d=ImageDraw.Draw(lay)
        L=lambda pts,w,c=INK: d.line(P(smooth(pts)),fill=c,width=int(w*S),joint='curve')
        G=lambda a,b,c=INK: d.polygon(P(smooth(a)+smooth(b)),fill=c)
        if mode in('open','wide'):
            white=smooth([(-61,90),(-54,99),(-42,102),(-28,99),(-19,90)])+smooth([(-19,90),(-23,80),(-32,75.5),(-45,75.5),(-56,80),(-61,90)])
            m=Image.new('L',im.size,0); ImageDraw.Draw(m).polygon(P(white),fill=255); e=Image.new('RGBA',im.size,'#fffdfb'); ed=ImageDraw.Draw(e)
            ed.polygon(P([(-66,104),(-14,104),(-16,93),(-40,96),(-64,91)]),fill='#cdbcc8')
            cx,cz=-39,89; rx,rz=(11.6,13.6) if mode=='open' else (10.2,12)
            el=lambda x,z,a,b,c: ed.ellipse([(x-a+100)*S,(260-z-b)*S,(x+a+100)*S,(260-z+b)*S],fill=c)
            el(cx,cz,rx+0.8,rz+0.8,RING); N=70
            for i in range(N):   # 上が深い青緑、下が明るい青緑
                t=(i/N)**1.25; c=tuple(int(a+(b-a)*t) for a,b in zip(IR0,IR1)); z0=cz+rz-2*rz*t; q=rx*np.sqrt(max(0,1-((z0-cz)/rz)**2)); ed.rectangle([(cx-q+100)*S,(260-z0)*S,(cx+q+100)*S,(260-z0+2*rz/N)*S+1],fill=c)
            el(cx,cz+1.2,4.6,6.4,PUP); k=-1 if not mir else 1; el(cx+(-2.5 if not mir else 2.5),cz+6.4,2.7,3.2,'#ffffff'); el(cx+3.5*k*-1,cz-7,2.8,1.9,GL)
            lid=Image.new('L',im.size,0); ImageDraw.Draw(lid).polygon(P([(-66,106),(-14,106),(-16,94.5),(-28,97.5),(-40,98),(-52,96.5),(-64,90)]),fill=90); e=Image.composite(Image.new('RGBA',im.size,'#1a2140'),e,lid); ed=ImageDraw.Draw(e); el(cx+(-2.5 if not mir else 2.5),cz+6.4,2.7,3.2,'#ffffff')
            lay.paste(e,(0,0),m); d=ImageDraw.Draw(lay)
            G([(-66,91),(-59,101),(-50,105.5),(-38,106),(-26,102),(-16,90)],[(-16,90),(-27,98.2),(-39,101),(-50,99.5),(-57,94),(-58,86),(-66,91)])
            [d.polygon(P(t),fill=INK) for t in ([(-56,102.5),(-65,104.5),(-61,98.5)],[(-61,99),(-69,98.5),(-64,93.5)])]   # 目尻のまつげ
            L([(-56,81),(-48,76),(-40,74.5)],0.9,'#8a4a44'); L([(-62,108),(-52,112),(-40,112.5),(-24,107)],0.9,'#a5614f')
        elif mode=='shut': G([(-65,88),(-54,79),(-40,75.5),(-26,78),(-17,85)],[(-17,85),(-27,75.5),(-40,72),(-55,75),(-65,88)]); G([(-57,80),(-64,78),(-70,80)],[(-70,80),(-63,75),(-54,76),(-57,80)])
        elif mode=='happy': G([(-65,80),(-54,93),(-40,97.5),(-27,93),(-17,81)],[(-17,81),(-28,89.5),(-40,93.5),(-53,88.5),(-65,80)])
        else: G([(-62,99),(-44,91),(-20,87)],[(-20,87),(-42,79),(-60,76)]); G([(-60,76),(-42,83),(-28,87)],[(-28,87),(-46,95),(-62,99),(-60,76)],SKIN)
        br=lambda pts:[(x,z+bup-btilt*np.clip(1-(abs(x)-18)/44,0,1)*1.6) for x,z in pts]
        d.polygon(P(br(smooth([(-74,112),(-60,119.5),(-46,122),(-32,120),(-20,115.5)])+smooth([(-20,115.5),(-32,117.6),(-46,119.3),(-60,117),(-74,112)]))),fill=BROW)
        if EYE:   # 目を大きくする：(横倍率, 縦倍率, 横ずれ, 縦ずれ)
            sx,sz,dx,dz=EYE; ox,oy=(-39+100)*S,(260-88)*S; lay=lay.transform(lay.size,Image.AFFINE,(1/sx,0,ox-(ox+dx*S)/sx,0,1/sz,oy-(oy-dz*S)/sz),Image.BICUBIC)
        if mir: lay=lay.transpose(Image.FLIP_LEFT_RIGHT)
        im.paste(lay,(0,0),lay)
    eye(False); eye(True); d=ImageDraw.Draw(im)
    if BLUSH:
        for m_ in (1,-1): [d.line(P([(m_*(47+5*i)+1.2,61.5),(m_*(47+5*i)-1.2,56)]),fill=BLUSH,width=int(.9*S)) for i in range(3)]
    if NOSE: d.polygon(P([(-1.1,62),(1,63),(1.3,58.6),(-.6,58)]),fill=NOSE)
    else: d.polygon(P([(-2.2,60),(-0.6,60),(-0.4,53),(-2,54)]),fill='#b86a55')
    L=lambda pts,w=1.0: d.line(P(smooth(pts)),fill='#6b2f30',width=int(w*LINE*S),joint='curve')
    def hole(up,lo,tongue=None,teeth=None):
        q=smooth(up)+smooth(lo); d.polygon(P(q),fill='#6e2430')
        if teeth: d.polygon(P(smooth(teeth)),fill='#fff6ee')
        if tongue: d.polygon(P(smooth(tongue)),fill='#d9646c')
        d.line(P(q),fill='#6b2f30',width=int(0.8*S),joint='curve')
    if mouth=='soft': L([(-13,37.5),(-6,34.2),(0,33.4),(6,34.2),(13,37.5)])
    elif mouth=='flat': L([(-13,33.2),(-6,34.6),(0,34.8),(6,34.6),(13,33.4)])
    elif mouth=='line': L([(-15,35),(-8,32.8),(0,32),(8,32.8),(15,35.5)])
    elif mouth=='smirk': L([(-13,33),(-4,31.8),(6,33),(16,38)])
    elif mouth=='smile': hole([(-15,37),(-6,34.5),(6,34.5),(15,37)],[(15,37),(9,26),(0,22.5),(-9,26),(-15,37)],tongue=[(-8,25.5),(0,29),(8,25.5),(0,22.8),(-8,25.5)])
    elif mouth=='talk': hole([(-9,35),(0,36),(9,35)],[(9,35),(6,27.5),(0,25.5),(-6,27.5),(-9,35)],tongue=[(-5,28),(0,30),(5,28),(0,26),(-5,28)])
    elif mouth=='o': hole([(-6,34),(0,36),(6,34)],[(6,34),(5,27),(0,24.5),(-5,27),(-6,34)])
    elif mouth=='shout': hole([(-14,36),(0,39),(14,36)],[(14,36),(10,24),(0,19),(-10,24),(-14,36)],tongue=[(-8,22.5),(0,27),(8,22.5),(0,19.4),(-8,22.5)],teeth=[(-11,36),(0,38.2),(11,36),(9,33.6),(0,35),(-9,33.6),(-11,36)])
    else: hole([(-13,33),(0,37),(13,33)],[(13,33),(8,28),(0,28.6),(-8,28),(-13,33)],teeth=[(-11,33),(0,36),(11,33),(7,29.2),(0,29.8),(-7,29.2),(-11,33)])
    im=im.resize((1000,1600),Image.LANCZOS)
    if path: im.save(path)
    return im
