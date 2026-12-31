# リリカの全身を設定画と重ねる。引数なし=3方向（上から設定画、模型、重ね）、zoom top|mid|leg、angles、video 0〜3
import sys,os,numpy as np; import face,hair,hat,wear as W,view as V; from PIL import Image
o='/tmp/l2/bd%d'%os.getpid(); W.T=o+'_w_'; C=os.path.dirname(os.path.abspath(__file__))+'/../../concept/04_lilica_v2.png'
def head(): H=o+'_hair.png'; hair.texture(H); P=face.shape(); face.paint(P,face.CFG,o); hat.paint(o); hat.lens(o); return lambda y=0:face.scene(P,o,{},y)+[hair.neck(o+'_neck.png')]+hair.scene(H)+hat.scene(o)
st=W.st; HX=14.5   # 正面の絵では、頭が胴の中心より本人の左へ寄る
def twist(v):
    '''正面の絵の立ち方：腰から下の服が本人の右へ少し回り、上体は本人の左へ傾く'''
    z=v[:,2]; a=-W.YAW*st(180,260,z)*(1-.45*st(540,640,z)); c,s=np.cos(a),np.sin(a); return np.stack([v[:,0]*c+v[:,1]*s*1.+HX*st(520,700,z),v[:,1]*c-v[:,0]*s,z],1)
def pose(p,v,n):
    if p.name.split('-')[0] in ('leg','shaft','bcuff','foot','sole','bstrap','bstar','bstarn','btail','bloop','bstrapg','soleg'): return v-[2.5,0,0],n
    e=1e-2; w=twist(v); return w,(None if n is None else W.U(twist(v+n*e)-w))
VW=dict(front=(236.,0),side=(629.5,-90),back=(988.,180))
def cen(v,cx,cy): d=(cx-VW[v][0]); z=(924-cy-W.HOFF[2])*2; return dict(front=(d*2,0,z),side=(0,d*2,z),back=(-d*2,0,z))[v]
def main():
    B=W.build(); from core import tri; print('体の三角形',sum(len(tri(p.f)) for p in B)); HD=head(); B0=W.scene(B); s=Image.open(C).convert('RGB')
    def S(front=False):
        h=HD()
        if front:
            for q in h: q['v']=np.asarray(q['v'],float)+[HX*2,0,0]
        return V.Scene(h+(W.scene(B,pose) if front else B0))
    A=sys.argv
    if 'video' in A:
        os.makedirs('/tmp/l2/bf',exist_ok=True); Q=S(); [Q.shot(i*1.8,0,(0,0,-470),2050,(1080,1440),light=V.follow(i*1.8)).save('/tmp/l2/bf/%03d.png'%i) for i in (range(int(A[2]),200,4) if len(A)<4 else map(int,A[2:]))]; return
    if 'angles' in A:
        Q=S(); w=Image.new('RGB',(2800,1900)); [w.paste(Q.shot(y,p,(0,0,-470),2000,(700,950),light=V.follow(y)),(i%4*700,i//4*950)) for i,(y,p) in enumerate(((0,0),(-35,0),(40,0),(-70,8),(180,0),(145,0),(-140,15),(-30,-20)))]; w.save('/tmp/l2/bang.jpg',quality=90); return
    R=dict(top=(205,215),mid=(430,280),leg=(640,320),boot=(835,200),head=(150,300)); n=900 if 'zoom' in A else 1800
    b=R[A[-1]] if 'zoom' in A else (470,940); wd=n if 'zoom' in A else 800; I=Image.new('RGB',(wd*3,n*3)); off=dict(front=0,side=0,back=0)
    for i,v in enumerate(VW):
        cx=VW[v][0]+off[v]; h=b[1]; im=s.transform((wd,n),Image.EXTENT,(cx-h*wd/n/2,b[0]-h/2,cx+h*wd/n/2,b[0]+h/2),3,fillcolor=(255,240,222)); m=S(v=='front').shot(VW[v][1],0,cen(v,cx,b[0]),h*2,(wd,n),light=V.follow(VW[v][1])); [I.paste(q,(i*wd,k*n)) for k,q in enumerate((im,m,Image.blend(im,m,.5)))]
    I.save('/tmp/l2/body_%s.jpg'%(A[-1] if 'zoom' in A else 'all'),quality=90)
if __name__=='__main__': main()
