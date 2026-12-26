# ジョンの顔：土台（Base_Male）の合わせ方と色
import os,sys; _h=os.path.dirname(os.path.abspath(__file__)); sys.path+=[_h+'/../'+k for k in ('basehead','ren56','sona56')]; sys.path.insert(0,_h)
import numpy as np, facekit; ss=facekit.ss
def ratio(v):   # 大人の面長に。横幅を詰め、あごは四角く広く、目尻を少し上げる
    v=v.copy(); a=np.abs(v[:,0]); z=v[:,2]; jaw=.13*np.exp(-((z-34)/26)**2)+.22*ss(30,6,z)*ss(4,16,a); v[:,0]*=.82+jaw; v[:,1]=20+(v[:,1]-20)*.94; a=np.abs(v[:,0])
    v[:,2]+=3.5*ss(24,58,a)*np.exp(-((v[:,2]-119)/22)**2)*(v[:,1]>20); return v
CFG=dict(id='john',vrm='Base_Male.vrm',eye=(45.,119.),y=99.,yz=150.,local=[((0,46),(26,14),(.95,.95),('skin','mouth')),((46,119),(31,26),(.98,.64))],warp=[ratio],scalp=((0,-10,160.),(78,108,98.),.955,176.),ball=(82,120,190),round=.35,
  skin='#f8c49a',keep=[(0,49,26,8),(0,80,10,10)],paint=[('#ec8a66',.20,42,82,18,13),('#c8785a',.40,37,136,22,7),('#a8543e',.35,52,126,10,6),('#cf8462',.30,40,105,18,4),
    ('#d98c68',.38,0,77,8,7),('#ffe6cc',.5,0,87,2.4,4.),('#d07e5e',.16,0,43,9,3),('#d08a66',.30,0,33,11,3.5)],
  crease=('#8a4a36',.6,38,139,22,6,1.),under=('#cf8e68',10,26),shadow=(.90,.72,.64),ink=('#1a0f12','#4a2420','#5a2c26'),thick=(9,3),brow='#3a2420',brow_shape=[(7.5,129,4.5),(14,130.5,8.),(32,135,8.4),(50,140.5,6.),(66,139,.8)],iris=dict(dark='#0f2e1a',mid='#2f8048',light='#8fd06c',glow='#e2ffb4',pup='#07140c'))
def build(out,Hinv,to): facekit.build(CFG,out,Hinv,to)
if __name__=='__main__': import char; facekit.quick(CFG,char,lambda q:q*char.KH+char.HO)
