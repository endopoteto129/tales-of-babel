# レンの表情を、設定画の顔3つに重ねる
import os,sys; _h=os.path.dirname(os.path.abspath(__file__)); import face as F,hair,numpy as np; import importlib.util as u
sp=u.spec_from_file_location('lay_',_h+'/../lilica2/lay.py'); L=u.module_from_spec(sp); sp.loader.exec_module(L); import expr_ren as E
L.BOX=dict(warm=('02_ren.png',(1377,145,150)),shout=('02_ren.png',(1412,410,150)),cry=('02_ren.png',(1375,672,150))); L.EXP=dict(warm=dict(smile=1.),shout=dict(shout=1.),cry=dict(cry=1.,f_blush=1.,f_tear=1.)); L.fitted=E.q
if __name__=='__main__':
    o='/tmp/r2/e%d'%os.getpid(); hair.texture(o+'_hair.png'); P=F.shape(); F.paint(P,F.CFG,o); HR=hair.scene(o+'_hair.png'); L.lay(lambda y,e:F.scene(P,o,e,y)+[hair.neck(o+'_neck.png')]+HR,'/tmp/l2/layr.jpg',list(L.BOX),660)
