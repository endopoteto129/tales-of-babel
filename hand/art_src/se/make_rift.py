# 裂け目の場面の効果音を合成する(素材なし)。 python3 make_rift.py 出力フォルダ
import sys, subprocess, numpy as np
SR = 44100; rng = np.random.default_rng(3); out = sys.argv[1]
def t(s): return np.arange(int(SR * s)) / SR
def lp(x, k):   # 簡単な低域フィルタ(移動平均を3回)
    for _ in range(3): x = np.convolve(x, np.ones(k) / k, "same")
    return x
def noise(n): return rng.standard_normal(n)
def save(name, x, peak=0.85):
    x = np.tanh(x / np.abs(x).max() * 1.5); x = x / np.abs(x).max() * peak
    p = subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "f32le", "-ar", str(SR), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "3", f"{out}/{name}.ogg"], input=x.astype("f4").tobytes(), check=True)
# 低くうなる空気(つなぎ目なしの8秒: 周波数を1/8Hz刻みにそろえる)
a = t(8); f = lambda h: np.round(h * 8) / 8
x = sum(g * np.sin(2 * np.pi * f(h) * a + p + 0.8 * np.sin(2 * np.pi * f(m) * a)) for h, g, p, m in [(36.7, 1, 0, .25), (55, .7, 1, .375), (58.3, .45, 2, .125), (110.4, .18, 3, .5), (116.5, .15, 4, .25)])
n = lp(noise(len(a) + SR), 90); w = np.linspace(0, 1, SR); n[:SR] = n[:SR] * np.sqrt(w) + n[len(a):] * np.sqrt(1 - w); n = n[:len(a)]
save("rift_drone", x + n / np.abs(n).max() * .8 * (1 + .5 * np.sin(2 * np.pi * .25 * a)), .7)
# 空が割れる: 走るひびの破裂音の連なり + 低い落ち込み
a = t(1.9); x = np.zeros(len(a))
for i in range(46):
    p = int(SR * (.02 + .95 * rng.random() ** 1.6)); l = int(SR * rng.uniform(.01, .05)); k = noise(l) * np.exp(-np.arange(l) / (l * .22)); x[p:p + l] += k * rng.uniform(.3, 1) * np.exp(-p / SR * .9)
x += 1.6 * np.sin(2 * np.pi * np.cumsum(95 * np.exp(-a * 2.2) + 28) / SR) * np.exp(-a * 2.1) + .5 * lp(noise(len(a)), 12) * np.exp(-a * 3)
save("rift_crack", x)
# 巨大なものが当たる重い音
a = t(2.0); x = 2 * np.sin(2 * np.pi * np.cumsum(70 * np.exp(-a * 7) + 30) / SR) * np.exp(-a * 2.4) + 3 * lp(noise(len(a)), 40) * np.exp(-a * 4) + noise(len(a)) * np.exp(-a * 45) * .6
save("hand_boom", x, .92)
# 金属がきしみながらうなる
a = t(2.4); env = np.minimum(a / .25, 1) * np.exp(-np.maximum(a - .9, 0) * 2.1); fq = 62 + 26 * np.sin(2 * np.pi * .42 * a) + 5 * lp(noise(len(a)), 900) * 60; ph = 2 * np.pi * np.cumsum(fq) / SR
x = sum(np.sin(ph * h + .5 * np.sin(ph * .503)) / h ** .8 for h in (1, 2, 3, 5, 7, 9.03, 13.1)); x *= 1 + .7 * np.sin(2 * np.pi * 23 * a)
save("hand_roar", (x + 5 * lp(noise(len(a)), 10)) * env)
# 吸い上げられる音
a = t(2.6); fq = 120 + 340 * (a / 2.6) ** 2; ph = 2 * np.pi * np.cumsum(fq) / SR; x = (np.sin(ph) + .6 * np.sin(ph * 1.498) + .4 * np.sin(ph * 2.01)) * (1 + .6 * np.sin(2 * np.pi * (6 + 5 * a) * a)); s = noise(len(a)); s = s - lp(s, 8)
save("void_pull", (x + .5 * s * (a / 2.6)) * np.sin(np.pi * np.clip(a / 2.6, 0, 1)) ** .7, .6)
