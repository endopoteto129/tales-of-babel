# ナインの顔：土台（AvatarSample_G）の合わせ方と色
import os,sys; _h=os.path.dirname(os.path.abspath(__file__)); sys.path+=[_h+'/../'+k for k in ('basehead','ren56','sona56')]; sys.path.insert(0,_h)
import numpy as np, facekit
def ratio(v):   # お手本（heads_v5）の比率へ：目からあごまでを短く、頬をふっくら
    v=v.copy(); v[:,2]=np.where(v[:,2]<88,88-(88-v[:,2])*.915,v[:,2]); v[:,0]*=1+.045*np.exp(-((v[:,2]-46)/20)**2)*(v[:,1]>-10); return v
CFG=dict(id='nine',vrm='AvatarSample_G.vrm',eye=(42.5,88.),y=88.,yz=118.,local=[((0,29),(24,12),(.80,.92),('skin','mouth')),((41,87),(27,25),(1.10,1.12))],warp=[ratio],ball=(95,120,190),round=.45,
  skin='#ffdccb',keep=[(0,34,20,7),(0,60,9,8)],paint=[('#ff7f7c',.62,50,60,20,13),('#ff9f94',.40,46,60,28,19),('#e08a80',.42,46,109,24,8),('#cc5f5c',.48,61,98,12,9),('#e87a74',.55,50,70,20,4.5),   # 頬から目の下へ広がる赤み、上まぶた、目尻、下まぶた
    ('#f39a8c',.35,0,58,8,6),('#fffaf4',.85,0,64,2.6,3.2),('#e8877c',.30,0,29.5,8,2.6),('#fff2ea',.4,0,25,6,2.4)],   # 鼻の下、鼻先の照り、唇
  crease=('#b4625a',.75,42,115,24,9,1.),under=('#f2ae9c',6,17),shadow=(.96,.74,.70),ink=('#260d13','#84343a','#9a4040'),thick=(9,5),brow='#9a5426',iris=dict(dark='#13205a',mid='#2562b8',light='#62bdf0',glow='#c4f0ff',pup='#0b1338'))
def build(out,Hinv,to): facekit.build(CFG,out,Hinv,to)
if __name__=='__main__': import char; facekit.quick(CFG,char,lambda q:q*char.KH+char.HO)
