import sys, math, random
from PIL import Image
src, dst = sys.argv[1], sys.argv[2]
im = Image.open(src).convert('RGBA'); px = im.load()
C = 32
def shade(c, k):  # k in -2..2
    f = [0.70, 0.84, 1.0, 1.10, 1.20][k+2]
    r,g,b = c
    if k > 0:  # lighten toward warm yellow
        return (min(255,int(r*f+8*k)), min(255,int(g*f+4*k)), min(255,int(b*f)))
    return (int(r*f), int(g*f), int(b*(f+0.05)))
GRASS=(121,169,87); WATER=(62,132,154); DIRT=(189,150,94)
TAU=2*math.pi
def field(x,y,seed,amp):
    # periodic in 32
    v=0
    rnd=random.Random(seed)
    for _ in range(5):
        fx,fy=rnd.randint(1,3),rnd.randint(1,3); ph=rnd.random()*TAU; ph2=rnd.random()*TAU
        v+=math.sin(TAU*fx*x/C+ph)*math.sin(TAU*fy*y/C+ph2)*1.6
    return v/5*amp
def grass_tex(var):
    t=[[0]*C for _ in range(C)]
    for y in range(C):
        for x in range(C):
            v=field(x,y,1,1.0)
            t[y][x]= 1 if v>0.35 else 0
    rnd=random.Random(100+var)
    # blade tufts: interior only
    for _ in range(9):
        cx,cy=rnd.randint(3,28),rnd.randint(4,29)
        for dx,h in ((-1,2),(0,3),(1,2)):
            for k in range(h):
                t[cy-k][cx+dx]= 2 if k==h-1 else 1
        t[cy+1][cx]=-2; t[cy+1][cx-1]=-1; t[cy+1][cx+1]=-1
    for _ in range(14):
        x,y=rnd.randint(1,30),rnd.randint(1,30); t[y][x]=-2 if rnd.random()<.5 else 2
    return t
def dirt_tex(var):
    t=[[0]*C for _ in range(C)]
    for y in range(C):
        for x in range(C):
            v=field(x,y,7,1.0)
            t[y][x]= -1 if v<-0.45 else (1 if v>0.5 else 0)
    rnd=random.Random(300+var)
    for _ in range(5):  # pebbles
        x,y=rnd.randint(2,28),rnd.randint(2,28)
        t[y][x]=2; t[y][x+1]=1; t[y+1][x]=-1; t[y+1][x+1]=-2
    for _ in range(6):
        x,y=rnd.randint(1,30),rnd.randint(1,30); t[y][x]=-1
    return t
def water_tex(frame):
    t=[[0]*C for _ in range(C)]
    for y in range(C):
        for x in range(C):
            v=math.sin(TAU*2*y/C+math.sin(TAU*x/C)*1.2)
            t[y][x]= -1 if v<-0.85 else 0
    rnd=random.Random(500)
    for i in range(7):
        x,y=rnd.randint(0,31),rnd.randint(1,30)
        x=(x+frame*3)%C
        L=rnd.randint(3,6)
        for k in range(L):
            t[y][(x+k)%C]= 2 if 0<k<L-1 else 1
            t[(y+1)%C][(x+k)%C]=-1 if t[(y+1)%C][(x+k)%C]<=0 else t[(y+1)%C][(x+k)%C]
    return t
out = im.copy(); op = out.load()
for cy in range(im.height//C):
    for cx in range(im.width//C):
        var=cx+cy*8
        frame = 1 if cy in (10,11) else 0
        gt,dt,wt=grass_tex(var%6),dirt_tex(var%5),water_tex(frame)
        for y in range(C):
            for x in range(C):
                X,Y=cx*C+x,cy*C+y
                p=px[X,Y]
                if p[3]!=255: continue
                c=p[:3]
                if c==GRASS: op[X,Y]=shade(GRASS,gt[y][x])+(255,)
                elif c==DIRT: op[X,Y]=shade(DIRT,dt[y][x])+(255,)
                elif c==WATER: op[X,Y]=shade(WATER,wt[y][x])+(255,)
out.save(dst)
