# リリカの魔導書（設定画の正面の絵：開いて胸に抱えた、えんじの表紙の本）。ゲームの人物と同じトゥーンで描ける glb と絵を書き出す
# 使い方: python3 book.py 出力フォルダ   単位は設定画の1画素。x=右の表紙側（持ち主の左）, y=背表紙に沿って上, z=背表紙から外（見る人の側）
import sys,os,json,struct,numpy as np; from PIL import Image,ImageDraw
SC=.00188; BACK=np.radians(39); W,H,SP=92.,104.,30.
hx=lambda h:np.array([int(h[i:i+2],16) for i in (1,3,5)])/255.; lin=lambda c:np.where(c<=.04045,c/12.92,((c+.055)/1.055)**2.4); U=lambda a:a/np.maximum(np.linalg.norm(a,axis=-1,keepdims=True),1e-9)
RED,DK,GOLD,GD,PG,PS='#6a2b38','#4a1c2a','#f0a548','#b9702f','#fdeed6','#d9b795'
def art():
    """1024x512：左=表紙(0..448 角)、中=背(464..624)、右=紙と単色"""
    k=2; im=Image.new('RGB',(1024*k,512*k),RED); d=ImageDraw.Draw(im); L=lambda p,w,c=GOLD:d.line([(x*k,y*k) for x,y in p],fill=c,width=int(w*k),joint='curve'); P=lambda p,c:d.polygon([(x*k,y*k) for x,y in p],fill=c); E=lambda x,y,r,c:d.ellipse([(x-r)*k,(y-r)*k,(x+r)*k,(y+r)*k],fill=c)
    d.rectangle([0,0,448*k,512*k],fill=RED); P([(0,420),(448,350),(448,512),(0,512)],'#5c2431')
    # u=0 が背、448 が小口
    L([(30,34),(418,34),(418,478),(30,478),(30,34)],8)
    for sy in (0,1):
        f=(lambda y:y) if not sy else (lambda y:512-y)
        P([(448,0 if not sy else 512),(330,f(0)),(330,f(26)),(352,f(40)),(372,f(40)),(384,f(64)),(408,f(76)),(408,f(100)),(424,f(124)),(448,f(124))],GOLD); L([(344,f(20)),(362,f(30)),(388,f(30)),(396,f(54)),(420,f(62)),(420,f(92)),(434,f(112))],4,GD); E(340,f(44),7,GOLD); E(404,f(108),7,GOLD); L([(30,f(78)),(58,f(74)),(66,f(56)),(62,f(44))],7); L([(74,f(34)),(70,f(58)),(56,f(66)),(44,f(60))],6); E(52,f(60),7,GOLD)
    c=np.array([224,256.]); st=lambda R,r,o=0:[tuple(c+[np.sin(a+o)*(R[0] if i%4==2 else R[1]) if i%2==0 else np.sin(a+o)*r,-np.cos(a+o)*(R[1] if i%4==0 else R[0]) if i%2==0 else -np.cos(a+o)*r]) for i,a in enumerate(np.arange(8)*np.pi/4)]
    S=[]
    for i in range(8):
        a=i*np.pi/4; r=(118 if i%4==0 else 112) if i%2==0 else 42; S.append((c[0]+np.sin(a)*r,c[1]-np.cos(a)*r))
    P(S,GOLD)
    for i in range(4): a=i*np.pi/2; e=np.array([np.sin(a),-np.cos(a)]); n=np.array([e[1],-e[0]]); P([tuple(c+e*70),tuple(c+e*22+n*9),tuple(c+e*6)],DK); b=a+np.pi/4; e=np.array([np.sin(b),-np.cos(b)]); L([tuple(c),tuple(c+e*22)],4,DK)
    d.rectangle([464*k,0,624*k,512*k],fill=RED); d.rectangle([464*k,0,490*k,512*k],fill=DK); d.rectangle([600*k,0,624*k,512*k],fill=DK); L([(464,10),(624,10)],9); L([(464,502),(624,502)],9)
    for y in (150,186,326,362): L([(464,y),(624,y)],10)
    d.rectangle([640*k,0,896*k,512*k],fill=PG)
    for i,y in enumerate(range(20,500,24)): L([(646,y+3*np.sin(i)),(890,y-4*np.cos(i*2))],2,'#eed3b2')
    d.rectangle([912*k,0,960*k,512*k],fill=DK); d.rectangle([976*k,0,1024*k,512*k],fill=PG); return im.resize((1024,512),Image.LANCZOS)
RG=dict(cover=(4,444,2,510),spine=(468,620,2,510),page=(644,892,4,508),dark=(930,942,200,300),edge=(990,1010,200,300))
def slab(C,N,t,front,back,side,h=H,y0=0.,flipu=False):
    """断面の線 C(n,2)=(x,z) と向き N に厚み t をつけ、高さ h へ立てた板"""
    n=len(C); u=np.r_[0,np.cumsum(np.linalg.norm(np.diff(C,axis=0),axis=1))]; u/=u[-1]; A=C+N*t/2; B=C-N*t/2; O=[]; Nx=np.stack([N[:,0],0*N[:,0],N[:,1]],1)
    pt=lambda Q,y:np.stack([Q[:,0],np.full(n,y),Q[:,1]],1); lo,hi=y0,y0+h
    for Q,nr,r in ((A,Nx,front),(B,-Nx,back)):
        v=np.vstack([pt(Q,lo),pt(Q,hi)]); uv=np.vstack([np.c_[u,0*u+1],np.c_[u,0*u]]); O.append((v,quad(n),np.vstack([nr,nr]),uv,r))
    for y,s in ((hi,1),(lo,-1)): v=np.vstack([pt(A,y),pt(B,y)]); O.append((v,quad(n),np.tile([0,s,0.],(2*n,1)),np.tile([.5,.5],(2*n,1)),side))
    for i,s in ((0,-1),(-1,1)):
        g=C[1]-C[0] if i==0 else C[-1]-C[-2]; g=U(g)*s; v=np.array([[A[i,0],lo,A[i,1]],[B[i,0],lo,B[i,1]],[A[i,0],hi,A[i,1]],[B[i,0],hi,B[i,1]]]); O.append((v,np.array([[0,1,3],[0,3,2]]),np.tile([g[0],0,g[1]],(4,1)),np.tile([.5,.5],(4,1)),side))
    return O
def quad(n): i=np.arange(n-1); return np.vstack([np.stack([i,i+1,i+1+n],1),np.stack([i,i+1+n,i+n],1)])
def mesh(BACK=BACK,flat=False,shut=False):
    O=[]
    for m in (1,-1):
        d=np.array([m*np.cos(BACK),-np.sin(BACK)]); nn=np.array([m*np.sin(BACK),np.cos(BACK)]); o=np.array([m*SP/2,-1.]); C=o+d*np.linspace(0,W,2)[:,None]; O+=[(*q,.9) for q in slab(C,np.tile(nn,(2,1)),3.4,'cover','dark','dark')]
        # 紙：表紙の内側から、起き上がるように開いた何枚か
        g=np.array([m*(7. if shut else 5.),-6. if flat else -3.])
        for i,(a,w,b) in enumerate(((86,86,0),) if shut else ((4,86,0),) if flat else ((44,80,0),(52,79,10),(59,78,18),(66,76,24),(74,74,28))):
            t=np.linspace(0,1,9); ang=np.radians(a+(0 if shut else 10 if flat else 18)*(1-t)**2+b*(1-t)*.5); st_=np.stack([m*np.cos(ang),-np.sin(ang)],1); P=g+np.r_[np.zeros((1,2)),np.cumsum((st_[1:]+st_[:-1])/2*w/8,0)]; T=U(np.gradient(P,axis=0)); N=np.stack([-T[:,1],T[:,0]],1)*m; N=N if N[4,1]>0 else -N; O+=[(*q,.55) for q in slab(P,N,2.4 if i else 13. if shut else 9. if flat else 5.,'page','page','edge',H-7,3.5)]
    a=np.linspace(-1,1,5); C=np.stack([a*SP/2,1.5*(1-a*a)],1); N=U(np.stack([a*.35,0*a+1],1)); O+=[(*q,.9) for q in slab(C,N,4.,'spine','dark','dark')]
    return O
def write(out,nm='lilica_book',**k):
    art().save(out+'/lilica_book.png'); V=[];F=[];N=[];T=[];T1=[];C=[];o=0
    for v,f,n,uv,r,ol in mesh(**k):
        c=np.cross(v[f[:,1]]-v[f[:,0]],v[f[:,2]]-v[f[:,0]]); f=np.where(((c*n[f[:,0]]).sum(1)<0)[:,None],f[:,::-1],f); x0,x1,y0,y1=RG[r]; pg=r in('page','edge'); V.append(v*SC);N.append(n);F.append(f+o);o+=len(v); T.append(np.stack([(x0+uv[:,0]*(x1-x0))/1024,(y0+uv[:,1]*(y1-y0))/512],1)); T1.append(np.tile([-.05,0.],(len(v),1))); C.append(np.tile([*(lin(hx('#d4ab92')) if pg else lin(hx('#a5748a'))),ol/2],(len(v),1)))
    V,N,T,T1,C=[np.concatenate(q).astype('<f4') for q in (V,N,T,T1,C)]; F=np.concatenate(F).astype('<u4').reshape(-1); buf=bytearray(); vw=[];ac=[]
    for a,ty,ct,tg in ((V,'VEC3',5126,34962),(N,'VEC3',5126,34962),(T,'VEC2',5126,34962),(T1,'VEC2',5126,34962),(C,'VEC4',5126,34962),(F,'SCALAR',5125,34963)):
        vw.append(dict(buffer=0,byteOffset=len(buf),byteLength=a.nbytes,target=tg)); buf.extend(a.tobytes()); e=dict(bufferView=len(vw)-1,componentType=ct,count=len(a),type=ty)
        if len(ac)==0: e.update(min=a.min(0).tolist(),max=a.max(0).tolist())
        ac.append(e)
    G=dict(asset=dict(version='2.0'),scene=0,scenes=[dict(nodes=[0])],nodes=[dict(name='Book',mesh=0)],meshes=[dict(name='Book',primitives=[dict(attributes=dict(POSITION=0,NORMAL=1,TEXCOORD_0=2,TEXCOORD_1=3,COLOR_0=4),indices=5,material=0)])],materials=[dict(name='book')],buffers=[dict(byteLength=len(buf))],bufferViews=vw,accessors=ac); js=json.dumps(G).encode(); js+=b' '*(-len(js)%4)
    open(out+'/%s.glb'%nm,'wb').write(struct.pack('<III',0x46546C67,2,28+len(js)+len(buf))+struct.pack('<II',len(js),0x4E4F534A)+js+struct.pack('<II',len(buf),0x004E4942)+bytes(buf)); print('本の三角形',len(F)//3)
if __name__=='__main__': os.makedirs(sys.argv[1],exist_ok=True); write(sys.argv[1]); write(sys.argv[1],'lilica_book_flat',BACK=np.radians(6),flat=True); write(sys.argv[1],'lilica_book_shut',BACK=np.radians(88),shut=True,flat=True)   # 後のほうは、手のひらに載せて読む平らな形
