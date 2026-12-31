# 全身を設定画と重ねて差を測る。body.py=3方向の比較（設定画・模型・差）、body.py video 0〜3=一周動画のコマ、body.py zoom 名前=部分の拡大
import view as V,face,hair,wear as W,sys,os,pickle,numpy as np; from PIL import Image,ImageOps
from scipy import ndimage as N
o='/tmp/r2/b%d'%os.getpid(); W.T=o+'_t_'; S0=2.; VIEWS=dict(front=(-105,540),side=(-150,420),back=(-105,540))   # 横の中心（頭の単位）と幅（画素）
def head():
    f='/tmp/r2/face.pkl'; P=pickle.load(open(f,'rb')) if os.path.exists(f) else face.shape(); face.paint(P,face.CFG,o); hair.texture(o+'_hair.png'); return P
def scene(P=None): P=P or head(); B=W.build(); scene.tri=sum(len(W.tri(p.f)) for p in B) if hasattr(W,'tri') else 0; return V.Scene(tilt(face.scene(P,o)+hair.scene(o+'_hair.png'))+W.scene(B))
def tilt(H,a=np.radians(-4.6)):
    '''設定画の立ち姿と同じだけ、頭をかしげる（あご先が軸）'''
    R=np.array([[np.cos(a),0,np.sin(a)],[0,1,0],[-np.sin(a),0,np.cos(a)]])
    for p in H:
        p['v']=np.asarray(p['v'],float)@R.T
        if p.get('n') is not None: p['n']=np.asarray(p['n'],float)@R.T
    return H
def art(v,box,res):   # 後ろ姿は首が見えないので、胴の中心を合わせる
    if v=='back': box=(box[0]-18,)+tuple(box[1:])
    return V.sheet(v,box,res)
def shot(S,v,box,res): return (ImageOps.mirror if v=='back' else lambda i:i)(S.shot(**V.cam(v,(-box[0],)+tuple(box[1:]) if v=='back' else box),res=res,light=V.follow({'front':0,'side':-90,'back':180}[v])))
def cls(im):
    """0=背景 1=紺 2=赤 3=明るい布と肌 4=茶と黒"""
    a=np.asarray(im.convert('RGB'),float); r,g,b=np.moveaxis(a,-1,0); mx,mn=a.max(-1),a.min(-1); lite=(mn>214)&(mx-mn<46); lab,_=N.label(lite); sz=np.bincount(lab.ravel()); e=np.unique(np.r_[lab[0],lab[:,0],lab[:,-1]]); big=np.nonzero(sz>400)[0]; bg=np.isin(lab,np.union1d(e,big))&(lab>0)
    o=np.full(r.shape,4); o[(b>r*1.06)&(b>45)]=1; o[(r>95)&(g<r*.42)]=2; o[(r>165)&(g>105)]=3; o[bg]=0; return o
def over(A,B):
    a,b=cls(A),cls(B); o=np.full(a.shape+(3,),255,'uint8'); s=(a>0)&(b>0); o[s]=(200,200,200); C={1:(90,90,150),2:(190,90,90),3:(240,215,180),4:(120,95,85)}
    for k,c in C.items(): o[s&(a==k)&(b==k)]=c
    o[s&(a!=b)]=(255,170,0); o[(a>0)&(b==0)]=(230,0,0); o[(a==0)&(b>0)]=(0,60,255); return Image.fromarray(o),round(100*s.sum()/((a>0)|(b>0)).sum(),1)
Z=dict(top=(-250,560),mid=(-620,560),leg=(-1100,640),foot=(-1450,420))
if __name__=='__main__':
    S=scene(); print('体の三角形',scene.tri)
    if 'video' in sys.argv:
        if len(sys.argv)>3: [S.shot(i*1.8,0,(0,0,-685),2080,(1080,1440),light=V.follow(i*1.8)).save('/tmp/r2/fb/%03d.png'%i) for i in map(int,sys.argv[2:])]; sys.exit()
        os.makedirs('/tmp/r2/fb',exist_ok=True)
        for i in range(int(sys.argv[-1]),200,4): S.shot(i*1.8,0,(0,0,-685),2080,(1080,1440),light=V.follow(i*1.8)).save('/tmp/r2/fb/%03d.png'%i)
    elif 'zoom' in sys.argv:
        cz,h=Z[sys.argv[-1]]; R=(700,700); I=Image.new('RGB',(2100,2100)); [I.paste(im,(i*700,j*700)) for i,(v,(cx,_)) in enumerate(VIEWS.items()) for j,im in enumerate((lambda A,B:(A,B,over(A,B)[0]))(art(v,(cx,cz,h),R),shot(S,v,(cx,cz,h),R)))]; I.save('/tmp/r2/bz_%s.png'%sys.argv[-1])
    else:
        I=Image.new('RGB',(1000,2160),(255,240,222)); I=Image.new('RGB',(3000,2080)); x=0
        for v,(cx,w) in VIEWS.items():
            b=(cx,-685,2080); R=(w*1000//520,2000); A,B=art(v,b,R),shot(S,v,b,R); D,q=over(A,B); print(v,q); w2=R[0]//2
            for im in (A,B,D): I.paste(im.resize((w2//1,1000)),(x%3000,x//3000*1040)); x+=w2 if x%3000+2*w2<=3000 else 3000-x%3000
        I.save('/tmp/r2/body.png')
