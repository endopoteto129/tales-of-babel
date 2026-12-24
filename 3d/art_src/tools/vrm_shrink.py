"""VRM(glb)の埋め込み画像を縮小して容量を減らす。
使い方: python3 vrm_shrink.py in.vrm out.vrm [最大辺=1024]
VRoidの書き出しは2048pxのPNGが多く、1体20MB前後になるため、ブラウザ版向けに縮める。
サムネイルは64pxにする。メッシュ・骨・表情などはそのまま。"""
import io, json, struct, sys
from PIL import Image

def main(src, dst, maxs=1024):
    f = open(src, 'rb').read()
    jl = struct.unpack('<I', f[12:16])[0]
    j = json.loads(f[20:20 + jl])
    off = 20 + jl
    bl = struct.unpack('<I', f[off:off + 4])[0]
    binb = f[off + 8:off + 8 + bl]
    bvs = j['bufferViews']
    datas = [binb[bv.get('byteOffset', 0):bv.get('byteOffset', 0) + bv['byteLength']] for bv in bvs]
    thumb = j.get('extensions', {}).get('VRM', {}).get('meta', {}).get('texture', -1)
    thumb_img = j['textures'][thumb]['source'] if thumb is not None and thumb >= 0 else -1
    for k, im in enumerate(j.get('images', [])):
        i = im['bufferView']
        pic = Image.open(io.BytesIO(datas[i]))
        lim = 64 if k == thumb_img else maxs
        if max(pic.size) <= lim:
            continue
        s = lim / max(pic.size)
        pic = pic.resize((max(1, round(pic.size[0] * s)), max(1, round(pic.size[1] * s))), Image.LANCZOS)
        out = io.BytesIO()
        pic.save(out, 'PNG')
        datas[i] = out.getvalue()
        im['mimeType'] = 'image/png'
    nb = bytearray()
    for bv, d in zip(bvs, datas):
        while len(nb) % 4:
            nb.append(0)
        bv['byteOffset'] = len(nb)
        bv['byteLength'] = len(d)
        nb += d
    while len(nb) % 4:
        nb.append(0)
    j['buffers'][0]['byteLength'] = len(nb)
    js = json.dumps(j, ensure_ascii=False, separators=(',', ':')).encode('utf-8')
    while len(js) % 4:
        js += b' '
    total = 12 + 8 + len(js) + 8 + len(nb)
    with open(dst, 'wb') as o:
        o.write(struct.pack('<III', 0x46546C67, 2, total))
        o.write(struct.pack('<II', len(js), 0x4E4F534A)); o.write(js)
        o.write(struct.pack('<II', len(nb), 0x004E4942)); o.write(nb)

if __name__ == '__main__':
    main(sys.argv[1], sys.argv[2], int(sys.argv[3]) if len(sys.argv) > 3 else 1024)
