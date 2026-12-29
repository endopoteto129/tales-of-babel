# 森の音(小川、鳥の羽ばたき)を合成する。 python3 make_forest.py 出力フォルダ
import sys, subprocess, numpy as np
from scipy.signal import butter, sosfilt
SR = 44100; rng = np.random.default_rng(5); out = sys.argv[1]
def bp(x, a, b): return sosfilt(butter(2, [a, b], "band", fs=SR, output="sos"), x)
def save(name, x, peak):
    x = x / np.abs(x).max() * peak
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "f32le", "-ar", str(SR), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "2", f"{out}/{name}.ogg"], input=x.astype("f4").tobytes(), check=True)
# 小川: 細かい水音 + 泡の粒(6秒、つなぎ目は重ねる)
n = SR * 7; x = bp(rng.standard_normal(n), 500, 3200) * .30
for i in range(420):
    l = int(SR * rng.uniform(.02, .07)); p = rng.integers(0, n - l); t = np.arange(l) / SR; f = rng.uniform(420, 1500)
    x[p:p + l] += np.sin(2 * np.pi * (f * t + f * 3 * t * t)) * np.sin(np.pi * np.arange(l) / l) ** 2 * rng.uniform(.1, .5)
w = np.linspace(0, 1, SR); y = x[:SR * 6].copy(); y[:SR] = y[:SR] * np.sqrt(w) + x[SR * 6:] * np.sqrt(1 - w)
save("brook", y, .6)
# 羽ばたき: 何羽もの速い羽音が遠ざかる
n = int(SR * 1.8); x = np.zeros(n); t = np.arange(n) / SR
for i in range(7):
    s = rng.uniform(0, .25); r = rng.uniform(10, 14); e = np.maximum(0, np.sin(2 * np.pi * r * (t - s))) ** 3 * np.exp(-np.maximum(t - s, 0) * 2.4) * (t > s)
    x += bp(rng.standard_normal(n), 500, 2600) * e
save("birds", x, .7)
