# 速い確認用の描画（ModernGL）。部品を何方向からでも撮り、設定画と同じ縮尺で並べたり重ねたりする
# 座標は頭の単位（あご先 z=0、x=本人の左、y=前、設定画の1画素=2.11）。xvfb-run -a python3 … で動かす
import numpy as np, moderngl
from PIL import Image
VS='''#version 330
uniform mat3 R; uniform vec3 C; uniform vec2 S; uniform float ol; uniform vec4 pk; uniform vec3 aw; in vec3 p; in vec3 n; in vec2 uv; in vec4 col; in float w; in vec3 a0; in vec3 a1; in vec3 a2; out vec3 A0; out vec3 A1; out vec3 A2; uniform float tight; out vec3 N; out vec2 T; out vec4 K; 
void main(){ vec3 q=R*(p-C); vec3 m=R*n; vec3 ex=normalize(m+1e-6)*ol*w*(1.+pk.y*tight); q+=ex; N=m; vec3 e=vec3(ex.xz*pk.x,0.); A0=a0+e; A1=a1+e; A2=a2+e; T=uv; K=col; gl_Position=vec4(q.x*S.x,q.z*S.y,q.y*.0016+(ol>0.?.004+col.a*.0016:0.),1.); }'''
FS='''#version 330
uniform sampler2D tex; uniform int mode; uniform vec3 L; uniform vec3 ink; uniform vec3 sh; uniform float th; uniform float soft; uniform float bias; uniform vec3 aw; uniform sampler2D t0; uniform sampler2D t1; uniform sampler2D t2; in vec3 A0; in vec3 A1; in vec3 A2; uniform float tight; in vec3 N; in vec2 T; in vec4 K; out vec4 o;
uniform vec4 pk; 
void main(){ if(!gl_FrontFacing&&mode==0&&pk.z>9.) discard;
 vec4 q0=texture(t0,A0.xy),q1=texture(t1,A1.xy),q2=texture(t2,A2.xy); vec4 q=aw.x>=max(aw.y,aw.z)?q0:aw.y>=aw.z?q1:q2; float w=max(aw.x,max(aw.y,aw.z)); float fc=aw.x>=max(aw.y,aw.z)?A0.z:aw.y>=aw.z?A1.z:A2.z; fc=max(smoothstep(.25,.55,fc),tight);
 if(pk.z>.5&&tight>.5&&q.a<.5) discard;   // 設定画で髪のない所は切り抜く
 if(mode==1){ if(gl_FrontFacing||(K.a<-.001&&tight>.5&&q.a<.5)) discard; o=vec4(tight>.5&&(pk.z>.5||pk.w>.5&&q.a>.5)?q.rgb:ink,1); gl_FragDepth=gl_FragCoord.z; return; }
 vec4 c=texture(tex,vec2(T.x,1.-T.y))*vec4(K.rgb,1); if(mode==2){ if(c.a<.02) discard; o=c; gl_FragDepth=gl_FragCoord.z-bias; return; }
 float l=1.; vec3 n=normalize(N); if(!gl_FrontFacing) n=-n; l=smoothstep(th-soft,th+soft,dot(n,L)-K.a); vec3 s=mix(sh,vec3(1),l); if(!gl_FrontFacing&&mode!=3) s=sh*.8;
 if(c.a<.4) discard; o=vec4(mix(c.rgb*s,q.rgb,(pk.z>.5?(tight>.5?step(.5,q.a):smoothstep(.7,.9,q.a)):q.a)*fc*smoothstep(.2,.8,w)),1); gl_FragDepth=gl_FragCoord.z-bias; }'''
_c=None
def ctx():
    global _c
    if _c is None: _c=moderngl.create_standalone_context(); _c.P=_c.program(VS,FS); _c.T={}; _c.F={}
    return _c
def tex(c,t):
    k=id(t)
    if k not in c.T:
        im=t if isinstance(t,Image.Image) else Image.open(t) if isinstance(t,str) else Image.new('RGBA',(4,4),tuple(int(v) for v in t)); im=im.convert('RGBA').transpose(Image.FLIP_TOP_BOTTOM); x=c.texture(im.size,4,im.tobytes()); x.build_mipmaps(); x.anisotropy=8; c.T[k]=(x,t)
    return c.T[k][0]
def normals(v,f):
    fn=np.cross(v[f[:,1]]-v[f[:,0]],v[f[:,2]]-v[f[:,0]]); n=np.zeros_like(v); [np.add.at(n,f[:,k],fn) for k in range(3)]; return n/np.maximum(np.linalg.norm(n,axis=1,keepdims=True),1e-9)
class Scene:
    """parts: dict(v,f,uv=None,n=None,tex=絵か色,ol=線の太さ(頂点ごと可),sh=影の掛け率,th,soft,mode=0/2(透ける絵)/3(両面),order,bias)"""
    def __init__(s,parts,ink=(.10,.05,.05)):
        c=s.c=ctx(); s.P=[]; s.ink=ink
        for p in sorted(parts,key=lambda p:p.get('order',0)):
            v=np.asarray(p['v'],float); f=np.asarray(p['f'],int); n=p.get('n'); n=normals(v,f) if n is None else n; g=normals(v,f); uv=p.get('uv'); uv=np.zeros((len(v),2)) if uv is None else uv; k=np.ones((len(v),4)); k[:,3]=0
            if p.get('col') is not None: k[:,:3]=p['col']
            if p.get('ao') is not None: k[:,3]=p['ao']
            pj=p.get('proj'); au=np.hstack(pj['uv']) if pj else np.zeros((len(v),9)); w=np.broadcast_to(np.asarray(p.get('ol',0.),float),(len(v),)); mk=lambda nn:c.vertex_array(c.P,[(c.buffer(np.hstack([v,nn,uv,k,w[:,None],au]).astype('f4').tobytes()),'3f 3f 2f 4f 1f 3f 3f 3f','p','n','uv','col','w','a0','a1','a2')],c.buffer(f.astype('i4').tobytes()),skip_errors=True)
            va=mk(n); k[:,3]=p.get('back',0.)   # back=線だけを奥へ下げる量
            s.P.append((p,va,mk(g) if w.max()>0 else None,tex(c,p.get('tex',(200,200,200)))))
    def shot(s,yaw=0,pitch=0,cx=(0,0,100),h=360,res=(700,700),light=(-.35,.75,.62),bg=(1,.94,.87),ss=2):
        """yaw 0=正面, 90=本人の左を見る, 180=後ろ。h=写す縦の範囲"""
        c=s.c; W,H=res[0]*ss,res[1]*ss; k=(W,H)
        if k not in c.F: c.F[k]=c.framebuffer([c.texture((W,H),4)],c.depth_texture((W,H)))
        fb=c.F[k]; fb.use(); fb.clear(*bg,1.); a,b=np.radians(yaw),np.radians(pitch); fw=np.array([np.sin(a)*np.cos(b),np.cos(a)*np.cos(b),np.sin(b)]); rt=np.array([-np.cos(a),np.sin(a),0])*-1; up=np.cross(rt,fw)*1.; up=up if up[2]>0 else -up
        R=np.stack([rt,-fw,up]); P=c.P; P['R'].write(R.T.astype('f4').tobytes()); P['C'].value=tuple(map(float,cx)); P['S'].value=(2/h*H/W,2/h); L=np.array([light[0]*rt[0],light[0]*rt[1],0])*0+rt*light[0]*-1*0
        L=np.array(light,float); L/=np.linalg.norm(L); P['L'].value=tuple((R@L*0+ (R@L)).tolist()); c.front_face='cw'; c.enable(moderngl.DEPTH_TEST); c.disable(moderngl.CULL_FACE); c.enable(moderngl.BLEND); c.blend_func=moderngl.SRC_ALPHA,moderngl.ONE_MINUS_SRC_ALPHA
        for p,va,vo,t in s.P:
            pj=p.get('proj'); P['tight'].value=float(pj['tight']) if pj else 0.; P['aw'].value=tuple(pj['w']) if pj else (0,0,0); P['pk'].value=(1/pj['h'],pj.get('wide',0.),pj.get('cut',0.),pj.get('line',0.)) if pj else (0,0,0,0)
            if pj: [tex(c,g).use(i+1) for i,g in enumerate(pj['img'])]
            t.use(0); [P.get('t%d'%i,None).__setattr__('value',i+1) for i in range(3)]; P['mode'].value=p.get('mode',0); P['ol'].value=0.; P['sh'].value=tuple(p.get('sh',(.8,.7,.75))); P['th'].value=p.get('th',0.); P['soft'].value=p.get('soft',.02); P['bias'].value=p.get('bias',0.)*.0008; va.render()
            if vo: P['mode'].value=1; P['ol'].value=1.; P['ink'].value=tuple(p.get('ink',s.ink)); vo.render()
        im=Image.frombytes('RGBA',(W,H),fb.read(components=4)).transpose(Image.FLIP_TOP_BOTTOM).convert('RGB'); return im.resize(res,Image.LANCZOS) if ss>1 else im
def follow(yaw,l=(-.35,.75,.62)):   # カメラと一緒に回る光（後ろ姿も明るく見える）
    a=np.radians(yaw); return (l[0]*np.cos(a)+l[1]*np.sin(a),l[1]*np.cos(a)-l[0]*np.sin(a),l[2])
U=2.11
import os; SHEET=os.path.dirname(os.path.abspath(__file__))+'/../../concept/02_ren.png'
AT=dict(front=(275.,151.5,0),side=(648.,150.5,90),back=(978.,151.5,180))   # あご先の画素と向き。side の横の0は顎の前端（y=CHIN）
CHIN=87.
def sheet(view,box,res):
    """box=(横の中心,縦の中心,縦の範囲)、頭の単位。設定画の同じ範囲を切り出す"""
    s=Image.open(SHEET).convert('RGB'); x0,y0,_=AT[view]; h=box[2]/U; w=h*res[0]/res[1]; cx=x0+box[0]/U; cy=y0-box[1]/U; return s.transform(res,Image.EXTENT,(cx-w/2,cy-h/2,cx+w/2,cy+h/2),Image.BICUBIC,fillcolor=(255,240,222))
def cam(view,box):   # sheet と同じ範囲を写す shot の引数
    y=AT[view][2]; c={'front':(box[0],0,box[1]),'side':(0,CHIN+box[0],box[1]),'back':(-box[0],0,box[1])}[view]; return dict(yaw={'front':0,'side':-90,'back':180}[view],cx=c,h=box[2])
def compare(S,out,views=(('front',(0,95,230)),('side',(-60,95,230)),('back',(0,95,230))),res=(560,560),roll=True):
    W=Image.new('RGB',(res[0]*len(views),res[1]*3))
    for i,(v,b) in enumerate(views):
        a=sheet(v,b,res); a=a.rotate(-4.6,Image.BICUBIC,center=(res[0]/2-b[0]*res[1]/b[2],res[1]/2+b[1]*res[1]/b[2]),fillcolor=(255,240,222)) if v=='front' and roll else a
        m=S.shot(**cam(v,b),res=res); W.paste(a,(i*res[0],0)); W.paste(m,(i*res[0],res[1])); W.paste(Image.blend(a,m,.5),(i*res[0],res[1]*2))
    W.save(out,quality=90)
