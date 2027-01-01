# ライガの髪。束の作り方は ren2/hair.py と同じ。束の中心線は、全身の正面と横の設定画の画素で書き、2枚から立体の位置を求める
# 単位は頭（あご先 z=0、x=本人の左、y=前）。見る向きで形は変えない
import os,sys,numpy as np,importlib.util as _u; from PIL import Image
_h=os.path.dirname(os.path.abspath(__file__)); _s=_u.spec_from_file_location('hair_core',_h+'/../ren2/hair.py'); H=_u.module_from_spec(_s); _s.loader.exec_module(H); H.A.clear()
PI=H.PI; Z=[z if z<110 else 110+(z-110)*.828 for z in (-20,-5,20,40,60,80,100,120,140,160,180,200,212,221,226)]; TOP=206.   # 頭のてっぺんの丸みは、横とにやりの絵の低さ。正面の高さは、はねる束で出す

def _prof(v): f=PI(Z,v); return lambda z:f(np.clip(z,-20,TOP))
H.HW=_prof([38,42,52,66,77,84,89,93,95,94,89,78,62,40,3]); H.HF=_prof([90,90,90,90,90,90,92,96,100,101,99,88,68,42,3]); H.HB=_prof([38,42,50,58,66,72,77,81,82,81,75,62,46,27,3]); H.WHORL=np.array([22.,14.,216.]); H.C0=np.array([0.,2.,130.])
H.LIM=([0,20,34,50,62,80,92,100,110,122,135,180],[160,160,158,146,134,126,120,84,40,26,18,10])
L,F=H.L,H.F
# ---- 画素から位置へ
QF=np.load(_h+'/face_fit.npz')['q_front']; QS=np.array([-88.,3.,3.,1/2.1,0,0])
def _m(q): import lay; rt,up=lay.basis(q[0],q[1]); c,k=np.cos(np.radians(q[2])),np.sin(np.radians(q[2])); return q[3]*np.stack([c*rt+k*up,k*rt-c*up])
MF,MS=_m(QF),_m(QS); QS[4:]=np.array([656.,139.])-MS@np.array([0,86.,0])
def px(f=None,s=None,y=None,x=None):
    """正面の画素 f と横の画素 s（なければ前後の位置 y）から、点 (x,y,z) を求める"""
    A=[];b=[]
    if f is not None: A+=list(MF); b+=list(np.array(f,float)-QF[4:6])
    if s is not None: A+=list(MS); b+=list(np.array(s,float)-QS[4:6])
    if y is not None: A.append(np.array([0,1.,0])); b.append(y)
    if x is not None: A.append(np.array([1.,0,0])); b.append(x)
    q=np.linalg.lstsq(np.array(A),np.array(b),rcond=None)[0]
    if f is not None and s is None: q[2]=min(q[2],215+(q[2]-215)*.90)   # 正面の絵は頭が横の絵より約1割高い。頭頂のはねは、正面、後ろ、叫び、照れの4枚に近い高さにする
    if f is not None and s is not None: q[2]=min(q[2],215+(q[2]-215)*.84)
    return q
def out(p,gap=1.5):
    """頭の中へ入った点を、前（後ろ）へ押し出す。正面から見た位置は変えない"""
    x,y,z=p; W=float(H.HW(z))+gap; 
    if abs(x)>=W or z>TOP-3: return p
    Y=float(H.HF(z) if y>-5 else H.HB(z))+gap; h=Y*(1-(abs(x)/W)**(1.75 if y>-5 else H.EX))**(1/(1.75 if y>-5 else H.EX)); return np.array([x,max(y,h) if y>-5 else min(y,-h),z])
def side(p,gap=4.):
    """頭の中へ入った点を、真横へ押し出す"""
    x,y,z=p; Y=float(H.HF(z) if y>0 else H.HB(z)); t=min(abs(y)/Y,.97); return np.array([np.sign(x)*max(abs(x),float(H.HW(z))*(1-t**H.EX)**(1/H.EX)+gap),y,z])
FR=np.load(__file__.rsplit('/',1)[0]+'/front.npy') if '/' in __file__ else np.load('front.npy')   # 顔の前面の位置（左右 -72〜72、高さ 50〜200、2刻み）
def hug(p,gap=6.):
    """前髪を額と頬に沿わせる（横や斜めから見て、髪と顔の間に背景が見えない）"""
    x,y,z=p; i=int(np.clip(round((z-50)/2),0,75)); j=int(np.clip(round((x+72)/2),0,72)); t=np.clip((172-z)/22,0,1); Y=float(FR[i,j])+gap+5+11*float(np.clip((x-8)/8,0,1)*np.clip((54-x)/12,0,1)); return np.array([x,y+(min(y,Y)-y)*t,z])
def up(p,gap=2.):
    """頭の中へ入った点を、真上へ押し出す"""
    p=p.copy()
    while p[2]<TOP:
        r=np.hypot(*p[:2])
        if r>H.hull(p[:2]/max(r,1e-6),p[2])+gap: break
        p[2]+=1
    return p
def S(f,w,s=None,y=None,x=None,l=0.,col=0,h=.4,nm='temple',n=34,push=out):
    """設定画の束 1本。f=正面の中心線、s=横の中心線、y=前後、x=左右、w=幅（画素）"""
    k=len(w); p=np.array([px(f[i] if f else None,s[i] if s else None,y[i] if y else None,x[i] if x else None) for i in range(k)]); p=np.array([push(q) for q in p])
    if y is not None and p[0,2]>160: g=H.surf(p[0]-H.C0); g=g-4*(g-H.C0)/np.linalg.norm(g-H.C0)-p[0]; p[0]+=g; p[1]+=g*.4   # 根元は頭の面に埋める（束の切り口を見せない）
    H.add('temple',p,np.maximum(np.array(w,float)*2.15,.8),l,col,h,n=n,sm=None); return p
# ---- えり足と後ろの下の段（濃い色）
for x,y,z,a,w,b in ((6,-64,6,180,66,5),(-26,-58,-6,208,56,-8),(34,-58,2,148,56,9),(-48,-34,10,236,46,-6),(50,-34,16,126,46,6),(-52,-14,20,254,36,0),(52,-14,20,106,36,0)): L((a,62),(x,y,z),w,-9,1,start=(a,126),h=.3,n=20,bow=b,dip=4)
# ---- 横と後ろの房。分け目（前）かつむじ（後ろ）から頭の面に沿って流れ、先だけ離れて上へはねる。
# 下の段から順に、上の段ほど外側へ重ねる（房どうしが突き抜けない）。毛先の位置は、正面、横、後ろの設定画の輪郭から取る
PART=np.array([4.,80.,196.]); CROWN=np.array([38.,-44.,206.])
def R(tip,w,lay,col=0,src='c',bow=0.,flick=9.,leave=.62,h=.36,n=40):
    t3=np.array(tip,float); s=(PART if src=='f' else CROWN if src=='c' else np.array([np.sign(t3[0])*50,26.,214.]))-H.C0; a=s/np.linalg.norm(s); az=np.hypot(*t3[:2]); d=t3[:2]/az; z=min(t3[2]-flick,TOP-14); b=np.array([*(d*H.hull(d,z)),z])-H.C0; b/=np.linalg.norm(b)
    q=np.arccos(np.clip(a@b,-1,1)); c=np.cross(a,b); c/=max(np.linalg.norm(c),1e-6); P=[]; E=H.surf(b); out=t3-E
    for t in np.linspace(0,1,8):
        k=(a*np.sin((1-t)*q)+b*np.sin(t*q))/np.sin(q)+c*np.tan(np.radians(bow))*np.sin(np.pi*t); p=H.surf(k); r=p-H.C0; r/=np.linalg.norm(r); P.append(p+r*lay*min(t/.25,1))
    P=np.array(P); i=5; e=P[i]; T=P[i]-P[i-1]; T/=np.linalg.norm(T); D=np.linalg.norm(t3-e); m=e+T*D*.62-np.array([0,0,.06*D])   # 面を離れてからは、なめらかな弧で毛先へ
    arc=[(1-u)**2*e+2*u*(1-u)*m+u*u*t3 for u in (.25,.5,.75,1)]; P=np.vstack([P[:i+1],arc]); u=np.r_[0,np.cumsum(np.linalg.norm(np.diff(P,axis=0),axis=1))]; u/=u[-1]
    H.add('temple',P,np.maximum(w*np.interp(u,[0,.25,.5,.68,.85,1],[.12,.66 if src=='c' else .85,1,.82,.45,0]),.8),0,col,h,n=n,sm=None)
fp=lambda f,y:px(f,y=y); sp=lambda s,x:px(None,s,x=x)
# えり足の横
for t,w in (((-97,-68,30),46),((97,-68,30),46),((-46,-84,26),46),((46,-84,26),46),((0,-90,22),46)): R(t,w,1,1,flick=0)
# 後ろ。後ろ姿の設定画(03_raiga.png)の房を1本ずつ、画素でなぞる。つむじ(959,49)から流れ、先だけ離れる
def K(p,w,l,col=0,off=0.,n=44):
    from scipy.interpolate import splprep,splev
    t,_=splprep(np.array(p,float).T,s=0,k=3); c=np.array(splev(np.linspace(0,1,12),t)).T; W=np.interp(np.linspace(0,1,12),np.linspace(0,1,len(w)),w); P=[]
    for i,(a,b) in enumerate(c):
        x=-(a-980)*2.1; z=(139-b)*2.1; zz=min(z,TOP-7); m=float(H.HW(zz)); r=min(abs(x)/m,.93); P.append([x,-float(H.HB(zz))*(1-r**H.EX)**(1/H.EX)-off*(i/11)**2,z])
    P=np.array(P); q=P[:,1].copy()
    for _ in range(3): q[1:-1]=(q[:-2]+2*q[1:-1]+q[2:])/4
    P[:,1]=q; H.add('temple',P,np.maximum(W*2.1,.8),l,col,.36,n=n,sm=None)
for p,w,l,c,o in (
  ([(968,54),(993,74),(1014,92),(1023,104),(1028,116)],(4,15,17,10,.3),3,0,4),
  ([(955,54),(946,74),(940,90),(934,102),(931,115)],(4,14,16,10,.3),4,0,4),
  ([(966,52),(986,68),(1003,79),(1012,91),(1011,103)],(4,16,19,13,.3),6,0,8),
  ([(958,51),(952,62),(949,78),(952,92),(957,107)],(4,14,18,12,.3),8,0,8),
  ([(960,52),(958,67),(962,82),(972,96),(980,111)],(4,14,19,13,.3),10,0,10),
  ([(962,52),(972,66),(986,78),(998,91),(999,108)],(4,18,23,16,.3),9,2,10),
  ([(961,51),(965,64),(975,76),(987,83),(998,84)],(4,15,18,10,.3),15,0,12),
  ): K(p,w,l,c,o)
# 後ろの左右へはねる房。毛先は後ろ姿の輪郭の位置で、横から見ても面に沿う
for t,w,l,c,k,b in (((-126,-84,80),60,20,0,8,8),((-134,-70,120),62,18,0,12,6),((114,-90,90),54,13,0,8,-8),((132,-66,116),60,16,0,12,-6),((-92,-110,118),58,15,0,10,8),((118,-88,150),52,15,0,14,-6),((-122,-88,164),66,19,2,14,6)): R(t,w,l,c,flick=k,bow=b)
# 本人の右。左と同じ作りで、毛先は正面と横の設定画の輪郭から取る
for t,w,l,c,k in (((-98,-90,100),48,5,0,2),(fp((232.5,117.5),-62),44,7,0,3),(sp((549,98.5),-88),54,9,0,20),(fp((214,101.5),-20),52,11,0,14),(sp((542.5,72.5),-90),56,13,0,28),(fp((203,76.5),-34),40,15,0,22),(sp((558,42),-88),56,16,0,24)): R(t,w,l,c,'f',flick=k,bow=(46. if t[2]<100 else 20.) if t[2]<150 else 0.)
#R((-74,-104,228),34,8,0,'c',flick=20,bow=-4)   # つむじから後ろ上へはねる房
# 正面の房のあいだをうめる、少し前へ出た房。叫びと照れの絵の左側の段
for t,w,l,k in (((-142,16,148),38,8,10),((-126,24,96),34,6,8),(fp((211,54),-34),50,16,8)): R(t,w,l,0,'f',flick=k)
# 頭頂の後ろの段。叫びと照れの絵のように、高い房のすき間から重なって見える
S([(293,54),(280,44),(267,38),(254,37),(243,41)],(8,18,18,11,.3),y=[70,32,-8,-44,-74],l=5,col=3,push=up)
S([(299,52),(300,41),(296,32),(287,26),(276,25)],(8,16,16,10,.3),y=[62,22,-18,-52,-80],l=5,col=3,push=up)
S([(304,52),(312,43),(317,35),(317,28),(311,23)],(7,15,15,9,.3),y=[64,26,-14,-46,-72],l=5,col=3,push=up)
# 本人の左のこめかみから外へはねる房（にやりの絵の、奥のほおの外）
for t,w,l,k in (((116,42,122),34,10,8),((104,52,98),26,8,6)): R(t,w,l,0,'f',flick=k)
# 本人の左。分け目から後ろへ
for t,w,l,c,k in (((106,-66,84),50,6,0,2),(fp((337,92),-30),46,9,0,4),((112,-98,128),56,12,0,8),(fp((344,80),-34),50,14,0,8),(fp((348,59),-28),52,18,3,8)): R(t,w,l,c,'f',flick=k,bow=-13. if t[2]<150 else 0.)
# 頭頂。分け目から後ろへかきあげた房
for t,w,l,c in ((fp((318,38),20),34,18,0),): R(t,w,l,c,'f',flick=12)
# 横の設定画の大きな房。分け目から側面に沿って後ろへ流れ、先だけ離れてはねる。xe=先の左右の位置
def G(pts,w,l,xe,col=0,sides=(-1,),n=40):
    from scipy.interpolate import splprep,splev
    g=np.array(pts,float); t,_=splprep(g.T,s=0,k=3); u=np.linspace(0,1,12); c=np.array(splev(u,t)).T; W=np.interp(u,np.linspace(0,1,len(w)),w)
    for sg,x1 in zip(sides,np.atleast_1d(xe)):
        P=[]
        for j,(a,b) in enumerate(c):
            y=(a-656)*2.1+86; z=min((139-b)*2.1,TOP-5 if j<8 else 999); Y=float(H.HF(z) if y>0 else H.HB(z)); q=abs(y)/Y; P.append([float(H.HW(z))*(1-min(q,.999)**H.EX)**(1/H.EX) if q<.86 or y>0 else np.nan,y,z])
        P=np.array(P); k=np.isfinite(P[:,0]); i=int(np.argmin(np.r_[k,False]))-1; r=np.arange(len(P)); m=r>i; P[m,0]=P[i,0]+(x1-P[i,0])*((r[m]-i)/(len(P)-1-i))**.8; P[:,0]+=np.minimum(l,9)*.35; P[:,0]*=sg
        H.add('temple',P,np.maximum(W*2.1,.8),l,col,.36,n=n,sm=None)
#G([(655,49),(628,39),(604,38),(584,37),(574.5,25)],(6,17,24,18,.3),6,(98,64),2,(-1,))
#G([(655,51),(628,49),(603,53),(578,57),(555,49)],(6,18,24,17,.3),8,(116,78),0,(-1,))
#G([(655,53),(630,58),(603,69),(571,79),(542.5,72.5)],(6,18,25,17,.3),10,(122,86),2,(-1,))
#G([(655,55),(632,64),(604,78),(575,93),(549,98.5)],(6,17,24,16,.3),8,(116,88),0,(-1,))
#G([(650,57),(630,68),(607,80),(585,97),(563,113)],(6,11,16,14,.3),5,(98,80),0,(-1,))
# 本人の右へはねる束（正面の設定画の輪郭）
S([(294,52),(275,43),(256,39),(245,34),(239,27),(237.5,20)],(10,22,20,11,5.5,.3),y=[88,54,12,-18,-38,-56],l=12)
#S([(292,54),(265,52),(242,55),(227,58),(218,56.5),(212.5,51.5)],(10,27,27,14,6.5,.3),y=[90,58,16,-8,-22,-34],l=1,col=2)
#S([(290,56),(262,62),(240,75),(224,82),(212,81),(203,76.5)],(10,27,28,15,7,.3),y=[92,64,18,-12,-30,-44],l=7)
#S([(288,58),(264,70),(245,86),(232,95.5),(222,100.5),(214,101.5)],(10,22,17,12,6,.3),y=[92,46,8,-20,-38,-54],l=-1,push=side)
#S([(272,68),(256,80),(244,95),(237,107),(232.5,117.5)],(8,20,15,8,.3),y=[40,-4,-28,-40,-46],l=-2,col=1)
S([(298,52),(290,37),(281,28),(272,18),(263,9),(257,-1)],(9,17,17,11,5,.3),[(657,47),(645,33),(630,27),(616,23),(607,16),(601.5,10)],l=15,col=0)
S([(302,53),(311,49),(321,47.5),(328.5,42.5),(331.5,33)],(6,14,13,7,.3),y=[88,90,84,72,58],l=2,col=3)
# ---- 前髪
S([(297,56),(297.5,63),(297.5,70),(297.5,76)],(4,10,9,4),y=[88,92,93,93],l=-1,col=1,nm='bang',h=.5)   # 分け目の下の濃い影
S([(293,56),(276,62),(260,74),(251.5,88),(254.5,101),(263.5,112.5)],(6,13,14,13,8,.3),[(660,55),(648,62),(633,74),(623,86),(622,98),(626,109)],l=5,col=0)   # 目じりへ落ちる束
S([(292,56),(276,62),(266,71),(261.5,79),(259.5,86)],(5,11,10,6,.3),[(661,56),(655,62),(649,70),(645,78),(643,86)],l=3,nm='bang',h=.75,push=hug)
S([(295,56),(284,60),(277.5,73),(277.5,87),(280.6,96),(284.3,103)],(5,12,11.5,5,2.2,.3),y=[97,96,95,94.5,95,97],l=2,col=2,nm='bang',h=.75)   # まん中の太い束
S([(290,58),(276,69),(271,80),(271,89),(273,98)],(5,8,7,4.5,.3),y=[98,109,118,119,114],l=3,nm='bang',h=.75)
S([(288,57),(283,68),(281,79),(281,90)],(5,10,8,.3),y=[94,104,110,109],l=1,nm='bang',h=.75)   # 横から見た前髪の厚み
S([(293,59),(287.5,70),(284,84),(285.5,97.5)],(4,6,5,.3),y=[97,104,112,112],l=1,nm='bang',h=.75)
S([(301,58),(305.5,67),(307.5,77),(306,89)],(4,9,8,.3),y=[96,106,114,122],l=1,nm='bang',h=.75)
#S([(300,57),(303,66),(304,75),(302.5,84)],(4,7,6,.3),y=[96,103,106,104],l=1,nm='bang',h=.75)
S([(304,59),(312,71),(315,82),(315,91),(313,99)],(7,13,12,7,.3),y=[95,83,65,50,40],l=6,col=0)
S(None,(7,9,8,6,.3),[(636,62),(628,76),(628,86),(629,94),(630,102)],x=[-76,-80,-79,-76,-74],l=0,push=lambda q:q)   # もみあげ
S(None,(8,9,7,5,.3),[(637,62),(632,72),(632,79),(632,84),(633,88)],x=[72,82,82,79,76],l=0,col=1)
#S([(300.5,44),(299.5,51),(298.4,59),(297.2,69)],(.5,6.5,5.5,.3),y=[80,95,109,115],l=2,nm='bang',h=.75,push=hug)   
S([(282,84),(281.5,95),(279.5,103),(275,110.5)],(3,3.4,2,.3),y=[101,102,101,99],l=1,nm='bang',h=.75,push=hug)   # 眉間にかかる細い毛
S([(296,54),(292,62),(288.5,76),(286,90),(285.5,99)],(3,5,4,2.4,.3),y=[98,100,101,100,98],l=2,nm='bang',h=.75,push=hug)   # 分け目のまん中に落ちる小さな束
S(None,(6,10,8,.3),[(641,62),(634,78),(634.5,91),(638,103)],x=[-77,-80,-79,-75],l=2,push=lambda q:q)
#S(None,(6,10,8,.3),[(641,62),(634,78),(634.5,91),(638,103)],x=[72,77,76,72],l=2,push=lambda q:q)
S([(305,60),(318,69),(326,77),(334,83)],(6,13,11,.3),y=[90,62,34,16],l=2,push=side)   # 本人の左の目の横
#S([(306,60),(314,70),(318,80),(318,90)],(6,14,12,.3),y=[93,81,68,58],l=3,push=side)   # 奥の髪と顔のすき間をうめる束
#S([(299,55),(304,60),(310,66),(315,75)],(7,9,7,.3),y=[98,101,99,94],l=6,push=hug)   # 分け目の根元のつぎ目をおおう束
S(None,(6,13,12,.3),[(652,60),(646,68),(642,76),(638,86)],x=[-56,-69,-74,-75],l=1,push=lambda q:q)   # こめかみの肌のすき間をうめる束
# ---- 頭頂の巻き毛
S([(299.5,62),(305,49),(309,38),(303.5,26.5),(290.5,18),(277,13.5)],(3,13,17,14,8,.3),y=[90,93,92,86,75,62],l=0,col=2,h=.6,nm='ahoge',n=34,push=lambda q:np.array([q[0],q[1],q[2]]))
#S([(296,54),(293,40),(286,30),(280,25),(274,24)],(6,12,10,6,.3),[(657,50),(650,36),(641,27),(636,22),(630,18)],l=3,col=3)
# 分け目の左からうねって上がる房（叫びと照れの絵の、頭頂の右側）
#S([(300,54),(309,45),(315,35),(313,25),(304,17)],(5,11,11,7,.3),y=[84,62,34,12,-6],l=3,col=2)
S([(303,55),(315,46),(324,37),(325,28),(319,19)],(5,12,12,8,.3),y=[80,48,18,-6,-22],l=4,col=3)
def base():
    """束の下に敷く面"""
    hN,hull=H.hN,H.hull; a=np.linspace(-180,180,73); k=np.linspace(0,1,26); lim=np.interp(np.abs(a),*H.LIM); P=np.zeros((26,73,3)); U=np.zeros((26,73,2))
    for j,t in enumerate(a):
        d=np.array([np.sin(np.radians(t)),np.cos(np.radians(t))])
        for i,q in enumerate(k): z=TOP-1-(TOP-1-lim[j])*q**1.5; p=np.array([*(d*hull(d,z)),z]); P[i,j]=p-hN(p)*np.interp(z,[20,60,115,150,205,226],[8,8,9,8,6,4]); U[i,j]=(.375 if (z<112 and abs(t)>70) or (abs(t)<15 and z<194) else .125,.35)
    P[0]=P[0].mean(0); i=np.arange(25)[:,None]*73+np.arange(72)[None]; f=np.concatenate([np.stack([i,i+73,i+74],-1).reshape(-1,3),np.stack([i,i+74,i+1],-1).reshape(-1,3)]); v=P.reshape(-1,3); c=np.cross(v[f[:,1]]-v[f[:,0]],v[f[:,2]]-v[f[:,0]]); f=f if (c*(v[f].mean(1)-H.C0)).sum()>0 else f[:,::-1]; return dict(v=v,f=f,uv=U.reshape(-1,2),ol=np.full(len(v),1.5))
def texture(path):
    """ren2 と同じ4列の絵を、赤で描く"""
    H.texture(path); a=np.asarray(Image.open(path).convert('RGB'),float); W=a.shape[1]//4; rgb=lambda s:np.array([int(s[i:i+2],16) for i in (1,3,5)],float); G=a@[.35,.5,.15]
    for i,(q,c) in enumerate((((24,48,84,108),('#2c0c18','#561625','#a82a37','#c33a40')),((22,32,43,56),('#240b16','#3a1020','#4f1826','#651f2d')),((24,48,84,108),('#2c0c18','#561625','#a82a37','#e2564a')),((24,48,84,140,190),('#2c0c18','#561625','#a82a37','#ee7a4c','#fba868')))):
        g=G[:,i*W:(i+1)*W]; a[:,i*W:(i+1)*W]=np.stack([np.interp(g,q,[rgb(s)[k] for s in c]) for k in range(3)],-1)
    y=np.linspace(0,1,len(a))[:,None]; x=np.linspace(0,1,W)[None]; sm=lambda p,q,t:np.clip((t-p)/(q-p),0,1)
    for i in (0,2):   # 束の下側は、毛先へ向かって広がる濃い影（設定画の塗り）
        m=sm(0,.012,x-(.97-.36*sm(.35,.8,y)+.03*np.sin(y*23)))*sm(.32,.36,y); g=a[:,i*W:(i+1)*W]; g+=(np.array(rgb('#561625'))-g)*(m*(g.sum(-1)>150))[...,None]
    for i in (0,2,3): e=np.minimum(x,1-x); m=sm(.100,.088,e)*sm(.16,.24,y); g=a[:,i*W:(i+1)*W]; g+=(np.array(rgb('#2c0c18'))-g)*m[...,None]   # 束のふちの線
    Image.fromarray(a.clip(0,255).astype('uint8')).save(path)
def parts(): return H.A+[('base',base())]
def neck(p='/tmp/rg/neck.png'):
    import extra; q=H.neck(p); extra.neck(p); q.update(sh=(1,1,1))
    A,B=np.meshgrid(np.linspace(0,2*np.pi,33),np.linspace(.05,np.pi-.05,17)); v=np.stack([49*np.sin(B)*np.sin(A),-2+44*np.sin(B)*np.cos(A),76+60*np.cos(B)],-1).reshape(-1,3); i=(np.arange(16)[:,None]*33+np.arange(32)[None]).ravel(); f=np.vstack([np.stack([i,i+33,i+34],1),np.stack([i,i+34,i+1],1)]); c=np.cross(v[f[:,1]]-v[f[:,0]],v[f[:,2]]-v[f[:,0]]); f=f if (c*(v[f].mean(1)-[0,-2,76])).sum()>0 else f[:,::-1]
    n=len(q['v']); q.update(v=np.vstack([q['v'],v]),f=np.vstack([q['f'],f+n]),uv=np.vstack([q['uv'],np.tile([.5,.9],(len(v),1))]),ol=np.r_[np.broadcast_to(np.asarray(q['ol'],float),(n,)),np.zeros(len(v))]); return q   # 耳の後ろのすき間をふさぐ、肌の丸み
INK=dict(f=[([(300,53),(292,47),(283,43),(270,42)],2.2),([(296,57),(288,51),(277,49),(262,54),(250,62),(236,73)],1.8),([(291,53),(282,55),(275,64),(271,76),(270,88)],1.3),([(301,57),(309,57),(317,62),(328,68)],1.3),([(266,66),(255,72),(246,78),(232,77)],1.4),([(303,62),(309,74),(312,88)],1.1),([(312,64),(318,76),(326,84)],1.1),([(268,76),(260,86),(256,94)],1.3),([(263,34),(272,35),(280,38)],1.2),([(252,44),(262,44),(270,45)],1.2)],
 s=[([(656,50),(648,44),(640,39),(634,36)],2.4),([(652,50),(640,45),(625,44),(610,50),(594,62)],1.9),([(594,62),(608,67),(622,68),(632,62)],1.7),([(660,53),(645,53),(632,58)],1.3),([(640,56),(628,66),(612,76),(596,86)],1.5),([(658,57),(648,64),(641,76),(638,86)],1.3),([(608,45),(595,44),(585,41)],1.5),([(638,70),(630,79),(627,88)],1.2)],
 j=[([(620.8,113),(621.2,115),(622.2,118.3),(624.6,122.2)],2.)],
 b=[([(945,102),(952,109),(959,118)],1.2),([(984,98),(983,106),(981,115)],1.2),([(964,92),(972,103),(978,112)],1.2),([(1006,106),(1004,114),(1004,121)],1.2),([(958,49),(951,53),(948,61),(949,70),(943,77),(936,84)],1.5),([(963,49),(968,62),(977,72),(988,80)],1.3),([(959,66),(964,74),(975,80),(995,83)],2.),([(963,43),(973,42),(982,47),(990,59),(997,70),(1008,77)],2.2),([(978,37),(990,38),(1002,44),(1013,51),(1025,57)],1.4),([(994,63),(1002,70),(1012,77)],1.9),([(1012,64),(1020,68),(1027,70)],1.4),([(958,75),(957,82),(954,92)],1.1),([(1004,82),(1003,92)],1.1)])
def ink(ps,n=40,views=(('f',QF,MF),('s',QS,MS),('sm',QS,MS),('b',None,None))):
    """設定画の髪の中の墨の線を、見えている髪の表面へ写した細い帯"""
    v=[];f=[];o=0
    for p in ps: v.append(p['v']); f.append(np.asarray(p['f'])+o); o+=len(p['v'])
    v=np.vstack(v); f=np.vstack(f); out=[]; from scipy.interpolate import splprep,splev
    qb=np.array([180.,0,0,1/2.1,0,0]); MB=_m(qb); qb[4:]=(980,139.)-MB@np.zeros(3)
    for K_,q,mm in views:
        if q is None: q,mm=qb,MB
        fw=np.cross(mm[0],mm[1]); fw/=np.linalg.norm(fw); y,pt=np.radians(q[0]),np.radians(q[1]); d=np.array([np.sin(y)*np.cos(pt),np.cos(y)*np.cos(pt),np.sin(pt)]); fw=d   # 見る側への向き
        vv=v*[-1,1,1] if K_ in ('sm','jm') else v; P2=vv@mm.T+q[4:6]; dp=vv@fw; T=P2[f]; Dp=dp[f]; a=T[:,0]; e1=T[:,1]-a; e2=T[:,2]-a; det=e1[:,0]*e2[:,1]-e1[:,1]*e2[:,0]; ok=np.abs(det)>1e-9; a,e1,e2,det,Dp=a[ok],e1[ok],e2[ok],det[ok],Dp[ok]; inv=np.linalg.inv(np.vstack([mm,fw]))
        for pts,w in INK[K_[0]]:
            g=np.array(pts,float); t,_=splprep(g.T,s=0,k=min(3,len(g)-1)); u=np.linspace(0,1,n); c=np.array(splev(u,t)).T; dd=np.array(splev(u,t,der=1)).T; dd/=np.linalg.norm(dd,axis=1,keepdims=True); nn=np.stack([-dd[:,1],dd[:,0]],1); ww=w*.5*np.sin(np.pi*np.clip(u*.9+.06,0,1))**.7; E=np.stack([c-nn*ww[:,None],c+nn*ww[:,None]],1).reshape(-1,2); h=np.full(len(E),-1e9)
            for i,p in enumerate(E):
                r=p-a; s1=(r[:,0]*e2[:,1]-r[:,1]*e2[:,0])/det; s2=(e1[:,0]*r[:,1]-e1[:,1]*r[:,0])/det; k=(s1>=0)&(s2>=0)&(s1+s2<=1)
                if k.any(): h[i]=(Dp[k,0]*(1-s1[k]-s2[k])+Dp[k,1]*s1[k]+Dp[k,2]*s2[k]).max()
            h=h.reshape(-1,2); m=h.max(1); mm_=np.hstack([E-q[4:6],np.repeat(m,2)[:,None]])@inv.T; far=np.array([np.hypot(*a[:2])-H.hull(a[:2]/max(np.hypot(*a[:2]),1e-6),min(a[2],TOP-6)) if m[j//2]>-1e8 else 99 for j,a in enumerate(mm_)]).reshape(-1,2).max(1); m=np.where(far>(60 if K_=='f' else 24),-1e9,m); X=np.hstack([E-q[4:6],(np.repeat(m,2)+1.)[:,None]])@inv.T; X=X*[-1,1,1] if K_ in ('sm','jm') else X
            lim=16 if K_=='f' else 7; good=[True]*(n-1) if K_[0]=='j' else [m[i]>-1e8 and m[i+1]>-1e8 and abs(m[i+1]-m[i])<lim and np.ptp(h[i])<lim for i in range(n-1)]; run=np.zeros(n-1,int); i=0
            while i<n-1:   # 短く切れた線は、傷に見えるので捨てる
                j=i
                while j<n-1 and good[j]: j+=1
                run[i:j]=j-i; i=max(j,i+1)
            tri=[t for i in range(n-1) if good[i] and run[i]>=16 for t in ((2*i,2*i+1,2*i+3),(2*i,2*i+3,2*i+2))]
            if tri: out.append((X,np.array(tri)))
    V=[];F_=[];o=0
    for X,t in out: V.append(X); F_.append(t+o); o+=len(X)
    return dict(v=np.vstack(V),f=np.vstack(F_),tex=(44,12,24),sh=(1,1,1),mode=3,bias=1.5,order=6,ol=0.,rid=1)
def scene(tex,yaw=0): R=hairs(tex); return R
def hairs(tex): return [dict(q,tex=tex,n=H.calm(q,q['v']),back=2.,sh=(.62,.50,.58),th=.02,soft=.03,ink=(.12,.045,.07),order=0,rid=1) for n,q in parts()]
