# 部位ごとの確認画像。左=設定画 中=模型 右=重ね。shots.py（引数なし）と shots.py face を先に動かす。作った本人ではない社員が、これを見て合否を決める
import os,sys; from PIL import Image; o='/tmp/rg/parts/'; os.makedirs(o,exist_ok=True)
m=Image.open('/tmp/rg/match.jpg'); l=Image.open('/tmp/rg/lay.jpg')   # 1枠 1000
R=dict(eyes=[(m,0,(330,540,810,836)),(l,0,(430,390,1000,741)),(l,1,(250,530,820,881)),(l,2,(300,550,870,901)),(m,1,(700,560,900,720))],
 brow_nose_mouth=[(m,0,(380,560,780,880)),(l,0,(600,560,1000,880)),(l,1,(350,650,850,980)),(l,2,(330,700,830,1000)),(m,1,(700,600,920,900))],
 ear_jaw=[(m,0,(250,600,850,980)),(m,1,(420,520,920,920)),(l,0,(250,550,1000,990)),(l,1,(550,480,1000,1000)),(l,2,(600,450,1000,1000))],
 hair_front=[(m,0,(0,0,1000,700)),(l,1,(0,0,1000,700)),(l,2,(0,0,1000,700))], hair_side_back=[(m,1,(0,0,1000,1000)),(m,2,(0,0,1000,1000)),(l,0,(0,0,1000,1000))])
for k,L in R.items():
    w=620; rows=[]
    for im,c,(a,b,d,e) in L:
        h=int(w*(e-b)/(d-a)); r=Image.new('RGB',(w*3+20,h),'white'); [r.paste(im.crop((a+c*1000,b+j*1000,d+c*1000,e+j*1000)).resize((w,h),3),(j*(w+10),0)) for j in range(3)]; rows.append(r)
    W=Image.new('RGB',(w*3+20,sum(r.height+10 for r in rows)),'white'); y=0
    for r in rows: W.paste(r,(0,y)); y+=r.height+10
    W.save(o+k+'.jpg',quality=92)
