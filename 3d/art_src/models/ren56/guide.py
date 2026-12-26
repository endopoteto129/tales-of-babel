# 角度を増やした設定画の下敷き：python3 ren56/guide.py <id> <outdir>。1方向1枚（首は肌色。暗い首は襟と誤読されるため）
import sys,os; ID,OUT=sys.argv[1:3]; ME=os.path.abspath(__file__).replace('guide.py','closeup.py'); sys.argv=['x',ID]
src=open(ME).read().split("light=(-.45")
exec(src[0].replace("__file__","ME")); SP['neckd']=dict(SP['skin']); exec("light=(-.45"+src[1].split("print('tris'")[0])
FR={'john':(115,400),'ren':(110,400),'sona':(105,390),'angie':(105,640),'nine':(70,620)}   # 画面の中心の高さと縦の範囲
V=[(0,0),(45,0),(90,0),(135,0),(180,0),(-90,0),(-45,0),(0,35),(45,35),(90,35),(0,-30),(45,-30),(90,-30),(180,35)]
os.makedirs(OUT,exist_ok=True)
for i,(y,p) in enumerate(V): R.shot(f'{OUT}/g{i+1:02d}.png',(0,-10,FR[ID][0]),FR[ID][1],y,(1024,1024),5,pitch=p)
