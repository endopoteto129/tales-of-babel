# レン本番モデル（Godot座標で設計 → Blender座標へ変換 → GLB）
import bpy, bmesh, math, sys
from mathutils import Vector
from mathutils.bvhtree import BVHTree
OUT = sys.argv[sys.argv.index("--")+1]

def B(x,y,z): return Vector((x,-z,y))          # Godot -> Blender
def G(v): return (v.x, v.z, -v.y)               # Blender -> Godot

for o in list(bpy.data.objects): bpy.data.objects.remove(o)
scene = bpy.context.scene
MATS = ["skin","hair","coat","inner","pants","boots","trim","belt","glove","face","eye"]
for n in MATS:
    if n not in bpy.data.materials: bpy.data.materials.new(n)

master = bmesh.new()
PART = master.verts.layers.int.new("part")
uvl = master.loops.layers.uv.new("UVMap")
PARTS = {}
def pid(name):
    if name not in PARTS: PARTS[name] = len(PARTS)+1
    return PARTS[name]

def eval_obj(obj):
    dg = bpy.context.evaluated_depsgraph_get()
    me = bpy.data.meshes.new_from_object(obj.evaluated_get(dg))
    bpy.data.objects.remove(obj)
    return me

def add_mesh(me, part, matfn, uvfn=None):
    p = pid(part)
    tmp = bmesh.new(); tmp.from_mesh(me)
    vmap = {}
    for v in tmp.verts:
        nv = master.verts.new(v.co); nv[PART] = p; vmap[v.index] = nv
    tmp.verts.index_update()
    for f in tmp.faces:
        try:
            nf = master.faces.new([vmap[v.index] for v in f.verts])
        except ValueError:
            continue
        c = Vector((0,0,0))
        for v in f.verts: c += v.co
        c /= len(f.verts)
        nf.material_index = MATS.index(matfn(G(c), f))
        nf.smooth = True
        if uvfn:
            for l in nf.loops: l[uvl].uv = uvfn(G(l.vert.co))
    tmp.free()

def skin_chain(pts, radii, sub=1, solid=0.0):
    me = bpy.data.meshes.new("c")
    me.from_pydata([B(*p) for p in pts], [(i,i+1) for i in range(len(pts)-1)], [])
    ob = bpy.data.objects.new("c", me); scene.collection.objects.link(ob)
    m = ob.modifiers.new("skin","SKIN")
    sv = me.skin_vertices[0].data
    for i,r in enumerate(radii):
        sv[i].radius = (r, r) if not isinstance(r, tuple) else r
    sv[0].use_root = True
    if sub: ob.modifiers.new("sub","SUBSURF").levels = sub
    return eval_obj(ob)

def grid_obj(verts, faces, solid=0.0, sub=0):
    me = bpy.data.meshes.new("g"); me.from_pydata(verts, [], faces)
    ob = bpy.data.objects.new("g", me); scene.collection.objects.link(ob)
    if sub: ob.modifiers.new("sub","SUBSURF").levels = sub
    if solid:
        s = ob.modifiers.new("sol","SOLIDIFY"); s.thickness = solid; s.offset = 1.0
    return eval_obj(ob)

def sm(a,b,x):
    t = max(0.0, min(1.0, (x-a)/(b-a))); return t*t*(3-2*t)

# ---------------- 胴体 ----------------
def torso_mat(c, f):
    x,y,z = c
    if y < 1.07: return "pants"
    if y > 1.555: return "skin"
    if z < 0:
        open_w = 0.035 + max(0.0, y-1.12)*0.22
        if abs(x) < open_w: return "inner"
        pass
    return "coat"
me = skin_chain([(0,0.92,0.0),(0,1.0,0),(0,1.14,0),(0,1.30,0),(0,1.45,0.005),(0,1.53,0.01),(0,1.60,0.01)],
                [(0.12,0.085),(0.16,0.10),(0.135,0.09),(0.165,0.105),(0.19,0.1),(0.07,0.06),(0.045,0.045)], sub=3)
add_mesh(me, "torso", torso_mat)

# ---------------- 脚 ----------------
for s in (-1,1):
    def leg_mat(c,f):
        y=c[1]
        if y < 0.385: return "boots"
        if y < 0.42: return "trim"
        return "pants"
    x = 0.095*s
    me = skin_chain([(x,0.99,0),(x*1.02,0.78,0),(x,0.50,0.0),(x,0.43,0.0),(x*0.97,0.40,0),(x*0.97,0.25,0.01),(x*0.97,0.08,0.0)],
                    [0.088,0.078,0.056,0.06,0.068,0.058,0.045])
    add_mesh(me, "leg_l" if s<0 else "leg_r", leg_mat)
    me = skin_chain([(x*0.97,0.07,0.01),(x*0.97,0.045,-0.07),(x*0.97,0.035,-0.15)],[(0.05,0.04),(0.048,0.035),(0.036,0.025)])
    add_mesh(me, "foot_l" if s<0 else "foot_r", lambda c,f: "boots")

# ---------------- 腕 ----------------
for s in (-1,1):
    x = 0.2*s
    def arm_mat(c,f):
        y=c[1]
        if y < 0.955: return "glove"
        if y < 1.0: return "trim"
        return "coat"
    me = skin_chain([(x*0.92,1.50,0),(x,1.40,0),(x,1.23,0.0),(x,1.10,0),(x,1.0,0),(x,0.975,0),(x,0.955,0)],
                    [0.056,0.054,0.047,0.05,0.047,0.056,0.036])
    add_mesh(me, "arm_l" if s<0 else "arm_r", arm_mat)
    me = skin_chain([(x,0.955,0),(x*1.0,0.92,-0.005),(x*1.0,0.875,-0.01)],[(0.025,0.038),(0.022,0.04),(0.018,0.03)])
    add_mesh(me, "hand_l" if s<0 else "hand_r", lambda c,f: "glove")
    # 親指
    me = skin_chain([(x*0.97,0.94,-0.025),(x*0.93,0.905,-0.04)],[0.013,0.009], sub=1)
    add_mesh(me, "hand_l" if s<0 else "hand_r", lambda c,f: "glove")

# ---------------- 首・頭 ----------------
me = skin_chain([(0,1.56,0.008),(0,1.69,0.005)],[0.047,0.044])
add_mesh(me, "neck", lambda c,f: "skin")
HC = (0.0, 1.775, 0.0)
hb = bmesh.new()
bmesh.ops.create_uvsphere(hb, u_segments=28, v_segments=20, radius=0.105)
for v in hb.verts:
    gx, gy, gz = G(v.co)
    gx *= 0.97; gy *= 1.03
    if gz > 0: gz *= 1.1
    if gy < 0:            # あご：前に向かって細く
        k = (-gy/0.118)
        gx *= 1.0 - 0.52*k**1.35
        if gz < 0: gz *= 1.0 - 0.18*k
        gz += -0.012*k
        gy *= 1.0
    if gz < 0 and gy > -0.02: gz *= 0.97   # 顔面を少し平らに
    v.co = B(gx+HC[0], gy+HC[1], gz+HC[2])
me = bpy.data.meshes.new("head"); hb.to_mesh(me)
head_bvh = BVHTree.FromBMesh(hb)
add_mesh(me, "head", lambda c,f: "skin")
for s in (-1,1):
    eb = bmesh.new(); bmesh.ops.create_uvsphere(eb, u_segments=10, v_segments=8, radius=0.022)
    for v in eb.verts:
        gx,gy,gz = G(v.co); v.co = B(gx*0.45 + 0.093*s, gy*1.2 + 1.765, gz*0.8 + 0.005)
    me = bpy.data.meshes.new("ear"); eb.to_mesh(me); add_mesh(me, "head", lambda c,f: "skin")

# 顔デカール（頭表面に沿わせた格子）
N = 28
fx0, fx1, fy0, fy1 = -0.1, 0.1, 1.66, 1.86
pts = {}
for i in range(N+1):
    for j in range(N+1):
        x = fx0 + (fx1-fx0)*i/N; y = fy1 - (fy1-fy0)*j/N
        hit = head_bvh.ray_cast(B(x,y,-0.5), B(0,0,1)-B(0,0,0))
        if hit[0] is not None:
            p = G(hit[0]); pts[(i,j)] = B(p[0], p[1], p[2]-0.0018)
verts=[]; idx={}
for k,v in pts.items(): idx[k]=len(verts); verts.append(v)
faces=[]
for i in range(N):
    for j in range(N):
        q=[(i,j),(i+1,j),(i+1,j+1),(i,j+1)]
        if all(k in idx for k in q): faces.append([idx[k] for k in q])
me = grid_obj(verts, faces)
add_mesh(me, "head", lambda c,f: "face", uvfn=lambda p: ((p[0]-fx0)/(fx1-fx0), 1.0-(fy1-p[1])/(fy1-fy0)))

# ---------------- 髪 ----------------
cb = bmesh.new(); bmesh.ops.create_uvsphere(cb, u_segments=28, v_segments=18, radius=0.116)
for v in cb.verts:
    gx,gy,gz = G(v.co); v.co = B(gx*0.98, gy*1.04 + 1.80, gz*1.03 + 0.012)
kill = [v for v in cb.verts if (G(v.co)[2] < -0.035 and G(v.co)[1] < 1.855) or G(v.co)[1] < 1.70 or (G(v.co)[1] < 1.76 and G(v.co)[2] < 0.03)]
bmesh.ops.delete(cb, geom=kill, context="VERTS")
me = bpy.data.meshes.new("cap"); cb.to_mesh(me)
me = grid_obj([v.co for v in me.vertices], [list(p.vertices) for p in me.polygons], solid=0.01)
add_mesh(me, "hair", lambda c,f: "hair")
def spike(root, d, L, r0, droop=0.0):
    d = Vector(d).normalized()
    r = Vector(root)
    p1 = r + d*L*0.5 + Vector((0,-droop,0))
    p2 = r + d*L + Vector((0,-droop*2.2,0))
    me = skin_chain([tuple(r), tuple(p1), tuple(p2)], [(r0, r0*0.55), (r0*0.62, r0*0.38), (0.003,0.003)])
    add_mesh(me, "hair", lambda c,f: "hair")
for (x,L,dx) in [(-0.06,0.08,-0.5),(-0.022,0.1,-0.15),(0.012,0.125,0.05),(0.05,0.09,0.45),(0.078,0.07,0.8),(-0.08,0.065,-0.8)]:
    spike((x, 1.875, -0.08 + abs(x)*0.25), (dx, -1.0, -0.45), L, 0.034, 0.004)
for i,(x,y,z,dx,dy,dz,L) in enumerate([
    (0,1.93,0.0, 0,0.55,0.8,0.15),(0.055,1.92,0.01, 0.6,0.5,0.7,0.14),(-0.055,1.92,0.01,-0.6,0.5,0.7,0.14),
    (0.03,1.90,0.06, 0.3,0.1,1,0.14),(-0.03,1.90,0.06,-0.3,0.1,1,0.14),(0,1.86,0.1, 0,-0.2,1,0.14),
    (0.07,1.84,0.08, 0.5,-0.3,1,0.13),(-0.07,1.84,0.08,-0.5,-0.3,1,0.13),(0.0,1.78,0.1, 0,-0.6,1,0.13),
    (0.05,1.76,0.09, 0.4,-0.7,0.9,0.11),(-0.05,1.76,0.09,-0.4,-0.7,0.9,0.11),
    (0.1,1.86,0.02, 1,0.3,0.6,0.08),(-0.1,1.86,0.02,-1,0.3,0.6,0.08),
    (0.105,1.81,0.04, 0.8,-0.7,0.6,0.08),(-0.105,1.81,0.04,-0.8,-0.7,0.6,0.08)]):
    spike((x,y,z),(dx,dy,dz),L*1.1,0.042,0.004)
for k in range(10):                    # 追加の房（後ろ上へ放射）
    a = math.radians(-80 + k*17.8)
    x = math.sin(a)*0.085; z = 0.03 + math.cos(a)*0.06
    spike((x, 1.89 - abs(math.sin(a))*0.05, z), (math.sin(a)*0.9, 0.25 - abs(math.sin(a))*0.5, 0.9), 0.13, 0.04, 0.004)
for s in (-1,1):                       # もみあげ
    spike((0.093*s,1.82,-0.035),(0.12*s,-1,-0.12),0.13,0.024)
    spike((0.075*s,1.86,-0.07),(0.35*s,-1,-0.3),0.12,0.026)

# ---------------- ロングコートの裾 ----------------
ROWS, COLS = 14, 14
def skirt_half(s):
    verts=[]; faces=[]
    for r in range(ROWS+1):
        t = r/ROWS
        y = 1.09 - t*0.70
        rx = 0.165 + t*0.17; rz = 0.115 + t*0.17
        a0 = math.radians(42 - t*8)    # 前の開き（裾ほど少し広い）
        a1 = math.radians(180 if y > 0.86 else 168)
        for c in range(COLS+1):
            a = a0 + (a1-a0)*c/COLS
            x = math.sin(a)*rx*s; z = -math.cos(a)*rz
            verts.append(B(x,y,z))
    for r in range(ROWS):
        for c in range(COLS):
            i = r*(COLS+1)+c
            q = [i, i+1, i+COLS+2, i+COLS+1]
            faces.append(q if s>0 else q[::-1])
    return grid_obj(verts, faces, solid=-0.012)
for s in (-1,1):
    me = skirt_half(s)
    add_mesh(me, "skirt_l" if s<0 else "skirt_r", lambda c,f: "trim" if c[1] < 0.415 else "coat")
# ベルト
me = skin_chain([(0,1.03,0),(0,1.085,0)],[(0.172,0.118),(0.168,0.114)], sub=1)
add_mesh(me, "belt", lambda c,f: "belt")
# 立ち襟
verts=[]; faces=[]; C=20
for r in range(3):
    y = 1.52 + r*0.06; rad = 0.072 + r*0.014
    for c in range(C+1):
        a = math.radians(35 + 290*c/C)
        verts.append(B(math.sin(a)*rad, y + (0.0 if r<2 else 0.02*(1-abs(math.cos(a)))) , -math.cos(a)*rad*0.95))
for r in range(2):
    for c in range(C):
        i=r*(C+1)+c; faces.append([i,i+1,i+C+2,i+C+1])
me = grid_obj(verts, faces, solid=-0.01)
add_mesh(me, "collar", lambda c,f: "coat")

# ---------------- アーマチュア ----------------
BONES = {  # name: (head, tail, parent)
 "pelvis": ((0,1.0,0),(0,1.08,0),None),
 "spine": ((0,1.08,0),(0,1.28,0),"pelvis"),
 "chest": ((0,1.28,0),(0,1.59,0),"spine"),
 "neck": ((0,1.59,0),(0,1.66,0),"chest"),
 "head": ((0,1.66,0),(0,1.90,0),"neck"),
 "skirt": ((0,1.05,0),(0,0.6,0),"pelvis"),
}
for s,n in ((-1,"l"),(1,"r")):
    BONES["leg_%s1"%n] = ((0.095*s,0.96,0),(0.095*s,0.50,0),"pelvis")
    BONES["leg_%s2"%n] = ((0.095*s,0.50,0),(0.095*s,0.05,0),"leg_%s1"%n)
    BONES["arm_%s1"%n] = ((0.2*s,1.50,0),(0.2*s,1.23,0),"chest")
    BONES["arm_%s2"%n] = ((0.2*s,1.23,0),(0.2*s,0.95,0),"arm_%s1"%n)
    BONES["arm_%s_hand"%n] = ((0.2*s,0.95,0),(0.2*s,0.87,0),"arm_%s2"%n)
ad = bpy.data.armatures.new("Rig"); arm = bpy.data.objects.new("Rig", ad); scene.collection.objects.link(arm)
bpy.context.view_layer.objects.active = arm
bpy.ops.object.mode_set(mode="EDIT")
for n,(h,t,p) in BONES.items():
    b = ad.edit_bones.new(n); b.head = B(*h); b.tail = B(*t); b.roll = 0
for n,(h,t,p) in BONES.items():
    if p: ad.edit_bones[n].parent = ad.edit_bones[p]
bpy.ops.object.mode_set(mode="OBJECT")

# ---------------- ウェイト ----------------
names = list(BONES.keys())
DL = master.verts.layers.deform.verify()
inv = {v:k for k,v in PARTS.items()}
def wts(part, p):
    x,y,z = p
    w = {}
    def blend(a, b, lo, hi, val):   # val<lo -> a, >hi -> b
        k = sm(lo, hi, val); w[a] = w.get(a,0)+1-k; w[b] = w.get(b,0)+k
    if part == "torso":
        if y < 1.17: blend("pelvis","spine",1.04,1.12,y)
        elif y < 1.43: blend("spine","chest",1.22,1.32,y)
        else: blend("chest","neck",1.55,1.61,y)
        sh = sm(0.12,0.19,abs(x))*sm(1.36,1.46,y)*0.45
        if sh>0:
            for k in w: w[k]*= (1-sh)
            w["arm_l1" if x<0 else "arm_r1"] = sh
    elif part.startswith("leg") or part.startswith("foot"):
        n = part[-1]
        if part.startswith("foot"): w["leg_%s2"%n]=1
        elif y > 0.75: blend("leg_%s1"%n, "pelvis", 0.88, 0.99, y)
        else: blend("leg_%s2"%n, "leg_%s1"%n, 0.46, 0.55, y)
    elif part.startswith("arm") or part.startswith("hand"):
        n = part[-1]
        if part.startswith("hand"): w["arm_%s_hand"%n]=1
        elif y > 1.1: blend("arm_%s2"%n, "arm_%s1"%n, 1.19, 1.27, y)
        else: blend("arm_%s_hand"%n, "arm_%s2"%n, 0.95, 0.985, y)
    elif part in ("head","hair"): w["head"]=1
    elif part == "neck": blend("neck","head",1.64,1.69,y)
    elif part == "collar": blend("chest","neck",1.55,1.62,y)
    elif part == "belt": w["pelvis"]=1
    elif part.startswith("skirt"):
        n = part[-1]
        top = sm(1.02, 0.92, y)          # 0 at waist -> 1 below
        frontness = sm(0.0, -0.12, z)    # 前の裾ほど脚に追従
        legw = top * (0.35 + 0.45*frontness) * sm(1.0, 0.6, y)
        w["pelvis"] = 1-top
        w["skirt"] = top*(1-legw/max(top,1e-4)) if top>0 else 0
        w["leg_%s1"%n] = legw
    tot = sum(w.values()) or 1
    return {k:v/tot for k,v in w.items() if v/tot > 0.001}
for v in master.verts:
    part = inv[v[PART]]
    for b,val in wts(part, G(v.co)).items():
        v[DL][names.index(b)] = val

me = bpy.data.meshes.new("RenMesh"); master.to_mesh(me)
ob = bpy.data.objects.new("Ren", me); scene.collection.objects.link(ob)
for n in MATS: me.materials.append(bpy.data.materials[n])
for n in names: ob.vertex_groups.new(name=n)
ob.parent = arm
mod = ob.modifiers.new("arm","ARMATURE"); mod.object = arm
print("verts", len(me.vertices), "faces", len(me.polygons))
bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", export_skins=True, export_animations=False, export_yup=True)
