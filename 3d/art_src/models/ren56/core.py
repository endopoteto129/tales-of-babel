# 部品メッシュ（numpy）と、確認用のセル調レンダー（bpy/Cycles）
# 単位は「頭部5方向図のピクセル」：x=本人の左+, y=前方+, z=あご先から上+
import numpy as np

class Part:
    def __init__(s, name, v, f, mat, uv=None, n=None, ol=1.0):
        s.name=name; s.v=np.asarray(v,float); s.f=[tuple(int(i) for i in q) for q in f]; s.mat=mat
        s.uv=None if uv is None else np.asarray(uv,float)   # 頂点ごと
        s.n=n; s.ol=ol

def tri(f):
    o=[]
    for q in f:
        for k in range(1,len(q)-1): o.append((q[0],q[k],q[k+1]))
    return np.array(o)

def normals(v,f):
    t=tri(f); a,b,c=v[t[:,0]],v[t[:,1]],v[t[:,2]]
    fn=np.cross(b-a,c-a); n=np.zeros_like(v)
    for k in range(3): np.add.at(n,t[:,k],fn)
    return n/np.maximum(np.linalg.norm(n,axis=1,keepdims=True),1e-9)

def interp(tab):
    t=np.array(sorted(tab)); 
    from scipy.interpolate import PchipInterpolator
    p=PchipInterpolator(t[:,0],t[:,1],extrapolate=False)
    return lambda z: p(np.clip(z,t[0,0],t[-1,0]))

def marching(occ, origin, step, level=0.5):
    from skimage.measure import marching_cubes
    v,f,n,_=marching_cubes(occ,level)
    v=v*step+np.array(origin)
    return v,f[:,::-1]

def simplify(v,f,target):
    import bpy,bmesh
    me=bpy.data.meshes.new('t'); me.from_pydata(v.tolist(),[],[tuple(map(int,q)) for q in f]); ob=bpy.data.objects.new('t',me)
    bpy.context.collection.objects.link(ob)
    m=ob.modifiers.new('d','DECIMATE'); m.ratio=min(1.0,target/max(len(f),1)); m.use_symmetry=False
    dg=bpy.context.evaluated_depsgraph_get(); e=ob.evaluated_get(dg).to_mesh()
    vv=np.array([x.co[:] for x in e.vertices]); ff=[tuple(p.vertices) for p in e.polygons]
    bpy.data.objects.remove(ob); return vv,ff
