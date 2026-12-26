# ソナの顔：土台（AvatarSample_G）の合わせ方と色
import os,sys; _h=os.path.dirname(os.path.abspath(__file__)); sys.path+=[_h+'/../'+k for k in ('basehead','ren56','sona56')]; sys.path.insert(0,_h)
import numpy as np, facekit; ss=facekit.ss
def ratio(v):   # ナインより大人びた、細めの輪郭に
    v=v.copy(); v[:,0]*=1-.09*ss(20,60,np.abs(v[:,0]))*(v[:,1]>-10); a=np.abs(v[:,0]); v[:,2]+=1.5*ss(28,64,a)*np.exp(-((v[:,2]-90)/22)**2)*(v[:,1]>20); return v
CFG=dict(id='sona',vrm='AvatarSample_G.vrm',eye=(42.,90.),y=92.,yz=120.,local=[((0,31),(24,12),(.80,.92),('skin','mouth')),((41,90),(27,24),(1.06,.83))],warp=[ratio],ball=(94,120,190),round=.45,
  skin='#fddccb',keep=[(0,34,20,7),(0,61,9,8)],paint=[('#ff8a78',.45,50,62,19,12),('#ffa694',.32,46,62,28,18),('#dc8c7c',.40,45,111,24,8),('#c0605a',.45,60,101,12,8),('#e4847a',.45,49,73,20,4),
    ('#f0988a',.32,0,59,8,6),('#fffaf4',.8,0,66,2.4,3.2),('#e58474',.32,0,30,8,2.8),('#fff2ea',.35,0,25.5,6,2.2)],
  crease=('#a8645a',.7,42,116,24,8,1.),under=('#efae9a',6,18),shadow=(.96,.77,.73),ink=('#1c1016','#6a2a34','#7e3a40'),thick=(9,5),brow='#6e5a60',brow_shape=[(18,111,1.6),(28,114.5,2.8),(42,116.5,2.8),(54,115,2.),(66,110,.6)],iris=dict(dark='#07343e',mid='#138a94',light='#56dcd2',glow='#d2fff2',pup='#041c24'))
def build(out,Hinv,to): facekit.build(CFG,out,Hinv,to)
if __name__=='__main__': import char; facekit.quick(CFG,char,lambda q:q*char.KH+char.HO)
