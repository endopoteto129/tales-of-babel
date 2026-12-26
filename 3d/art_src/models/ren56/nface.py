# レンの顔：土台（Base_Male）の合わせ方と色
import os,sys; _h=os.path.dirname(os.path.abspath(__file__)); sys.path+=[_h+'/../basehead']; sys.path.insert(0,_h)
import numpy as np, facekit
def ratio(v):   # 頬から耳にかけて細く。髪の土台より外へ出さない
    v=v.copy(); a=np.abs(v[:,0]); v[:,0]*=1-.07*facekit.ss(30,75,a)
    v[:,2]+=6.*facekit.ss(28,66,a)*np.exp(-((v[:,2]-97)/24)**2)*(v[:,1]>20)   # 目尻を上げる
    e=(v[:,1]<22)&(a>80); v[e]=np.array([0,0,92.])+(v[e]-[0,0,92.])*[.97,1,.84]; return v   # 耳は小さめに
CFG=dict(id='ren',vrm='Base_Male.vrm',eye=(41.,97.),y=96.,yz=122.,local=[((0,37),(24,12),(.84,.95),('skin','mouth')),((40,97),(27,22),(1.10,.80))],warp=[ratio],ball=(92,120,190),round=.40,
  skin='#fccfb2',keep=[(0,41,22,7),(0,66,9,8)],paint=[('#f58a74',.30,50,68,20,12),('#f5a48c',.24,46,70,28,18),('#c97c68',.40,44,115,24,7),('#b4564a',.42,60,107,12,7),('#d98a74',.35,48,82,20,4),
    ('#e59880',.35,0,64,8,6),('#fff4ea',.6,0,72,2.4,3.4),('#dd8a74',.18,0,36.5,8,2.6),('#e9a68c',.25,0,28,9,3)],
  crease=('#94483e',.75,42,120,24,7,1.),under=('#dfa086',8,22),shadow=(.90,.70,.66),ink=('#170d13','#4a1a20','#5a2226'),thick=(13,7),brow='#241a20',brow_shape=[(11,112,3.),(17,113.5,5.6),(32,117,5.8),(48,121.5,4.4),(66,126,.8)],iris=dict(dark='#3c050c',mid='#b81822',light='#f4503e',glow='#ffb894',pup='#1c0308'))
def build(out,Hinv,to): facekit.build(CFG,out,Hinv,to)
if __name__=='__main__': import char; facekit.quick(CFG,char,lambda q:q/2.23+[0,0,812.])
