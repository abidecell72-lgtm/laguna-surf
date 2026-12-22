import os, sys
import numpy as np
from dsp import *

OUT = sys.argv[1] if len(sys.argv) > 1 else '/home/claude/out'
os.makedirs(OUT, exist_ok=True)
TAIL = n_(3.5)


# ------------------------------------------------------------------ voices
def pan(x, p):
    a = (p + 1) * np.pi / 4
    return np.stack([x * np.cos(a), x * np.sin(a)], 1)


def supersaw(hz, d, cut=2500, det=(-0.012, -0.005, 0.0, 0.005, 0.012), seed=0):
    n = n_(d)
    t = np.arange(n) / SR
    r = np.random.default_rng(seed + int(hz))
    x = sum(osc(2 * np.pi * hz * (1 + dd) * t + r.uniform(0, 6.28), 'saw') for dd in det) / len(det)
    return lp(x, cut, 2)


def ep_bell(hz, d, bright=1.6):
    n = n_(d)
    t = np.arange(n) / SR
    idx = bright * np.exp(-t / 0.22)
    x = np.sin(2 * np.pi * hz * t + idx * np.sin(2 * np.pi * hz * 2 * t))
    x += 0.25 * np.sin(2 * np.pi * hz * 4.0 * t) * np.exp(-t / 0.06)
    return x * np.minimum(1, t / 0.003) * np.exp(-t / 0.55)


def pluck(hz, d, cut0=5000, cut1=900):
    n = n_(d)
    t = np.arange(n) / SR
    x = 0.6 * osc(2 * np.pi * hz * t, 'saw') + 0.6 * osc(2 * np.pi * hz * 1.006 * t + 1, 'saw')
    a = lp(x, cut0)
    b = lp(x, cut1)
    m = np.exp(-t / 0.09)
    return (a * m + b * (1 - m)) * np.minimum(1, t / 0.002) * np.exp(-t / 0.20)


def bass_note(hz, d, drive=1.4, cut=420, saw=0.5):
    n = n_(d)
    t = np.arange(n) / SR
    x = np.sin(2 * np.pi * hz * t) + saw * lp(osc(2 * np.pi * hz * t, 'saw'), cut)
    x = soft_clip(x, drive)
    return x * adsr(n, 0.004, 0.08, 0.8, min(0.06, d * 0.5))


def lead_voice(hz, d, wave='tri', vib=0.006, cut=3800):
    n = n_(d)
    t = np.arange(n) / SR
    v = vib * np.minimum(1, t / 0.35) * np.sin(2 * np.pi * 5.4 * t)
    ph = 2 * np.pi * np.cumsum(hz * (1 + v)) / SR
    x = osc(ph, wave) + 0.5 * np.sin(ph) + (0.4 * osc(ph * 1.004, 'saw') if wave == 'saw' else 0)
    return lp(x, cut) * adsr(n, 0.015, 0.1, 0.75, min(0.25, d * 0.6))


# drums
def kick():
    n = n_(0.45)
    t = np.arange(n) / SR
    f = 48 + 120 * np.exp(-t / 0.028)
    x = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / 0.18)
    x += 0.5 * hp(noise(n), 2000) * np.exp(-t / 0.004)
    return soft_clip(x * 1.3, 1.0)


def snare(bright=1.0):
    n = n_(0.35)
    t = np.arange(n) / SR
    x = bp(noise(n), 1400, 7500, 1) * np.exp(-t / 0.09) * bright
    x += np.sin(2 * np.pi * 185 * t) * np.exp(-t / 0.05) * 0.6
    return x


def clap():
    n = n_(0.4)
    t = np.arange(n) / SR
    env = np.zeros(n)
    for o in (0.0, 0.011, 0.022):
        env[n_(o):] += np.exp(-np.arange(n - n_(o)) / SR / 0.006)
    env += np.exp(-t / 0.11) * 0.8 * (t > 0.03)
    return bp(noise(n), 900, 5500, 2) * env * 0.7


def hat(open_=False):
    n = n_(0.35 if open_ else 0.07)
    t = np.arange(n) / SR
    return hp(noise(n), 7500, 2) * np.exp(-t / (0.09 if open_ else 0.012))


def crash():
    n = n_(2.2)
    t = np.arange(n) / SR
    return hp(noise(n), 3000, 2) * np.exp(-t / 0.7)


def riser(d):
    n = n_(d)
    t = np.arange(n) / SR
    u = t / d
    x = noise(n)
    lo = lp(x, 1500) * (1 - u)
    hi = hp(x, 3500) * u
    return (lo * 0.6 + hi) * u ** 1.6


class Bus:
    def __init__(self, N):
        self.N = N
        self.b = np.zeros((N + TAIL, 2))

    def add(self, x, start, p=0.0, g=1.0):
        s = int(start)
        if x.ndim == 1:
            x = pan(x, p)
        e = min(len(self.b), s + len(x))
        if e > s:
            self.b[s:e] += x[:e - s] * g

    def result(self):
        o = self.b[:self.N].copy()
        k = self.N
        while k < len(self.b):
            seg = self.b[k:k + self.N]
            o[:len(seg)] += seg
            k += self.N
        return o


def delay_circ(x, D, fb=0.42, taps=6, pingpong=True):
    out = np.zeros_like(x)
    for k in range(1, taps + 1):
        s = np.roll(x, k * D, axis=0) * (fb ** k)
        out += s[:, ::-1] if (pingpong and k % 2) else s
    return out


def master(mix, peak=0.89):
    mix = mix - mix.mean(0)
    mix = hp(mix.T, 28, 1).T
    mix = soft_clip(mix / np.max(np.abs(mix)) * 1.15, 1.0)
    return mix / np.max(np.abs(mix)) * peak


# ------------------------------------------------------------------ MENU THEME
def menu_theme():
    bpm = 92
    beat = 60 / bpm
    bars = 16
    N = int(round(bars * 4 * beat * SR))
    P = lambda b, pos=0.0: int(round((b * 4 + pos) * beat * SR))
    chords = [  # name, bass, pad, arp tones
        ('Am9', 45, (57, 60, 64, 67, 71), (69, 72, 76, 79)),
        ('Fmaj7', 41, (53, 57, 60, 64, 69), (65, 69, 72, 76)),
        ('Cmaj7', 48, (55, 59, 64, 67, 71), (67, 71, 72, 76)),
        ('G6', 43, (55, 59, 62, 64, 69), (67, 71, 74, 76)),
    ]
    pad, bas, arp, drm, lead, fx = [Bus(N) for _ in range(6)]
    K, S, C = kick(), snare(0.8), clap()
    H, HO = hat(), hat(True)
    for bar in range(bars):
        ch = chords[bar % 4]
        # pad (swells over the whole bar)
        for i, m in enumerate(ch[2]):
            v = supersaw(note_hz(m), 4 * beat + 0.8, cut=1700 + 500 * (bar >= 8), seed=i)
            v *= adsr(len(v), 0.7, 0.5, 0.8, 0.9) * 0.20
            pad.add(v, P(bar), p=-0.7 + 0.35 * i)
        # bass: dotted-8th pattern
        for pos, dur, oct_ in ((0, 1.5, 0), (1.5, 1.5, 0), (3.0, 0.5, 12), (3.5, 0.5, 0)):
            if bar < 2 and pos > 0:
                continue
            bas.add(bass_note(note_hz(ch[1] + oct_), dur * beat * 0.95), P(bar, pos), g=0.75)
        # arp: electric piano 8ths (ping-pong via delay later)
        order = [0, 1, 2, 3, 2, 1, 2, 3] if bar % 2 == 0 else [3, 2, 1, 0, 1, 2, 1, 2]
        for i in range(8):
            m = ch[3][order[i]] + (12 if (i % 4 == 3) else 0)
            vel = 0.55 if i % 2 == 0 else 0.38
            arp.add(ep_bell(note_hz(m), 1.2) * vel * (0.7 if bar < 2 else 1.0), P(bar, i * 0.5), p=-0.3 if i % 2 == 0 else 0.3)
        # drums from bar 3
        if bar >= 2:
            for b in (0, 2):
                drm.add(K * 0.9, P(bar, b), g=0.95)
            if bar % 4 == 3:
                drm.add(K * 0.6, P(bar, 3.5))
            for b in (1, 3):
                drm.add(S * 0.7, P(bar, b), g=0.7)
                fx.add(C * 0.5, P(bar, b))
            for i in range(8):
                sw = 0.06 if i % 2 else 0.0
                drm.add((HO if i == 7 else H) * (0.28 if i % 2 else 0.2), P(bar, i * 0.5 + sw * 0.5), p=0.35)
    # lead melody over second half
    mel = {
        8: [(0, 76, 1.5), (1.5, 74, 0.5), (2, 72, 2)],
        9: [(0, 69, 1), (1, 72, 1), (2, 77, 2)],
        10: [(0, 76, 1.5), (1.5, 79, 0.5), (2, 76, 1), (3, 74, 1)],
        11: [(0, 74, 3), (3, 71, 1)],
        12: [(0, 76, 1.5), (1.5, 81, 0.5), (2, 79, 2)],
        13: [(0, 77, 1), (1, 76, 1), (2, 72, 2)],
        14: [(0, 76, 1), (1, 79, 1), (2, 83, 1.5), (3.5, 81, 0.5)],
        15: [(0, 79, 2), (2, 76, 2)],
    }
    for bar, notes in mel.items():
        for pos, m, dur in notes:
            lead.add(lead_voice(note_hz(m), dur * beat + 0.25) * 0.5, P(bar, pos), p=0.1)
    # sea bed (loop-safe)
    t = np.arange(N) / SR
    sea = periodic_noise(N, lambda f: np.exp(-((np.log(f) - np.log(500)) / 1.3) ** 2))
    sea *= 0.5 + 0.5 * np.sin(2 * np.pi * (6 / (N / SR)) * t) ** 2
    sea2 = periodic_noise(N, lambda f: np.exp(-((np.log(f) - np.log(500)) / 1.3) ** 2))
    sea2 *= 0.5 + 0.5 * np.cos(2 * np.pi * (5 / (N / SR)) * t) ** 2
    seabed = np.stack([sea, sea2], 1) * 0.045

    P_, B_, A_, D_, L_, F_ = pad.result(), bas.result(), arp.result(), drm.result(), lead.result(), fx.result()
    ir = reverb_ir(2.4, 4800, seed=3)
    wet = reverb(P_ * 0.7 + A_ * 0.35 + L_ * 0.55 + F_ * 1.2 + D_ * 0.12, ir, circular=True)
    dly = delay_circ(A_ * 0.5 + L_ * 0.6, int(round(0.75 * beat * SR)), 0.38)
    dly = lp(dly.T, 4200, 1).T
    mix = P_ * 0.95 + B_ * 0.9 + A_ * 0.7 + D_ * 0.85 + L_ * 0.85 + F_ * 0.5 + wet * 0.55 + dly * 0.5 + seabed
    return master(mix, 0.85)


# ------------------------------------------------------------------ RACE THEME
def race_theme():
    bpm = 128
    beat = 60 / bpm
    bars = 16
    N = int(round(bars * 4 * beat * SR))
    P = lambda b, pos=0.0: int(round((b * 4 + pos) * beat * SR))
    chords = [  # bass, pad, arp tones
        (40, (59, 64, 67), (64, 67, 71, 76)),   # Em
        (36, (60, 64, 67), (64, 67, 72, 76)),   # C
        (43, (59, 62, 67), (62, 67, 71, 74)),   # G
        (38, (62, 66, 69), (62, 66, 69, 74)),   # D
    ]
    pad, bas, arp, drm, lead, fx = [Bus(N) for _ in range(6)]
    K, CL, H, HO, CR = kick(), clap(), hat(), hat(True), crash()
    S = snare(1.1)
    for bar in range(bars):
        ch = chords[bar % 4]
        # pad & bass sidechained later
        for i, m in enumerate(ch[1]):
            v = supersaw(note_hz(m), 4 * beat + 0.3, cut=2600 + 1400 * (bar >= 8), seed=i + 3)
            v *= adsr(len(v), 0.05, 0.2, 0.9, 0.3) * 0.26
            pad.add(v, P(bar), p=-0.6 + 0.6 * i)
        for i in range(8):  # offbeat 8th bass
            oct_ = 12 if i % 4 == 3 else 0
            if bar < 2 and i % 2 == 0:
                pass
            bas.add(bass_note(note_hz(ch[0] + oct_), beat * 0.42, 1.8, 600, 0.7), P(bar, i * 0.5 + (0.0 if i % 2 else 0.0)) + (0 if i % 2 else 0), g=0.8 if i % 2 else 0.0)
        # drums
        for b in range(4):
            drm.add(K, P(bar, b), g=1.0)
            drm.add(HO * 0.4, P(bar, b + 0.5), p=0.3)
        for b in (1, 3):
            drm.add(CL, P(bar, b), g=0.85)
            drm.add(S * 0.5, P(bar, b), g=0.6)
        for i in range(16):
            if i % 2:
                drm.add(H * 0.22, P(bar, i * 0.25), p=-0.3)
        if bar % 8 == 7:  # snare roll fill into the next phrase
            for i in range(8):
                drm.add(S * (0.25 + 0.08 * i), P(bar, 3 + i * 0.125), g=0.9)
        if bar % 8 == 0:
            fx.add(CR * 0.55, P(bar))
        # 16th arp (pluck)
        pat = [0, 1, 2, 3, 2, 1, 2, 3, 0, 1, 2, 3, 1, 2, 3, 2] if bar % 2 == 0 else [3, 2, 1, 0, 1, 2, 3, 2, 3, 2, 1, 0, 2, 1, 0, 1]
        for i in range(16):
            m = ch[2][pat[i]] + (12 if i % 8 == 6 else 0)
            lvl = 0.5 if i % 4 == 0 else (0.38 if i % 2 == 0 else 0.30)
            lvl *= 0.0 if (bar < 2) else 1.0
            if lvl:
                arp.add(pluck(note_hz(m), 0.28) * lvl, P(bar, i * 0.25), p=-0.45 if i % 2 == 0 else 0.45)
    # lead hook (second half) + stabs on first half
    hook = {
        8: [(0, 83, .5), (.5, 83, .5), (1, 86, .5), (1.5, 83, .5), (2, 79, 1), (3, 76, 1)],
        9: [(0, 84, .5), (.5, 84, .5), (1, 88, .5), (1.5, 84, .5), (2, 79, 1), (3, 76, 1)],
        10: [(0, 86, .5), (.5, 86, .5), (1, 83, .5), (1.5, 86, .5), (2, 79, 1), (3, 83, 1)],
        11: [(0, 81, .5), (.5, 81, .5), (1, 86, .5), (1.5, 81, .5), (2, 78, 2)],
        12: [(0, 83, .5), (.5, 83, .5), (1, 86, .5), (1.5, 88, .5), (2, 91, 1), (3, 88, 1)],
        13: [(0, 84, .5), (.5, 84, .5), (1, 88, .5), (1.5, 91, .5), (2, 88, 1), (3, 84, 1)],
        14: [(0, 86, .5), (.5, 86, .5), (1, 83, .5), (1.5, 86, .5), (2, 91, 1), (3, 86, 1)],
        15: [(0, 90, .5), (.5, 88, .5), (1, 86, .5), (1.5, 83, .5), (2, 81, 2)],
    }
    for bar, notes in hook.items():
        for pos, m, dur in notes:
            lead.add(lead_voice(note_hz(m), dur * beat + 0.12, 'saw', 0.004, 4800) * 0.42, P(bar, pos), p=0.15)
    for bar in range(4, 8):  # chord stabs on offbeats
        ch = chords[bar % 4]
        for pos in (0.5, 1.5, 2.5, 3.0):
            for m in ch[1]:
                st = supersaw(note_hz(m + 12), beat * 0.35, cut=4200, seed=m) * adsr(n_(beat * 0.35), 0.003, 0.05, 0.6, 0.08) * 0.20
                lead.add(st, P(bar, pos), p=-0.3)
    # risers
    fx.add(riser(beat * 8) * 0.55, P(7, 0))
    fx.add(riser(beat * 8) * 0.55, P(15, 0))

    P_, B_, A_, D_, L_, F_ = pad.result(), bas.result(), arp.result(), drm.result(), lead.result(), fx.result()
    # sidechain pump from kick (every beat)
    t = np.arange(N) / SR
    duck = 1 - 0.72 * np.exp(-(t % beat) / 0.13)
    duck = duck[:, None]
    ir = reverb_ir(1.5, 5200, seed=5)
    wet = reverb(P_ * 0.4 + A_ * 0.4 + L_ * 0.5 + D_ * 0.10 + F_ * 0.3, ir, circular=True)
    dly = delay_circ(A_ * 0.5 + L_ * 0.5, int(round(0.75 * beat * SR)), 0.35)
    mix = P_ * duck * 0.9 + B_ * duck * 1.0 + A_ * (0.5 + 0.5 * duck) * 0.9 + D_ * 0.95 + L_ * 0.85 + F_ * 0.8 + wet * 0.45 + dly * 0.4
    return master(mix, 0.85)


if __name__ == '__main__':
    which = sys.argv[2] if len(sys.argv) > 2 else 'both'
    if which in ('menu', 'both'):
        write_wav(os.path.join(OUT, 'menu_bgm.wav'), menu_theme())
    if which in ('race', 'both'):
        write_wav(os.path.join(OUT, 'race_bgm.wav'), race_theme())
    print('music done')
