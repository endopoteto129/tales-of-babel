# 鍛冶屋のオルド：骨格と顔の土台はブラム、服と髪は vwear.py。顔の形(_face.glb)はゲーム側でブラムのものを共用する
import os,sys; _d=os.path.dirname(os.path.abspath(__file__)); _b=os.path.abspath(_d+'/../bram'); sys.path+=[p for p in (_d,_b) if p not in sys.path]
import importlib.util as iu, numpy as np
_s=iu.spec_from_file_location('bram_char',_b+'/char.py'); BC=iu.module_from_spec(_s); _s.loader.exec_module(BC)
import jhead, bhead, bwear, jwear, hair as HB; T=bwear.T=jwear.T='/tmp/ol_'; import vwear as V
from cloth import *; from cloth import sheet as _cs
KINDS=BC.KINDS; KH,HO,SC=BC.KH,BC.HO,BC.SC; NAME='oldo'; HAND=V.HAND; THIN=('apron',); Z=BC.Z; KIT=BC.KIT; joints,chains=BC.joints,BC.chains
SZ={'face':(1024,1024),'hair':(512,256),'shirt':(700,700),'apron':(700,700),'bib':(500,500),'pants':(400,400),'boot':(300,300),'foot':(300,600),'sleeve1':(350,350),'sleeve-1':(350,350)}
def sheet(*a,**k):   # rig.py は表情の絵を char.sheet(道) で頼む
    if len(a)>1: return _cs(*a,**k)
    import eyekit; eyekit.face(a[0],BC.JC.FACE,a[0][:-len('_faces.png')])
def parts():
    jhead.draw(T+'face.png'); HB.cleantex(T+'hair.png','#4a3a34','#2f2523','#1c1517','#5f4c42','#85705f','#2a2020',tipd=.6,vary=(1.,1.07,.9,1.03)); H=V.head(T+'face.png','smith')
    for p in H: p.v=p.v*KH+HO; p.ol*=.8
    LIN='#c7b392'; LEA='#6a4630'; G=[('torso',V.shirt(LIN,'#8a6444'))]
    s,q,sv=V.panel('apron',-1.25,1.25,556,300,22,LEA,3); 
    for u,v in ((.2,.75),(.7,.6),(.55,.9),(.35,.85)): q.poly([q.loc((u,v),(9*np.cos(a),6*np.sin(a))) for a in np.linspace(0,6.3,9)],'#4b2f22')
    q.poly([(.12,.18),(.40,.18),(.39,.46),(.13,.46)],'#7a543a'); q.line([(.12,.18),(.40,.18)],3,'#3a2620'); sv(); G.append(('cloth',s))
    def bib(u,v): z=742+(548-742)*v; h=np.interp(v,[0,.35,1],[46,60,74]); x=(2*u-1)*h; a=V.SW.thx(lambda t,k:V.torso(t,k,8),z,abs(x)); return V.torso(a*np.sign(x) if x else 0,z,8+3*v)
    s=sheet('bib',bib,34,24,'bib','inner',2.8); q,cs,sv=V.paint(s,'bib',LEA); q.fold([(.2,1),(.25,.8),(.36,.62)],8,cs,1); q.fold([(.8,1),(.75,.8),(.64,.62)],8,cs,-1); q.border(6,'lrt','#3a2620'); sv(); P=s
    for m in (1,-1):
        pf=V.path3(np.array([V.BW.at(m*x,z,11) for x,z in ((40,734),(46,744),(52,752))]+[V.torso(np.pi-m*a,z,9) for a,z in ((1.0,752),(.75,735),(.5,690),(.2,640),(-.35,570))]),40); n=np.array([V.BW.nr(k,k[2])+[0,0,.8 if k[2]>738 else 0] for k in pf]); P+=ribbon('sash',pf,n,14,3,'strap',.9)
    G.append(('vest',P)); th=np.linspace(0,2*np.pi,61); p=np.array([(*V.sect(t,99,80,-79),552) for t in th]); n=np.stack([np.sin(th),np.cos(th),0*th+.1],1); B=ribbon('belt',p,n,22,4,'strap',1.,True)+boxframe((0,85,552),(1,0,0),(0,0,1),(0,1,0),32,30,5,4)
    B+=V.SW.box((-98,20,520),(.2,-1,0),(0,0,1),(-1,.2,0),44,46,18,'strap',None,1.); G.append(('belts',B))
    for m in (1,-1): G+=[('leg%d'%m,V.leg(m,'#4a4650')),('boot%d'%m,V.boots(m,'#4c342a','#2f201c')),('arm%d'%m,V.arm(m,LIN))]
    return H+[p for g,ps in G for p in V.SW.grp(ps,g)]
def specs(game=False):
    t=lambda n,mul:{'tex':T+n+'.png','mul':mul,'th':.02}; M={**bwear.specs(),**bhead.SPEC}; M={k:v for k,v in M.items() if 'tex' not in v}
    M.update({n:t(n,'#b09a9c') for n in ('shirt','sleeve1','sleeve-1')}); M.update({n:t(n,'#a08890') for n in ('apron','bib','pants','boot','foot')}); M['hair']={'tex':T+'hair.png','mul':'#a898a4','th':.1}; M['face']={'tex':T+'face.png','mul':'#e2ac8e','th':-.35}
    for n,b,s in (('trim','#8a6444','#5c4234'),('inner','#4a3024','#30201c'),('strap','#4a3026','#2f1f1c'),('hairsh','#2b2222','#1e1719'),('hairdark','#2b2222','#1e1719'),('hairline','#352a28','#261d1f'),('skin','#eeb088','#b97a5e'),('glove','#5a4032','#3a2824'),('neckd','#dca17c','#b57a60'),('gold','#b98a4a','#7e5832'),('gold_flat','#4a3024','#30201c')): M[n]={'base':b,'shade':s,'th':.02}
    return M
def base(out,Hinv,to):
    import nface; C=nface.CFG; C['brow']='#221a1a'; C['brow_shape']=[(6,129,6.),(14,132,11.),(32,136,12.),(50,138,9.),(68,133,1.5)]; C['iris']=dict(dark='#1a1612',mid='#4a3c30',light='#8a7660',glow='#e0d0b8',pup='#0c0a08'); C['skin']='#f7bd96'; C['paint']=C['paint']+[('#8a5a48',.35,24,99,10,2.5),('#8a5a48',.3,64,112,7,8)]; nface.build(out,Hinv,lambda q:to(np.asarray(q)*KH+HO))
def weight(p,W,L,t):
    if p.grp=='cloth': V.skirtW(p,W,t); return True
    return BC.weight(p,W,L,t)
