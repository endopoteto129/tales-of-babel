from PIL import Image, ImageDraw, ImageFilter
import sys
S=4; W=512*S
def P(x,y): return (x*S,y*S)
img=Image.new("RGBA",(W,W),(0,0,0,0)); d=ImageDraw.Draw(img)
eye=tuple(int(c*255) for c in (0.62,0.14,0.16))
dark=(38,24,32,255); line=(70,40,45,255)
def half(cx, sgn):
    # sgn=+1 : outer corner to the right (image), -1 to the left
    def X(dx): return cx+dx*sgn
    cy=243
    # sclera
    d.polygon([P(X(-40),cy-6),P(X(-20),cy-22),P(X(15),cy-26),P(X(42),cy-20),P(X(46),cy+8),P(X(20),cy+20),P(X(-18),cy+18),P(X(-38),cy+6)],fill=(255,252,250,255))
    # iris (tall ellipse), clipped by lids roughly
    ix=X(2); 
    d.ellipse([P(ix-21,cy-28),P(ix+21,cy+22)],fill=eye+(255,))
    d.ellipse([P(ix-21,cy-28),P(ix+21,cy-4)],fill=tuple(int(c*0.55) for c in eye)+(255,))
    d.ellipse([P(ix-11,cy-14),P(ix+11,cy+10)],fill=(40,10,16,255))
    d.ellipse([P(ix-15,cy+2),P(ix+15,cy+20)],fill=tuple(min(255,int(c*1.35+30)) for c in eye)+(255,))
    d.ellipse([P(ix-12,cy-16),P(ix,cy-4)],fill=(255,255,255,255))
    d.ellipse([P(ix+7,cy+6),P(ix+13,cy+12)],fill=(255,255,255,230))
    # upper lash (thick, slanted up to outer corner, flick)
    d.polygon([P(X(-44),cy-2),P(X(-30),cy-22),P(X(0),cy-32),P(X(34),cy-30),P(X(58),cy-20),P(X(52),cy-12),P(X(40),cy-18),P(X(10),cy-22),P(X(-22),cy-16),P(X(-38),cy-2)],fill=dark)
    # cut sclera above lash (erase region above lash)
    d.polygon([P(X(-50),cy-2),P(X(-34),cy-26),P(X(0),cy-40),P(X(40),cy-40),P(X(70),cy-22),P(X(70),cy-60),P(X(-50),cy-60)],fill=(0,0,0,0))
    d.polygon([P(X(-44),cy-2),P(X(-30),cy-22),P(X(0),cy-32),P(X(34),cy-30),P(X(58),cy-20),P(X(52),cy-12),P(X(40),cy-18),P(X(10),cy-22),P(X(-22),cy-16),P(X(-38),cy-2)],fill=dark)
    # erase below lower lid
    d.polygon([P(X(-40),cy+6),P(X(-18),cy+18),P(X(20),cy+20),P(X(46),cy+8),P(X(60),cy+8),P(X(60),cy+50),P(X(-50),cy+50),P(X(-50),cy+6)],fill=(0,0,0,0))
    # lower lid line (outer part)
    d.line([P(X(4),cy+20),P(X(24),cy+19),P(X(44),cy+8)],fill=line,width=3*S)
    # brow: sharp, lower toward inner
    d.polygon([P(X(-44),cy-44),P(X(0),cy-58),P(X(48),cy-60),P(X(46),cy-54),P(X(2),cy-50),P(X(-42),cy-38)],fill=dark)
half(159,-1); half(353,1)
E=1.4
big=Image.new("RGBA",(W,W),(0,0,0,0))
for cx in (159,353):
    box=(int((cx-75)*S),int((243-75)*S),int((cx+75)*S),int((243+60)*S))
    part=img.crop(box); part=part.resize((int(part.width*E),int(part.height*E)),Image.LANCZOS)
    ncx = cx + (8 if cx>256 else -8)
    big.alpha_composite(part,(int((ncx-75*E)*S),int((250-75*E)*S)))
img=big; d=ImageDraw.Draw(img)
# nose & mouth
d.line([P(258,300),P(252,318),P(258,320)],fill=(150,90,80,200),width=2*S)
d.line([P(236,362),P(256,365),P(276,361)],fill=(110,50,50,255),width=3*S)
img=img.resize((512,512),Image.LANCZOS)
img.save(sys.argv[1])
