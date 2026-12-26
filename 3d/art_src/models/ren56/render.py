import bpy, numpy as np, math
from core import normals
def srgb(h):
    c=[int(h[i:i+2],16)/255 for i in (1,3,5)]
    return tuple((x/12.92 if x<=0.04045 else ((x+0.055)/1.055)**2.4) for x in c)+(1,)
LN=[]
def reset():
    LN.clear()
    bpy.ops.wm.read_factory_settings(use_empty=True)
def toon(name, spec, light):
    m=bpy.data.materials.new(name); m.use_nodes=True; nt=m.node_tree; nt.nodes.clear()
    N=nt.nodes.new; L=nt.links.new
    out=N('ShaderNodeOutputMaterial'); em=N('ShaderNodeEmission'); L(em.outputs[0],out.inputs[0])
    geo=N('ShaderNodeNewGeometry'); dot=N('ShaderNodeVectorMath'); dot.operation='DOT_PRODUCT'
    L(geo.outputs['Normal'],dot.inputs[0]); LN.append((dot,light))
    st=N('ShaderNodeMapRange'); st.inputs[1].default_value=spec.get('th',0.0)-0.02; st.inputs[2].default_value=spec.get('th',0.0)+0.02; L(dot.outputs['Value'],st.inputs[0])
    mix=N('ShaderNodeMix'); mix.data_type='RGBA'; L(st.outputs[0],mix.inputs[0])
    if 'tex' in spec:
        img=bpy.data.images.load(spec['tex'],check_existing=True); t=N('ShaderNodeTexImage'); t.image=img
        mul=N('ShaderNodeMix'); mul.data_type='RGBA'; mul.blend_type='MULTIPLY'; mul.inputs[0].default_value=1; L(t.outputs[0],mul.inputs[6]); mul.inputs[7].default_value=srgb(spec.get('mul','#b8a0b0'))
        L(mul.outputs[2],mix.inputs[6]); L(t.outputs[0],mix.inputs[7])
    else:
        mix.inputs[6].default_value=srgb(spec['shade']); mix.inputs[7].default_value=srgb(spec['base'])
    L(mix.outputs[2],em.inputs[0]); return m
def ink(col='#15101c'):
    m=bpy.data.materials.new('ink'); m.use_nodes=True; nt=m.node_tree; nt.nodes.clear(); N=nt.nodes.new; L=nt.links.new
    out=N('ShaderNodeOutputMaterial'); em=N('ShaderNodeEmission'); em.inputs[0].default_value=srgb(col); tr=N('ShaderNodeBsdfTransparent'); mx=N('ShaderNodeMixShader'); g=N('ShaderNodeNewGeometry')
    L(g.outputs['Backfacing'],mx.inputs[0]); L(em.outputs[0],mx.inputs[1]); L(tr.outputs[0],mx.inputs[2]); L(mx.outputs[0],out.inputs[0]); return m
def add(p, mats, ol, inkm):
    v=p.v.copy(); n=p.n if p.n is not None else normals(p.v,p.f)
    def mk(nm,vv,ff,m,nn):
        me=bpy.data.meshes.new(nm); me.from_pydata([(a,-b,c) for a,b,c in vv.tolist()],[],[q[::-1] for q in ff]); me.materials.append(m)
        if p.uv is not None:
            ul=me.uv_layers.new(); vi=np.empty(len(me.loops),int); me.loops.foreach_get('vertex_index',vi); ul.data.foreach_set('uv',p.uv[vi].ravel())
        me.polygons.foreach_set('use_smooth',[True]*len(me.polygons))
        me.normals_split_custom_set_from_vertices([(a,-b,c) for a,b,c in nn.tolist()])
        bpy.context.collection.objects.link(bpy.data.objects.new(nm,me))
    mk(p.name,v,p.f,mats[p.mat+'_sh'] if getattr(p,'th',None) and p.mat+'_sh' in mats else mats[p.mat],n)
    if ol>0 and p.ol>0:
        g=normals(p.v,p.f); mk(p.name+'_ol',v+g*ol*p.ol*(getattr(p,'olw',np.ones(len(v)))[:,None]),[q[::-1] for q in p.f],inkm,-g)
def shot(path,center,height,yaw,res=(900,900),samples=6,bg='#e2e6f0',pitch=0):
    # yaw 0=正面, 90=本人の左を見る, 180=背面。pitch 正=見下ろし、負=見上げ（度）
    sc=bpy.context.scene; sc.render.engine='CYCLES'; sc.cycles.device='CPU'; sc.cycles.samples=samples; sc.cycles.max_bounces=0; sc.cycles.transparent_max_bounces=24; sc.cycles.use_denoising=False; sc.render.use_persistent_data=True
    sc.view_settings.view_transform='Standard'; sc.render.resolution_x,sc.render.resolution_y=res
    if not sc.world: sc.world=bpy.data.worlds.new('w')
    sc.world.use_nodes=True; sc.world.node_tree.nodes['Background'].inputs[0].default_value=srgb(bg)
    cam=sc.camera
    if not cam:
        cam=bpy.data.objects.new('c',bpy.data.cameras.new('c')); bpy.context.collection.objects.link(cam); sc.camera=cam
    cam.data.type='ORTHO'; cam.data.ortho_scale=height*max(1,res[0]/res[1]); cam.data.clip_end=5000
    a=math.radians(yaw); d=(math.sin(a),-math.cos(a)); c=(center[0],-center[1],center[2])
    for dn,l in LN: dn.inputs[1].default_value=(l[0]*math.cos(a)-l[1]*math.sin(a),l[0]*math.sin(a)+l[1]*math.cos(a),l[2])   # 比較用：光をカメラと一緒に回す
    e=math.radians(pitch); cam.location=(c[0]+d[0]*2000*math.cos(e),c[1]+d[1]*2000*math.cos(e),c[2]+2000*math.sin(e)); cam.rotation_euler=(math.pi/2-e,0,a)
    sc.render.filepath=path; bpy.ops.render.render(write_still=True)
