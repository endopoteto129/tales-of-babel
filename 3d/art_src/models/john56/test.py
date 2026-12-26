import sys,os; HERE=os.path.dirname(os.path.abspath(__file__)); sys.path[:0]=[HERE,HERE+'/../ren56',HERE+'/../sona56']
import render as R, char; from PIL import Image
R.reset(); P=char.parts(); print('tris',sum(len(p.f) for p in P)); M={k:R.toon(k,v,(-.45,-.65,.61)) for k,v in char.specs().items()}; ink=R.ink('#0d0a12')
for p in P: R.add(p,M,.9,ink)
def go(o,ref,V,size):   # V: (角度, 設定画の中心px, 上端px, 幅px, 高さpx, 見る高さz, 縦の範囲)
    W=Image.new('RGB',(size[0]*2*len(V),size[1])); im=Image.open(ref).convert('RGB')
    for i,(y,cx,top,w,h,cz,rg) in enumerate(V): W.paste(im.crop((cx-w//2,top,cx+w//2,top+h)).resize(size),(i*2*size[0],0)); R.shot('/tmp/s.png',(0,0,cz),rg,y,size,6,'#e8e8ea'); W.paste(Image.open('/tmp/s.png').convert('RGB'),((i*2+1)*size[0],0))
    W.save(o,quality=90)
A='/tmp/ref_j/john_01.png'; go('/tmp/b.jpg',A,[(0,320,10,380,890,438,890),(90,680,10,380,890,438,890),(180,1040,10,380,890,438,890)],(370,866))
go('/tmp/h.jpg','/tmp/ref_j/john_02.png',[(0,200,280,300,300,787,120),(90,840,280,300,300,787,120),(180,1130,280,300,300,787,120)],(400,400))
W=Image.new('RGB',(2000,667))
for i,(y,cz,h) in enumerate(((20,650,330),(-35,420,420),(35,130,300))): R.shot('/tmp/s.png',(0,0,cz),h,y,(667,667),6,'#e8e8ea'); W.paste(Image.open('/tmp/s.png').convert('RGB'),(i*667,0))
W.save('/tmp/q.jpg',quality=90)
