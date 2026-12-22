import numpy as np
from scipy import signal
from scipy.io import wavfile

SR = 44100
rng = np.random.default_rng(2026)


def n_(d):
    return int(round(d * SR))


def tt(d):
    return np.arange(n_(d)) / SR


def exp_env(n, tau):
    return np.exp(-np.arange(n) / SR / tau)


def adsr(n, a, d, s, r):
    e = np.ones(n) * s
    na, nd, nr = n_(a), n_(d), n_(r)
    na = min(na, n)
    e[:na] = np.linspace(0, 1, na, endpoint=False)
    nd = min(nd, n - na)
    e[na:na + nd] = np.linspace(1, s, nd, endpoint=False)
    nr = min(nr, n)
    e[n - nr:] *= np.linspace(1, 0, nr)
    return e


def filt(x, kind, fc, order=2):
    sos = signal.butter(order, fc, btype=kind, fs=SR, output='sos')
    return signal.sosfilt(sos, x)


def lp(x, fc, order=2): return filt(x, 'low', fc, order)
def hp(x, fc, order=2): return filt(x, 'high', fc, order)
def bp(x, lo, hi, order=2): return filt(x, 'band', [lo, hi], order)


def noise(n):
    return rng.standard_normal(n)


def periodic_noise(n, shape):
    """Noise that loops perfectly: random-phase spectrum with magnitude shape(f)."""
    f = np.fft.rfftfreq(n, 1 / SR)
    mag = shape(np.maximum(f, 1.0))
    mag[0] = 0
    ph = rng.uniform(0, 2 * np.pi, len(f))
    x = np.fft.irfft(mag * np.exp(1j * ph), n)
    return x / (np.std(x) + 1e-9)


def sweep(f0, f1, d, expo=True, wave='sine'):
    n = n_(d)
    u = np.linspace(0, 1, n)
    f = f0 * (f1 / f0) ** u if expo else f0 + (f1 - f0) * u
    ph = 2 * np.pi * np.cumsum(f) / SR
    return osc(ph, wave)


def osc(ph, wave='sine'):
    if wave == 'sine':
        return np.sin(ph)
    if wave == 'saw':
        return 2 * ((ph / (2 * np.pi)) % 1) - 1
    if wave == 'square':
        return np.sign(np.sin(ph))
    if wave == 'tri':
        return 2 * np.abs(2 * ((ph / (2 * np.pi)) % 1) - 1) - 1
    raise ValueError(wave)


def note_hz(m):
    return 440.0 * 2 ** ((m - 69) / 12)


def reverb_ir(d=1.8, damp=5000, pre=0.012, seed=1):
    r = np.random.default_rng(seed)
    n = n_(d)
    ir = np.zeros((n, 2))
    for c in range(2):
        x = r.standard_normal(n) * np.exp(-np.arange(n) / SR / (d / 5.5))
        x = lp(x, damp, 1)
        x[:n_(pre)] = 0
        ir[:, c] = x
    return ir / np.sqrt(np.sum(ir ** 2, axis=0, keepdims=True)) * 1.0


def reverb(x, ir, circular=False):
    """x: (n,) or (n,2) -> stereo wet signal. circular wraps the tail (seamless loops)."""
    if x.ndim == 1:
        x = np.stack([x, x], 1)
    n = len(x)
    out = np.zeros((n + len(ir) - 1, 2))
    for c in range(2):
        out[:, c] = signal.fftconvolve(x[:, c], ir[:, c])
    if circular:
        w = out[:n].copy()
        tail = out[n:]
        k = 0
        while k < len(tail):
            seg = tail[k:k + n]
            w[:len(seg)] += seg
            k += n
        return w
    return out[:n]


def soft_clip(x, drive=1.0):
    return np.tanh(x * drive)


def norm(x, peak=0.89):
    m = np.max(np.abs(x)) + 1e-9
    return x / m * peak


def fade(x, a=0.002, b=0.01):
    x = x.copy()
    na, nb = n_(a), n_(b)
    x[:na] *= np.linspace(0, 1, na) if x.ndim == 1 else np.linspace(0, 1, na)[:, None]
    x[-nb:] *= np.linspace(1, 0, nb) if x.ndim == 1 else np.linspace(1, 0, nb)[:, None]
    return x


def write_wav(path, x):
    x = np.clip(x, -1, 1)
    wavfile.write(path, SR, (x * 32767).astype(np.int16))


def place(buf, x, start):
    """add x into buf at sample index start (clipped)."""
    s = int(start)
    if s >= len(buf):
        return
    e = min(len(buf), s + len(x))
    if e > s:
        buf[s:e] += x[:e - s]
