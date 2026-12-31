# 顔の glb(3d/art_src/models/ren56/rig.py が書き出す <名前>56_face.glb)を、ゲーム用の小さな _face.bin にする
# 使い方: python3 pack_faces.py 入力.glb 出力_face.bin   中身は Godot の var_to_bytes と同じ並び + deflate
import json, os, struct, sys, zlib
import numpy as np

def pad(b): return b + b"\0" * (-len(b) % 4)
def enc(v):   # Godot 4 の Variant の書き方(必要な型だけ)
    if isinstance(v, str): b = v.encode(); return struct.pack("<II", 4, len(b)) + pad(b)
    if isinstance(v, dict): return struct.pack("<II", 27, len(v)) + b"".join(enc(k) + enc(x) for k, x in v.items())
    if isinstance(v, list): return struct.pack("<II", 28, len(v)) + b"".join(map(enc, v))
    if v.ndim == 1: return struct.pack("<II", 30, len(v)) + v.astype("<i4").tobytes()
    return struct.pack("<II", 35 if v.shape[1] == 2 else 36, len(v)) + v.astype("<f4").tobytes()

def main(src, dst):
    b = open(src, "rb").read(); n = struct.unpack("<I", b[12:16])[0]; j = json.loads(b[20:20 + n]); B = b[28 + n:]
    def acc(i):
        a = j["accessors"][i]; k = {"SCALAR": 1, "VEC2": 2, "VEC3": 3}[a["type"]]; t = {5126: "<f4", 5123: "<u2", 5125: "<u4", 5121: "u1"}[a["componentType"]]
        out = np.zeros((a["count"], k), "f4" if t == "<f4" else "i8")
        if "bufferView" in a:
            v = j["bufferViews"][a["bufferView"]]; assert not v.get("byteStride")
            out[:] = np.frombuffer(B, t, a["count"] * k, v.get("byteOffset", 0) + a.get("byteOffset", 0)).reshape(-1, k)
        if "sparse" in a:
            s = a["sparse"]; vi = j["bufferViews"][s["indices"]["bufferView"]]; vv = j["bufferViews"][s["values"]["bufferView"]]
            ix = np.frombuffer(B, {5123: "<u2", 5125: "<u4", 5121: "u1"}[s["indices"]["componentType"]], s["count"], vi.get("byteOffset", 0) + s["indices"].get("byteOffset", 0))
            out[ix] = np.frombuffer(B, t, s["count"] * k, vv.get("byteOffset", 0) + s["values"].get("byteOffset", 0)).reshape(-1, k)
        return out
    r = lambda a, q: np.round(a.astype("f8") * q) / q      # 小数をそろえて縮みやすくする(位置は約4μm)
    m = j["meshes"][0]; surfs = []
    for node in j["nodes"]: assert not any(k in node for k in ("translation", "rotation", "scale", "matrix")), node
    for p in m["primitives"]:
        A = p["attributes"]; idx = acc(p["indices"])[:, 0].reshape(-1, 3)[:, [0, 2, 1]].reshape(-1)   # glTF と Godot は面の向きが逆
        mv = []
        for t in p["targets"]:
            d = acc(t["POSITION"]); w = np.where(np.abs(d).max(1) > 2e-6)[0]; mv.append([w, r(d[w], 262144)])
        surfs.append({"name": j["materials"][p["material"]]["name"], "pos": r(acc(A["POSITION"]), 262144), "nrm": r(acc(A["NORMAL"]), 1024), "uv": r(acc(A["TEXCOORD_0"]), 16384), "idx": idx, "moves": mv})
    d = {"names": m["extras"]["targetNames"], "surfs": surfs}; f = src.replace("_face.glb", "_fmap.npy")
    if os.path.exists(f): d["map"] = np.load(f)   # 骨の座標 -> 頭の単位
    raw = enc(d)
    z = zlib.compress(raw, 9); open(dst, "wb").write(struct.pack("<I", len(raw)) + z); print(dst, len(raw), len(z))

main(*sys.argv[1:3])
