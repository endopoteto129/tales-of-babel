# アンジーの顔：土台（AvatarSample_F）の合わせ方と色
import os,sys; _h=os.path.dirname(os.path.abspath(__file__)); sys.path+=[_h+'/../'+k for k in ('basehead','ren56','sona56')]; sys.path.insert(0,_h)
import numpy as np, facekit; ss=facekit.ss
def ratio(v):   # ほおからあごを細く、目尻を上げる
    v=v.copy(); v[:,0]*=1-.09*ss(20,60,np.abs(v[:,0]))*(v[:,1]>-10); a=np.abs(v[:,0]); v[:,2]+=5.*ss(28,64,a)*np.exp(-((v[:,2]-94)/22)**2)*(v[:,1]>20); return v
CFG=dict(id='angie',vrm='AvatarSample_F.vrm',eye=(42.,94.),y=92.,yz=122.,local=[((0,34),(24,12),(.76,.92),('skin','mouth')),((41,94),(27,23),(1.07,.80))],warp=[ratio],ball=(92,120,190),round=.45,
  skin='#fddccb',keep=[(0,37,20,7),(0,64,9,8)],paint=[('#ff8480',.42,50,64,19,12),('#ffa298',.30,46,64,28,18),('#d8707c',.45,45,114,24,8),('#b8405a',.50,60,105,12,8),('#e07880',.45,49,76,20,4),
    ('#f0988c',.32,0,62,8,6),('#fffaf4',.8,0,69,2.4,3.2),('#e2707c',.45,0,33,8,3.),('#fff0ea',.35,0,28.5,6,2.2)],
  crease=('#a04a58',.7,42,120,24,8,1.),under=('#eeaa98',6,18),shadow=(.96,.74,.72),ink=('#200e18','#702438','#8a3048'),thick=(11,7),brow='#7e2038',brow_shape=[(14,111,2.),(22,113.5,3.4),(40,119,3.4),(54,122.5,2.4),(67,124,.6)],iris=dict(dark='#2e0c48',mid='#8c2ca4',light='#e07ae6',glow='#ffd8ff',pup='#1c062c'))
def build(out,Hinv,to): facekit.build(CFG,out,Hinv,to)
if __name__=='__main__': import char; facekit.quick(CFG,char,lambda q:q*char.KH+char.HO)
