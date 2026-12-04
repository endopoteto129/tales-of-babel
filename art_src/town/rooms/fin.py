"""fin.py name... : rules r_<n>.txt -> out/<n>_mask.png (+ ov_<n>.png). Keeps the area connected to the doorway, drops pockets < ~24px wide."""
import sys, site, subprocess
sys.path.insert(0, site.getusersitepackages())
import numpy as np
from PIL import Image
from scipy import ndimage
R = 'C:/Users/endop/Documents/Godot/tales_of_babel/art_src/town/rooms/'
for n in sys.argv[1:]:
    subprocess.run([sys.executable, '-I', '-c', "import site,sys;sys.path.insert(0,site.getusersitepackages());sys.argv=['m',%r,%r,%r,%r];exec(open('../../rooms/mask2.py').read())" % (R + n + '.png', 'r_' + n + '.txt', 'm_' + n + '.png', 'ov_' + n + '.png')], check=True)
    m = np.array(Image.open('m_' + n + '.png')) > 0
    m = ndimage.binary_opening(m, np.ones((25, 25)))
    lab, k = ndimage.label(m)
    door = lab[960, 740:800]; door = door[door > 0]
    keep = np.bincount(door).argmax()
    m = lab == keep
    Image.fromarray((m * 255).astype(np.uint8)).save('out/' + n + '_mask.png')
    a = np.asarray(Image.open(R + n + '.png').convert('RGB')).astype(np.float32)
    a[~m] *= 0.4; a[m] = a[m] * 0.65 + np.array([60, 255, 90]) * 0.35
    Image.fromarray(a.clip(0, 255).astype(np.uint8)).resize((768, 512)).save('out/ov_' + n + '.jpg')
    print(n, f'{m.mean()*100:.1f}% comps={k}')
