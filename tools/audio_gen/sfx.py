import os, sys
import numpy as np
from dsp import *

OUT = sys.argv[1] if len(sys.argv) > 1 else '/home/claude/out'
os.makedirs(OUT, exist_ok=True)


# ---------------------------------------------------------------- engine core
def burst_kernel(kind):
    """One exhaust pulse of a two-stroke twin. kind 0/1 = cylinder A/B."""
    n = n_(0.016)
    t = np.arange(n) / SR
    body = np.sin(2 * np.pi * (520 if kind == 0 else 430) * t) * np.exp(-t / 0.0032)
    crack = noise(n) * np.exp(-t / 0.0016)
    crack = bp(crack, 900, 5000, 1) * 1.0
    thump = np.sin(2 * np.pi * (95 if kind == 0 else 80) * t) * np.exp(-t / 0.006)
    k = 0.9 * body + 0.8 * crack + 0.7 * thump
    return k * (1.0 if kind == 0 else 0.78)


KER = [burst_kernel(0), burst_kernel(1)]


def render_engine(freq, amp, circular=False, jitter=0.12, seed=5, miss=None):
    """freq: firing freq (Hz) per sample, amp: per-sample amplitude.
    miss(i)->True to skip a firing (sputter)."""
    r = np.random.default_rng(seed)
    n = len(freq)
    out = np.zeros(n + 2000)
    phase = np.cumsum(freq) / SR
    fires = np.where(np.diff(np.floor(phase)) > 0)[0]
    for i, s in enumerate(fires):
        if miss and miss(i):
            continue
        j = int(r.normal(0, jitter * SR / max(freq[s], 1)))
        a = amp[min(s, n - 1)] * (1 + r.normal(0, 0.08))
        k = KER[i % 2]
        place(out, k * a, max(0, s + j))
    if circular:
        out[:2000] += out[n:n + 2000]
    return out[:n]


def engine_loop():
    F = 110.0
    n = SR  # 1.0 s -> 110 firings, 55 per cylinder -> perfect loop
    t = np.arange(n) / SR
    x = render_engine(np.full(n, F), np.ones(n), circular=True, jitter=0.10, seed=11)
    # tonal buzz: exact integer harmonics (loop-safe)
    k = np.arange(1, 70)
    f = k * F
    a = k ** -0.85 * (1 + 1.5 * np.exp(-((f - 950) / 380) ** 2) + 1.1 * np.exp(-((f - 2800) / 800) ** 2))
    ph = np.random.default_rng(3).uniform(0, 2 * np.pi, len(k))
    buzz = sum(a[i] * np.sin(2 * np.pi * f[i] * t + ph[i]) for i in range(len(k)))
    sub = np.sin(2 * np.pi * F / 2 * t) * 0.9 + 0.4 * np.sin(2 * np.pi * F * t + 1)
    # jet-pump whine, slight flutter (integer-cycle LFO)
    whine = np.sin(2 * np.pi * 24 * F * t + 0.5 * np.sin(2 * np.pi * 7 * t)) * 0.07
    rasp = periodic_noise(n, lambda f: ((f > 1500) & (f < 6000)) * 1.0) * 0.10
    rasp *= 0.6 + 0.4 * np.sin(2 * np.pi * (F / 2) * t) ** 2
    x = x / np.std(x) * 1.0 + buzz / np.std(buzz) * 0.55 + sub / np.std(sub) * 0.35 + whine / np.std(whine) * 0.08 + rasp
    x *= 1 + 0.12 * np.sin(2 * np.pi * 5 * t) + 0.06 * np.sin(2 * np.pi * 13 * t + 1)
    x -= x.mean()
    x = soft_clip(x / np.std(x) * 0.8, 1.0)
    x -= x.mean()
    x = lp(x, 7000, 2)
    return norm(x, 0.85)


def engine_start():
    d = 3.0
    n = n_(d)
    t = np.arange(n) / SR
    # starter: whirring motor + cranking chugs (0 - 1.15 s)
    ts = 1.15
    u = np.clip(t / ts, 0, 1)
    fm = 38 + 70 * u ** 0.7
    starter = osc(2 * np.pi * np.cumsum(fm) / SR, 'saw')
    starter = (lp(starter, 600) * (1 - u) + lp(starter, 1800) * u) * np.where(t < ts, 1, 0)
    chug_f = 5 + 9 * u
    chug = (0.5 + 0.5 * np.sin(2 * np.pi * np.cumsum(chug_f) / SR)) ** 2
    starter *= (0.35 + 0.65 * chug) * 0.6
    starter *= np.minimum(1, t / 0.05) * np.where(t > ts - 0.15, np.clip((ts - t) / 0.15, 0, 1), 1)
    # engine: sputters then catches (1.0 s ->) and settles to idle with a rev blip
    f = np.zeros(n)
    f[:] = 28
    seg = (t >= 0.95)
    tc = np.clip(t - 0.95, 0, None)
    f_idle = 62
    f_rev = 150
    f = np.where(t < 0.95, 24 + 20 * np.clip(t / 0.95, 0, 1),
                 f_idle + (f_rev - f_idle) * np.exp(-((t - 2.45) / 0.30) ** 2) * (t > 1.7)
                 + 22 * np.exp(-tc / 0.35))
    amp = np.where(t < 0.95, 0.35, 1.0) * np.minimum(1, t / 0.3)
    amp = amp * (0.9 + 0.35 * np.exp(-((t - 2.45) / 0.35) ** 2))
    amp = amp * np.where(t > 2.75, np.clip(1 - (t - 2.75) / 0.25 * 0.35, 0, 1), 1)
    sputter = lambda i: (i < 80) and (np.random.default_rng(i).random() < 0.45)
    eng = render_engine(f, amp, jitter=0.25, seed=21, miss=lambda i: False)
    # sputter mask: dropouts only for first 1.3 s
    mask = np.ones(n)
    r = np.random.default_rng(8)
    for c in np.arange(0.95, 1.45, 0.07):
        mask[n_(c):n_(c + r.uniform(0.02, 0.05))] = 0.12
    eng *= mask
    # body for tone
    ph = 2 * np.pi * np.cumsum(f) / SR
    tone = sum(np.sin(h * ph + h) / h ** 0.9 for h in range(1, 18)) + 0.8 * np.sin(ph / 2)
    tone = lp(tone, 3500) * amp * mask * 0.35
    eng = eng / (np.std(eng) + 1e-9) * 0.7 * (amp * mask) + tone / (np.std(tone) + 1e-9) * 0.25 * (amp * mask)
    # exhaust wet rush
    gush = bp(noise(n), 500, 4200, 1) * 0.12 * (t > 1.0) * amp
    x = starter / (np.std(starter) + 1e-9) * 0.35 + eng + gush
    x -= x.mean()
    x = soft_clip(x / np.std(x) * 0.65, 1.0)
    x -= x.mean()
    return fade(norm(x, 0.85), 0.003, 0.08)


# ---------------------------------------------------------------- ambient
def water_loop(d=16.0):
    n = n_(d)
    t = np.arange(n) / SR
    chans = []
    for c in range(2):
        rush = periodic_noise(n, lambda f: 1.0 / np.maximum(f, 80) ** 0.55 * (f < 5000) * np.clip(f / 120, 0, 1))
        # slow swell modulation (integer cycles over loop)
        mod = 0.65 + 0.35 * np.sin(2 * np.pi * (3 / d) * t + c) * np.sin(2 * np.pi * (5 / d) * t + 2 * c + 1)
        rush *= mod
        # lapping: periodic envelope noise
        lap = periodic_noise(n, lambda f: (f > 300) * (f < 2600) / np.maximum(f, 300) ** 0.3)
        env = 0.5 + 0.5 * np.sin(2 * np.pi * (8 / d) * t + 1.7 * c) ** 3
        chans.append(rush * 0.8 + lap * env * 0.5)
    x = np.stack(chans, 1)
    x /= np.std(x)
    return norm(x, 0.7)


def air_whoosh(d=2.0):
    n = n_(d)
    t = np.arange(n) / SR
    x = periodic_noise(n, lambda f: np.exp(-((np.log(f) - np.log(1400)) / 1.2) ** 2))
    x *= 0.7 + 0.2 * np.sin(2 * np.pi * 1 * t) + 0.1 * np.sin(2 * np.pi * 3 * t + 2)
    return norm(x, 0.8)


# ---------------------------------------------------------------- one-shots
def ui_click():
    n = n_(0.07)
    t = np.arange(n) / SR
    x = np.sin(2 * np.pi * 1900 * t * (1 - 6 * t)) * np.exp(-t / 0.011)
    x += 0.6 * hp(noise(n), 3000) * np.exp(-t / 0.003)
    x += 0.4 * np.sin(2 * np.pi * 620 * t) * np.exp(-t / 0.02)
    return fade(norm(x, 0.8))


def pickup():
    n = n_(0.5)
    x = np.zeros(n)
    for start, hz in ((0.0, 1318.5), (0.075, 1975.5)):
        d = n_(0.42)
        t = np.arange(d) / SR
        v = (np.sin(2 * np.pi * hz * t) + 0.35 * np.sin(2 * np.pi * hz * 2 * t) + 0.18 * np.sin(2 * np.pi * hz * 3.01 * t))
        v *= np.minimum(1, t / 0.002) * np.exp(-t / 0.11)
        place(x, v, n_(start))
    return fade(norm(x, 0.8))


def jump():
    d = 0.55
    n = n_(d)
    t = np.arange(n) / SR
    sw = hp(noise(n), 400)
    sw = bp(sw, 600, 5000, 1) * np.sin(np.pi * np.clip(t / d, 0, 1) ** 0.8) ** 2
    spring = sweep(180, 720, d) * np.exp(-t / 0.18) * 0.5
    thump = np.sin(2 * np.pi * 70 * t) * np.exp(-t / 0.05) * 0.8
    drip = np.zeros(n)
    for s in (0.18, 0.27, 0.38):
        dd = n_(0.06)
        tt_ = np.arange(dd) / SR
        place(drip, sweep(900, 2200, 0.06) * np.exp(-tt_ / 0.02) * 0.25, n_(s))
    x = sw * 0.7 + spring + thump + drip
    return fade(norm(x, 0.85))


def stunt():
    d = 0.9
    n = n_(d)
    t = np.arange(n) / SR
    x = np.zeros(n)
    for i, m in enumerate((72, 76, 79, 84)):
        hz = note_hz(m)
        dd = n_(0.5)
        tt_ = np.arange(dd) / SR
        v = (osc(2 * np.pi * hz * tt_, 'tri') + 0.4 * np.sin(2 * np.pi * hz * 2 * tt_)) * np.exp(-tt_ / 0.13)
        v *= np.minimum(1, tt_ / 0.004)
        place(x, v * 0.7, n_(0.06 * i))
    sw = bp(noise(n), 800, 7000, 1) * np.sin(np.pi * np.clip(t / 0.6, 0, 1)) ** 2 * 0.5
    x += sw
    ir = reverb_ir(0.8, 6000, seed=4)
    wet = reverb(x, ir)[:, 0]
    return fade(norm(x * 0.8 + wet * 0.5, 0.85))


def boost():
    d = 1.3
    n = n_(d)
    t = np.arange(n) / SR
    thump = np.sin(2 * np.pi * 55 * t * (1 - 0.4 * t)) * np.exp(-t / 0.12) * 1.1
    u = np.clip(t / 0.9, 0, 1)
    rush = bp(noise(n), 400, 7000, 1) * (0.2 + 0.8 * u) * np.where(t < 1.0, 1, np.clip((1.3 - t) / 0.3, 0, 1))
    whine = sweep(260, 1500, 1.0, wave='saw')
    whine = np.concatenate([whine, np.zeros(n - len(whine))])
    whine = lp(whine, 4000) * np.clip(t / 0.05, 0, 1) * np.where(t < 1.0, 1, np.clip((1.3 - t) / 0.3, 0, 1)) * 0.28
    x = thump + rush * 0.8 + whine
    return fade(norm(soft_clip(x, 1.2), 0.88), 0.002, 0.03)


def hit():
    d = 0.7
    n = n_(d)
    t = np.arange(n) / SR
    thump = np.sin(2 * np.pi * (110 * np.exp(-t / 0.08) + 38) * t) * np.exp(-t / 0.10) * 1.2
    crack = bp(noise(n), 800, 4000, 2) * np.exp(-t / 0.025) * 1.4
    deb = np.zeros(n)
    r = np.random.default_rng(9)
    for s in np.sort(r.uniform(0.04, 0.45, 9)):
        dd = n_(0.03)
        tt_ = np.arange(dd) / SR
        place(deb, np.sin(2 * np.pi * r.uniform(500, 1600) * tt_) * np.exp(-tt_ / 0.006) * r.uniform(0.15, 0.4), n_(s))
    splash = lp(noise(n), 2500) * np.exp(-t / 0.2) * 0.35
    x = thump + crack + deb + splash
    return fade(norm(soft_clip(x, 1.1), 0.9))


def finish():
    d = 2.6
    n = n_(d)
    x = np.zeros(n)
    chords = [(0.0, (60, 64, 67), 0.35), (0.38, (62, 65, 69), 0.35), (0.76, (64, 67, 72), 0.3), (1.15, (60, 64, 67, 72, 76), 1.4)]
    for st, notes, ln in chords:
        dd = n_(ln + 0.5)
        tt_ = np.arange(dd) / SR
        v = np.zeros(dd)
        for m in notes:
            hz = note_hz(m)
            for dt_ in (-0.004, 0.004):
                v += osc(2 * np.pi * hz * (1 + dt_) * tt_, 'saw') * 0.12
        env = adsr(dd, 0.012, 0.12, 0.65, 0.45)
        m_ = np.minimum(1, tt_ / 0.1)
        v = (lp(v, 1300) * (1 - m_) + lp(v, 3200) * m_) * env
        place(x, v, n_(st))
    # sparkle
    for i, m in enumerate((96, 100, 103, 108)):
        dd = n_(0.5)
        tt_ = np.arange(dd) / SR
        place(x, np.sin(2 * np.pi * note_hz(m) * tt_) * np.exp(-tt_ / 0.12) * 0.1, n_(1.15 + 0.07 * i))
    wet = reverb(x, reverb_ir(1.6, 5000, seed=2))
    mono = x * 0.7 + wet[:, 0] * 0.6
    return fade(norm(mono, 0.88), 0.002, 0.08)


def splash_big():
    d = 1.5
    n = n_(d)
    t = np.arange(n) / SR
    chans = []
    for c in range(2):
        nz = noise(n)
        out = np.zeros(n)
        # time-varying lowpass: 3 bands crossfaded
        b1 = lp(nz, 6500) * np.exp(-t / 0.18)
        b2 = lp(nz, 2200) * np.exp(-t / 0.4)
        b3 = lp(nz, 700) * np.exp(-t / 0.7)
        out = b1 * 0.8 + b2 * 0.9 + b3 * 0.9
        out *= np.minimum(1, t / 0.008)
        bub = np.zeros(n)
        r = np.random.default_rng(40 + c)
        for s in np.sort(r.uniform(0.08, 1.0, 26)):
            dd = n_(0.05)
            tt_ = np.arange(dd) / SR
            hz = r.uniform(250, 1100)
            place(bub, sweep(hz, hz * 2.2, 0.05) * np.exp(-tt_ / 0.015) * r.uniform(0.05, 0.22) * (1 - s / 1.4), n_(s))
        chans.append(out + bub)
    thump = np.sin(2 * np.pi * 62 * t) * np.exp(-t / 0.12) * 1.0
    x = np.stack([chans[0] + thump, chans[1] + thump], 1)
    x = x / np.std(x) * 0.5
    return fade(norm(x, 0.88), 0.002, 0.15)


def hull_slap():
    d = 0.32
    n = n_(d)
    t = np.arange(n) / SR
    x = bp(noise(n), 350, 2800, 2) * np.exp(-t / 0.045) * 1.3
    x += np.sin(2 * np.pi * (130 * np.exp(-t / 0.05) + 60) * t) * np.exp(-t / 0.06)
    x += hp(noise(n), 3500) * np.exp(-t / 0.012) * 0.3
    return fade(norm(x, 0.85))


def countdown():
    d = 4.6
    n = n_(d)
    x = np.zeros(n)
    for st in (0.0, 1.0, 2.0):
        dd = n_(0.3)
        tt_ = np.arange(dd) / SR
        v = (np.sin(2 * np.pi * 659.3 * tt_) + 0.3 * np.sin(2 * np.pi * 1318.6 * tt_) + 0.15 * osc(2 * np.pi * 659.3 * tt_, 'square'))
        v *= adsr(dd, 0.004, 0.04, 0.8, 0.06)
        place(x, v * 0.6, n_(st))
    dd = n_(1.5)
    tt_ = np.arange(dd) / SR
    go = np.zeros(dd)
    for hz in (880, 1108.7, 1318.5):
        go += np.sin(2 * np.pi * hz * tt_) + 0.3 * osc(2 * np.pi * hz * tt_, 'tri')
    go *= adsr(dd, 0.005, 0.1, 0.7, 0.9) * 0.28
    place(x, go, n_(3.0))
    wet = reverb(x, reverb_ir(1.0, 6000, seed=6))[:, 0]
    return fade(norm(x + 0.35 * wet, 0.85), 0.002, 0.1)


if __name__ == '__main__':
    W = lambda name, x: write_wav(os.path.join(OUT, name), x)
    W('engine_loop.wav', engine_loop())
    W('engine_start.wav', engine_start())
    W('boat_loop.wav', water_loop())
    W('air_whoosh.wav', air_whoosh())
    W('ui_click.wav', ui_click())
    W('pickup.wav', pickup())
    W('jump.wav', jump())
    W('stunt.wav', stunt())
    W('boost.wav', boost())
    W('hit.wav', hit())
    W('finish.wav', finish())
    W('splash_big.wav', splash_big())
    W('hull_slap.wav', hull_slap())
    W('countdown.wav', countdown())
    print('done')
