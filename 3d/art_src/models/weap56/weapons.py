# 武器3種（アンジーの杖、レンの剣、ソナの銃）。単位cm、握りが原点。杖と剣は +y が先端、銃は +x が銃口、-y が握り
# python3 weapons.py  -> assets/weapons/{rod56,sword56,gun56}.glb と weapons56_atlas.png、/tmp/w.jpg
import os,sys,json,struct; HERE=os.path.dirname(os.path.abspath(__file__)); sys.path[:0]=[HERE+'/../ren56',HERE+'/../sona56',HERE+'/../beast56']
import numpy as np; from PIL import Image
import render as R; from core import *; from cloth import tube,ribbon,boxframe,U; from cloth import path3; from shape import crystal; from hairs import lathe; from wear import gemq
Y=(0,1,0); G3=('goldlit','gold','goldd'); V3=('gemlit','gem','gemd')
C_={'black':('#2a2028','#1a141c'),'gold':('#eaa63e','#a9672a'),'goldlit':('#f9cd72','#cf8a38'),'goldd':('#b8702c','#7e4a22'),'gem':('#a63be0','#6a1fa8'),'gemlit':('#e39bff','#b45ae6'),'gemd':('#7426b0','#4e1580'),'purple':('#4a3370','#2c1f4c'),
 'steel':('#dfe4ee','#9298b4'),'steelb':('#a9b2c8','#666c8c'),'navy':('#2b2850','#1a1736'),'red':('#c4243c','#7a1530'),'redlit':('#f0566a','#b02a44'),'wrap':('#5a2a30','#3a1a24'),'dark':('#3b3040','#251d2c'),'wood':('#6b3b34','#472626'),'teal':('#27c9c4','#13888f'),'teallit':('#a5fbf0','#4fd6d0'),'crys':('#e0243c','#a01030'),'crysd':('#a80f2c','#6e0a24'),'cryshi':('#ffd9d2','#f58a8c'),'crysline':('#f7596a','#c42240')}   # crys=レンの剣の赤い結晶の刃
def horn(p,w,t,mat='gold',n=26,ol=.9):   # 先細りの弓なりの飾り。w=面内の太さ、t=奥行き
    p=np.array([(x,y,0) for x,y in p],float); c=path3(p,n); s=np.linspace(0,1,n); k=np.interp(s,[0,.35,.8,1],[.7,1,.55,.06]); return tube('horn',[(*q,w*a,t*a) for q,a in zip(c,k)],mat,10,n,ref=(0,0,1),cap=False,ol=ol)
def rings(y0,pr,mat='gold',ol=.8): return lathe(np.array([0,y0,0.]),Y,pr,mat,18,ol)
def rod():
    s=.2556; P=[]; f=lambda l:[((x-52)*s,(150-y)*s+58) for x,y in l]
    P+=tube('shaft',[(0,-36,0,1.05,1.05),(0,58,0,1.05,1.05)],'purple',14,6,ref=(0,0,1),ol=.8)
    for y in (45,2,-26): P.append(rings(y,[(1.1,-2.2),(1.9,-1.9),(1.5,-1.1),(1.5,1.1),(1.9,1.9),(1.1,2.2)]))
    P.append(rings(60,[(1.1,-4),(2.5,-3.4),(2.5,-2.4),(1.6,-1.6),(1.9,.6),(3.0,1.6),(2.0,2.8),(1.4,5.5),(.4,6.5)]))
    P+=horn(f([(52,128),(26,108),(11,84),(12,60),(28,42),(44,30),(56,10)]),2.3,1.5); P+=horn(f([(52,128),(76,110),(92,86),(92,64),(78,52),(66,60),(72,70)]),1.9,1.3)
    P+=horn(f([(44,128),(60,112),(76,96),(82,78),(74,66)]),1.1,1.6); P+=horn(f([(60,128),(44,112),(28,96),(22,78),(28,64),(36,60)]),1.1,1.6); P+=horn(f([(30,112),(14,112),(6,100),(12,94)]),1.0,.9); P+=horn(f([(76,110),(92,112),(100,100),(94,94)]),1.0,.9)
    c=np.array([0,(150-82)*s+58,0.]); P+=crystal(c-np.array([0,7,0.]),c+np.array([0,7,0.]),10.5,V3,4,mid=.5) if 'mid' in crystal.__code__.co_varnames else crystal(c-np.array([0,7,0.]),c+np.array([0,7,0.]),10.5,V3,4)
    e=np.array([-(52-33)*s,(150-124)*s+58,0.]); P.append(lathe(e,(0,0,1),[(.6,-.3),(1.2,-.3),(1.2,.3),(.6,.3)],'gold',12,.5)); P+=crystal(e-np.array([0,1.4,0]),e-np.array([0,8,0]),3.4,V3,4)
    P.append(rings(-41,[(1.1,5.5),(2.4,4.8),(1.7,3.4),(1.7,1.5),(3.1,-.4),(1.8,-2.4),(2.5,-6),(2.9,-7.5),(1.0,-9)])); P+=crystal(np.array([0,-49,0.]),np.array([0,-66,0.]),5.2,V3,4); return P
def sword():
    P=[]; ys=np.r_[np.linspace(9,84,16),np.linspace(86,99,8)]; wd=np.interp(ys,[9,12,18,60,84,99],[3.4,4.7,4.0,3.7,2.9,0.05]); mx=np.interp(ys,[9,84,99],[0,0,.9]); th=np.interp(ys,[9,70,99],[1.15,.95,.1])
    def loft(nm,sec,mat,ol):
        m=len(sec[0]); V=np.array(sec).reshape(-1,3); F=[(i*m+k,i*m+k+1,(i+1)*m+k+1,(i+1)*m+k) for i in range(len(sec)-1) for k in range(m-1)]; W_=np.repeat([[x,y,0] for x,y in zip(mx,ys)][:len(sec)],m,0)
        if (normals(V,F)*(V-W_)).sum()<0: F=[f[::-1] for f in F]
        P.append(Part(nm,V,F,mat,None,None,ol))
    for m,mat in ((1,'crys'),(-1,'crysd')):
        for z in (1,-1): loft('blade',[[(x+m*w*.36,y,z*t),(x+m*w,y,0)] for x,y,w,t in zip(mx,ys,wd,th)],mat,1.0)
    for z in (1,-1):
        for g,q0,q1,mat in ((1,0,.36,'crys'),(-1,-.36,0,'crysd')): loft('core',[[(x+w*q0,y,z*t*(1.12 if q0==0 else 1)),(x+w*q1,y,z*t*(1.12 if q1==0 else 1))] for x,y,w,t in zip(mx,ys,wd,th)],mat,.0)
        # 稜線の明るい筋と、片刃に走る白い照り
        loft('ridge',[[(x-.16*min(1,w),y,z*(t*1.12+.05)),(x+.16*min(1,w),y,z*(t*1.12+.05))] for x,y,w,t in zip(mx,ys,wd,th)],'crysline',0)
        hi=np.clip(np.interp(ys,[14,26,80,96],[0,1,1,0]),.02,1); loft('shine',[[(x+w*(.62-.13*h),y,z*(t*.6+.08)),(x+w*(.62+.13*h),y,z*(t*.36+.08))] for x,y,w,t,h in zip(mx,ys,wd,th,hi)],'cryshi',0)
    # 鍔：四方へ尖った、内側へえぐれた星形の板。中央が高い
    def plate(nm,pts,c,h,rim,mat,ol):
        p=np.array(pts,float); n=len(p); c=np.array(c,float); a=c+(p-c)*.62
        for z in (1,-1):
            for k in range(n):
                q=(k+1)%n; mid=(p[k]+p[q])/2-c; up=mid[1]+mid[0]*.6>0; mt=mat[0] if (up==(z>0)) else mat[1]
                for V in ([(*p[k],0),(*p[q],0),(*p[q],z*rim),(*p[k],z*rim)],[(*p[k],z*rim),(*p[q],z*rim),(*a[q],z*h),(*a[k],z*h)],[(*a[k],z*h),(*a[q],z*h),(*c,z*h*1.02)]):
                    V=np.array(V); F=[list(range(len(V)))] if len(V)==4 else [[0,1,2,2]]; W_=np.array([*c,0.])
                    if np.dot(np.cross(V[1]-V[0],V[2]-V[0]),V.mean(0)-W_)<0: F=[f[::-1] for f in F]
                    P.append(Part(nm,V,F,mt,None,None,ol))
    def arc(a,b,k,c,n=5): a,b,c=map(np.array,(a,b,c)); m=(a+b)/2; m=m+(c-m)*k; t=np.linspace(0,1,n,endpoint=False)[:,None]; return [tuple(v) for v in (1-t)**2*a+2*t*(1-t)*m+t*t*b]
    C0=(0.,7.6); R_=[(-1.6,.6),(1.6,.6)]
    pts=[R_[0]]+arc(R_[1],(7.6,7.0),.85,C0)+[(7.6,7.0),(9.6,6.2),(11.8,9.6),(9.4,11.6)]+arc((7.4,9.9),(5.0,21.5),1.0,C0)+[(5.0,21.5)]+arc((3.7,18.5),(0.,28.),1.35,C0,7)
    pts=pts+[(-x,y) for x,y in pts[1:][::-1]]; pts=[p for k,p in enumerate(pts) if np.hypot(*(np.array(p)-pts[k-1]))>.05]
    plate('guard',pts,C0,2.3,1.5,('goldlit','gold'),.9)
    dia=lambda a,b,o=0.:[(0,o-b),(a*.32,o-b*.4),(a,o),(a*.32,o+b*.4),(0,o+b),(-a*.32,o+b*.4),(-a,o),(-a*.32,o-b*.4)]
    plate('gem0',dia(4.6,6.0,7.9),(0,7.9),2.9,2.3,('goldd','goldd'),.4)
    plate('gem1',[(0,3.3),(3.1,7.9),(0,12.5),(-3.1,7.9)],(0,7.9),3.7,2.9,('crys','crysd'),.4)
    plate('gem2',dia(1.5,2.6,8.2),(0,8.2),3.85,3.75,('cryshi','cryshi'),0)
    P+=tube('grip',[(0,-11,0,1.35,1.35),(0,-4,0,1.6,1.6),(0,4,0,1.35,1.35)],'wrap',12,10,ref=(0,0,1),ol=.8)
    for y in (-8.5,-6,-3.5,-1,1.5): P.append(rings(y,[(1.35,-.35),(1.75,-.25),(1.75,.25),(1.35,.35)],'goldd',.3))
    P.append(rings(-11.5,[(1.3,1.2),(2.1,.8),(2.1,-.4),(1.2,-1)])); P+=crystal(np.array([0,-12,0.]),np.array([0,-18.5,0.]),4.4,G3,4); return P
def gun():
    P=[]; X=(1,0,0); L=lambda x,y,pr,mat,k=8,ol=.7:P.append(lathe(np.array([x,y,0.]),X,pr,mat,k,ol))
    L(0,3.4,[(1.0,1.5),(1.55,2),(1.55,17.5),(1.0,18)],'dark'); 
    for x in (6.6,16.2): L(x,3.4,[(1.4,-.9),(1.95,-.7),(1.95,.7),(1.4,.9)],'gold')
    L(18,3.4,[(1.2,-.8),(2.2,-.4),(2.3,.9),(1.7,1.5),(.9,1.5),(.8,.6)],'gold')
    L(2.2,3.4,[(1.4,-3.4),(2.35,-3.0),(2.35,-2.0),(1.9,-1.8)],'gold',12); L(2.2,3.4,[(1.95,-2),(2.0,-1.9),(2.0,1.9),(1.95,2)],'teal',12,0.3); L(2.2,3.4,[(1.9,1.8),(2.35,2.0),(2.35,3.0),(1.4,3.4)],'gold',12)
    for a in np.arange(6)*np.pi/3: P.extend(ribbon('rib',np.array([(x,3.4+np.sin(a)*2.0,np.cos(a)*2.0) for x in (.4,2.2,4.0)]),np.tile([0,np.sin(a),np.cos(a)],(3,1)),.55,.35,'gold',.2))
    P+=tube('frame',[(-3.0,1.7,0,1.0,1.1),(-1,1.6,0,1.35,1.3),(5,1.5,0,1.2,1.2),(13,1.9,0,.75,.95),(14.5,2.1,0,.3,.4)],'wood',12,16,ref=(0,0,1),ol=.8)
    P+=tube('gripw',[(-2.2,2.0,0,1.3,1.15),(-2.6,-.5,0,1.5,1.2),(-3.6,-4,0,1.65,1.25),(-5.2,-7.4,0,2.0,1.35)],'wood',14,14,ref=(0,0,1),ol=.9); P+=tube('butt',[(-5.0,-7.0,0,2.1,1.5),(-5.6,-8.4,0,2.3,1.6),(-6.0,-9.2,0,1.5,1.0)],'gold',14,6,ref=(0,0,1),ol=.8)
    P+=tube('guard',[(*q,.35,.4) for q in path3(np.array([(-1.6,.4,0),(-1.2,-2.4,0),(1.2,-3.0,0),(3.4,-1.6,0),(4.0,.6,0)],float),16)],'gold',8,16,ref=(0,0,1),ol=.5); P+=horn([(1.0,.8),(.9,-.6),(.2,-1.6)],.45,.4,'goldd'); P+=horn([(-2.2,3.2),(-3.8,4.6),(-5.0,6.2),(-4.6,7.0)],.9,.7)
    for z in (1,-1): P.append(gemq(np.array([-3.4,-2.6,z*1.25]),(0,0,z),.95,1.6,'gold',.5)); P.append(gemq(np.array([6.0,1.6,z*1.15]),(0,0,z),1.3,.8,'gold',.5))
    P+=crystal(np.array([9.5,4.9,0]),np.array([14.5,4.9,0]),1.1,('teallit','teal','teal'),4); return P
def export(name,P,out,at):
    lin=lambda h:(lambda c:np.where(c<=.04045,c/12.92,((c+.055)/1.055)**2.4))(np.array([int(h[i:i+2],16) for i in (1,3,5)])/255.); K=list(C_); VV,NN,T0,T1,CO,FF=[[] for _ in range(6)]; o=0
    for p in P:
        n=p.n if p.n is not None else normals(p.v,p.f); i=K.index(p.mat); sh=np.clip(lin(C_[p.mat][1])/np.maximum(lin(C_[p.mat][0]),1e-4),0,1); k=len(p.v)
        VV.append(p.v*.01); NN.append(np.nan_to_num(n)); T0.append(np.tile([(i%8*16+8)/128,(i//8*16+8)/128],(k,1))); T1.append(np.tile([.05,0.],(k,1))); CO.append(np.tile([*sh,min(p.ol/2,1)],(k,1))); FF.append(tri(p.f)+o); o+=k
    VV,NN,T0,T1,CO,FF=[np.concatenate(q) for q in (VV,NN,T0,T1,CO,FF)]; NN/=np.maximum(np.linalg.norm(NN,axis=1,keepdims=True),1e-9); NN[np.linalg.norm(NN,axis=1)<.5]=[0,0,1]; assert np.abs(VV).max()<1.2
    ar=np.linalg.norm(np.cross(VV[FF[:,1]]-VV[FF[:,0]],VV[FF[:,2]]-VV[FF[:,0]]),axis=1); FF=FF[ar>1e-10]; buf=bytearray(); bv=[]; ac=[]
    def put(a,ct,ty,tg,mm=False): bv.append({'buffer':0,'byteOffset':len(buf),'byteLength':a.nbytes,'target':tg}); buf.extend(a.tobytes()); ac.append({'bufferView':len(bv)-1,'componentType':ct,'count':len(a),'type':ty,**({'min':a.min(0).tolist(),'max':a.max(0).tolist()} if mm else {})}); return len(ac)-1
    f4=lambda a:a.astype('<f4'); A={'POSITION':put(f4(VV),5126,'VEC3',34962,True),'NORMAL':put(f4(NN),5126,'VEC3',34962),'TEXCOORD_0':put(f4(T0),5126,'VEC2',34962),'TEXCOORD_1':put(f4(T1),5126,'VEC2',34962),'COLOR_0':put(f4(CO),5126,'VEC4',34962)}; ix=put(FF.astype('<u4').reshape(-1),5125,'SCALAR',34963)
    js=json.dumps({'asset':{'version':'2.0'},'scene':0,'scenes':[{'nodes':[0]}],'nodes':[{'name':name,'mesh':0}],'meshes':[{'name':name,'primitives':[{'attributes':A,'indices':ix,'material':0}]}],'materials':[{'name':name}],'buffers':[{'byteLength':len(buf)}],'bufferViews':bv,'accessors':ac}).encode(); js+=b' '*(-len(js)%4)
    open(out,'wb').write(struct.pack('<III',0x46546C67,2,28+len(js)+len(buf))+struct.pack('<II',len(js),0x4E4F534A)+js+struct.pack('<II',len(buf),0x004E4942)+bytes(buf)); print(name,len(VV),len(FF),VV.min(0).round(2),VV.max(0).round(2))
if __name__=='__main__':
    D=HERE+'/../../../assets/weapons/'; at=Image.new('RGB',(128,128))
    for i,k in enumerate(C_): at.paste(C_[k][0],(i%8*16,i//8*16,i%8*16+16,i//8*16+16))
    at.save(D+'weapons56_atlas.png'); Z=Image.new('RGB',(1500,900),'#e8e8ea')
    for i,(n,f,cz,h) in enumerate((('rod56',rod,15,170),('sword56',sword,40,124),('gun56',gun,0,30))):
        P=f(); export(n,P,D+n+'.glb',at); R.reset(); M={k:R.toon(k,{'base':b,'shade':s,'th':.05},(-.45,-.65,.61)) for k,(b,s) in C_.items()}; ink=R.ink('#0d0a12')
        for p in P: p.v=np.stack([p.v[:,0],-p.v[:,2],p.v[:,1]],1); p.n=None if p.n is None else np.stack([p.n[:,0],-p.n[:,2],p.n[:,1]],1); R.add(p,M,.25*h/60,ink)
        R.shot('/tmp/q.png',(5 if n=='gun56' else 0,0,cz),h,25,(500,900) if i<2 else (500,500),6); Z.paste(Image.open('/tmp/q.png').convert('RGB'),(i*500,0))
        if i<2: R.shot('/tmp/q.png',(0,0,80 if i==0 else 5),36,20,(300,300),6); Z.paste(Image.open('/tmp/q.png').convert('RGB'),(1000+i*250,550 if 1 else 0))
    Z.save('/tmp/w.jpg',quality=90)
