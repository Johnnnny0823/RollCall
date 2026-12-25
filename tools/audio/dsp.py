"""Signal tools shared by every sound in the game: noise, filters, strings, rooms, loudness.

Plain numpy, and every random stream is seeded by name, so a rebuild gives the same samples.
Mono is shape (n,), stereo is (2, n), always 44.1 kHz floats.

Filters work in the frequency domain. One-shots are padded first, which gives the same result
as running the filter sample by sample. Loops are not padded: the filter then wraps around the
end, so a filtered loop joins up with itself exactly.
"""
from __future__ import annotations

import math
import zlib

import numpy as np

SR = 44100
TAU = 2.0 * math.pi


# --------------------------------------------------------------------------
# Small helpers
# --------------------------------------------------------------------------
def rng(name: str) -> np.random.Generator:
    return np.random.default_rng(zlib.crc32(name.encode("utf-8")))


def ns(seconds: float) -> int:
    return int(round(seconds * SR))


def db(x):
    return 10.0 ** (np.asarray(x, dtype=float) / 20.0) if np.ndim(x) else 10.0 ** (x / 20.0)


def to_db(x: float) -> float:
    return 20.0 * math.log10(max(float(x), 1e-9))


def tl(n: int) -> np.ndarray:
    return np.arange(n) / SR


def hz(midi: float) -> float:
    return 440.0 * 2.0 ** ((midi - 69.0) / 12.0)


def curve(points, n: int, power: float = 1.0) -> np.ndarray:
    """Breakpoint envelope [(seconds, value), ...], straight lines, optionally bent."""
    t, v = zip(*points)
    out = np.interp(tl(n), t, v)
    return out ** power if power != 1.0 else out


def decay(n: int, t60: float, attack: float = 0.0) -> np.ndarray:
    """Falls 60 dB in t60 seconds, after a short rounded attack."""
    e = np.exp(-6.9078 * tl(n) / max(t60, 1e-4))
    a = ns(attack)
    if a > 1:
        a = min(a, n)
        e[:a] *= 0.5 - 0.5 * np.cos(np.pi * np.arange(a) / a)
    return e


def fade(x: np.ndarray, head: float = 0.0, tail: float = 0.0) -> np.ndarray:
    """Raised-cosine fades at both ends, in place on a copy."""
    y = np.array(x, dtype=float)
    n = y.shape[-1]
    a, b = min(ns(head), n), min(ns(tail), n)
    if a > 1:
        y[..., :a] *= 0.5 - 0.5 * np.cos(np.pi * np.arange(a) / a)
    if b > 1:
        y[..., n - b:] *= 0.5 + 0.5 * np.cos(np.pi * (np.arange(b) + 1) / b)
    return y


def put(buf: np.ndarray, x: np.ndarray, at: float, gain: float = 1.0, loop: bool = False) -> None:
    """Add x into buf at a time in seconds. On a loop, whatever runs off the end wraps round."""
    i = ns(at)
    n = buf.shape[-1]
    if loop:
        i %= n
        while x.shape[-1] > 0:
            k = min(n - i, x.shape[-1])
            buf[..., i:i + k] += x[..., :k] * gain
            x = x[..., k:]
            i = 0
        return
    if i < 0:
        x, i = x[..., -i:], 0
    k = min(n - i, x.shape[-1])
    if k > 0:
        buf[..., i:i + k] += x[..., :k] * gain


def pan(x: np.ndarray, p: float) -> np.ndarray:
    """Mono to stereo, equal power, p from -1 (left) to 1 (right)."""
    a = (p + 1.0) * math.pi / 4.0
    return np.stack([x * math.cos(a) * math.sqrt(2.0), x * math.sin(a) * math.sqrt(2.0)])


def peak(x: np.ndarray, level_db: float = 0.0) -> np.ndarray:
    m = float(np.max(np.abs(x))) if x.size else 0.0
    return x * (db(level_db) / m) if m > 1e-12 else x


def rms(x: np.ndarray) -> float:
    return math.sqrt(float(np.mean(np.square(x)))) if x.size else 0.0


# --------------------------------------------------------------------------
# Filters
# --------------------------------------------------------------------------
def good(n: int) -> int:
    """Next length the FFT likes."""
    best = 1 << max(1, (n - 1).bit_length())
    for m in (3, 5, 9, 15, 25):
        k = m
        while k < n:
            k *= 2
        best = min(best, k)
    return best


def _biquad(kind: str, f: float, q: float = 0.7071, g: float = 0.0):
    """Coefficients of the usual second-order sections (Bristow-Johnson)."""
    w = TAU * min(max(f, 5.0), SR * 0.49) / SR
    cs, sn = math.cos(w), math.sin(w)
    al = sn / (2.0 * q)
    a = 10.0 ** (g / 40.0)
    if kind == "lp":
        return ((1 - cs) / 2, 1 - cs, (1 - cs) / 2), (1 + al, -2 * cs, 1 - al)
    if kind == "hp":
        return ((1 + cs) / 2, -(1 + cs), (1 + cs) / 2), (1 + al, -2 * cs, 1 - al)
    if kind == "bp":
        return (al, 0.0, -al), (1 + al, -2 * cs, 1 - al)
    if kind == "pk":
        return (1 + al * a, -2 * cs, 1 - al * a), (1 + al / a, -2 * cs, 1 - al / a)
    s = 2.0 * math.sqrt(a) * al
    if kind == "ls":
        return ((a * ((a + 1) - (a - 1) * cs + s), 2 * a * ((a - 1) - (a + 1) * cs), a * ((a + 1) - (a - 1) * cs - s)),
                ((a + 1) + (a - 1) * cs + s, -2 * ((a - 1) + (a + 1) * cs), (a + 1) + (a - 1) * cs - s))
    if kind == "hs":
        return ((a * ((a + 1) + (a - 1) * cs + s), -2 * a * ((a - 1) + (a + 1) * cs), a * ((a + 1) + (a - 1) * cs - s)),
                ((a + 1) - (a - 1) * cs + s, 2 * ((a - 1) - (a + 1) * cs), (a + 1) - (a - 1) * cs - s))
    raise ValueError(kind)


_seen: dict = {}


def response(chain, n: int) -> np.ndarray:
    """Complex response of a chain of (kind, f, q, gain dB) on the rfft grid of length n."""
    key = (tuple(tuple(c) for c in chain), n)
    if key in _seen:
        return _seen[key]
    z1 = np.exp(-1j * np.linspace(0.0, math.pi, n // 2 + 1)) if n % 2 == 0 else np.exp(-1j * TAU * np.arange(n // 2 + 1) / n)
    z2 = z1 * z1
    h = np.ones(n // 2 + 1, dtype=complex)
    for c in chain:
        b, a = _biquad(*c)
        h *= (b[0] + b[1] * z1 + b[2] * z2) / (a[0] + a[1] * z1 + a[2] * z2)
    if n < 300000:          # long loops would hold too much memory
        if len(_seen) > 60:
            _seen.clear()
        _seen[key] = h
    return h


def filt(x: np.ndarray, *chain, loop: bool = False, tail: float = 0.0) -> np.ndarray:
    """Run x through second-order sections. tail keeps that many extra seconds of ringing."""
    n = x.shape[-1]
    if loop:
        return np.fft.irfft(np.fft.rfft(x) * response(chain, n), n)
    keep = n + ns(tail)
    m = good(keep + ns(0.12))
    return np.fft.irfft(np.fft.rfft(x, m) * response(chain, m), m)[..., :keep]


def convolve(x: np.ndarray, h: np.ndarray, loop: bool = False, keep: int | None = None) -> np.ndarray:
    n, k = x.shape[-1], h.shape[-1]
    if loop:
        m = n
        if k > n:               # fold a long response back onto the loop
            pad = np.zeros(h.shape[:-1] + (-(-k // n) * n,))
            pad[..., :k] = h
            h = pad.reshape(h.shape[:-1] + (-1, n)).sum(axis=-2)
        return np.fft.irfft(np.fft.rfft(x, m) * np.fft.rfft(h, m), m)
    m = good(n + k)
    out = np.fft.irfft(np.fft.rfft(x, m) * np.fft.rfft(h, m), m)
    return out[..., :(keep if keep is not None else n + k - 1)]


def svf(x: np.ndarray, fc, q=0.7071, out: str = "lp") -> np.ndarray:
    """State-variable filter whose cutoff may change every sample. Slow: short sounds only."""
    n = len(x)
    g = np.tan(np.pi * np.clip(np.broadcast_to(np.asarray(fc, float), (n,)), 15.0, SR * 0.45) / SR)
    k = 1.0 / np.broadcast_to(np.asarray(q, float), (n,))
    a1 = 1.0 / (1.0 + g * (g + k))
    a2 = g * a1
    a3 = g * a2
    s1 = s2 = 0.0
    low, band = [], []
    for v0, p, r, s in zip(x.tolist(), a1.tolist(), a2.tolist(), a3.tolist()):
        v3 = v0 - s2
        v1 = p * s1 + r * v3
        v2 = s2 + r * s1 + s * v3
        s1 = 2.0 * v1 - s1
        s2 = 2.0 * v2 - s2
        low.append(v2)
        band.append(v1)
    low, band = np.array(low), np.array(band)
    if out == "lp":
        return low
    return band * k if out == "bp" else x - k * band - low


def shape(x: np.ndarray, gains: np.ndarray, hop: int = 256, loop: bool = False) -> np.ndarray:
    """Time-varying equaliser: gains[frame, bin] scales a 1024-point spectrum every hop samples.
    Frame i is centred on sample i * hop."""
    size = 1024
    win = np.sqrt(0.5 - 0.5 * np.cos(TAU * np.arange(size) / size))
    norm = 1.0 / np.sum(win[::hop] ** 2)
    n = len(x)
    frames = gains.shape[0]
    half = size // 2
    if loop:
        src = np.concatenate([x[-half:], x, x[:half]])
    else:
        src = np.concatenate([np.zeros(half), x, np.zeros(half + hop)])
    out = np.zeros(len(src) + size)
    idx = np.arange(size)
    for a in range(0, frames, 256):
        b = min(frames, a + 256)
        at = np.arange(a, b) * hop
        seg = src[np.minimum(at[:, None] + idx, len(src) - 1)] * win
        seg = np.fft.irfft(np.fft.rfft(seg, axis=1) * gains[a:b], size, axis=1) * win
        for i, s in enumerate(at):
            out[s:s + size] += seg[i]
    if loop:                        # frames cover 0..n, fold the overhang back
        body = out[half:half + n].copy()
        body[:half] += out[half + n:half + n + half]
        body[-half:] += out[:half]
        return body * norm
    return out[half:half + n] * norm


# --------------------------------------------------------------------------
# Noise
# --------------------------------------------------------------------------
def white(n: int, r: np.random.Generator) -> np.ndarray:
    return r.standard_normal(n)


def tilted(n: int, r: np.random.Generator, slope: float, low: float = 20.0) -> np.ndarray:
    """Noise falling `slope` dB per octave (3 = pink, 6 = brown). It loops by construction."""
    f = np.fft.rfftfreq(n, 1.0 / SR)
    mag = np.maximum(f, low) ** (-slope / 6.0206)
    mag[f < low] *= (f[f < low] / low) ** 2
    ph = r.uniform(0, TAU, len(f))
    x = np.fft.irfft(mag * np.exp(1j * ph), n)
    return x / (rms(x) + 1e-12)


def grains(n: int, r: np.random.Generator, per_second: float, spread: float = 0.6, env: np.ndarray | None = None) -> np.ndarray:
    """Random clicks with random strength: the seed of rain, gravel, rustling and crackle."""
    k = r.poisson(per_second * n / SR)
    at = r.integers(0, n, k)
    amp = np.exp(r.standard_normal(k) * spread) * r.choice([-1.0, 1.0], k)
    if env is not None:
        amp = amp * env[at]
    out = np.zeros(n)
    np.add.at(out, at, amp)
    return out


def drift(n: int, r: np.random.Generator, slowest: float, low: float = 0.0, high: float = 1.0, loop: bool = False) -> np.ndarray:
    """Smooth random control curve; `slowest` = seconds between new random values."""
    k = max(4, int(round(n / SR / slowest)))
    v = r.uniform(low, high, k)
    x = np.arange(n) * (k / n)
    i = x.astype(int)
    f = x - i
    if loop:
        p = [v[(i + j) % k] for j in (-1, 0, 1, 2)]
    else:
        p = [v[np.clip(i + j, 0, k - 1)] for j in (-1, 0, 1, 2)]
    # Catmull-Rom keeps the slope continuous, so nothing clicks when it drives a gain
    y = p[1] + 0.5 * f * (p[2] - p[0] + f * (2 * p[0] - 5 * p[1] + 4 * p[2] - p[3] + f * (3 * (p[1] - p[2]) + p[3] - p[0])))
    return np.clip(y, min(low, high), max(low, high))


# --------------------------------------------------------------------------
# Struck, plucked and sung things
# --------------------------------------------------------------------------
def modes(n: int, table, attack: float = 0.0, r: np.random.Generator | None = None) -> np.ndarray:
    """Sum of ringing partials: table of (frequency, level, t60)."""
    t = tl(n)
    y = np.zeros(n)
    for f, a, t60 in table:
        k = min(n, ns(t60 * 1.25) + 8)
        ph = 0.0 if r is None else r.uniform(-0.6, 0.6)
        y[:k] += a * np.exp(-6.9078 * t[:k] / t60) * np.sin(TAU * f * t[:k] + ph)
    return fade(y, attack, 0.004) if attack > 0 else fade(y, 0.0, 0.004)


def glide(freq: np.ndarray, phase: float = 0.0) -> np.ndarray:
    """Sine following a frequency curve."""
    return np.sin(TAU * np.cumsum(freq) / SR + phase)


def shift(x: np.ndarray, samples: float, keep: int | None = None) -> np.ndarray:
    """Delay by a fractional number of samples."""
    keep = keep or len(x)
    return np.interp(np.arange(keep) - samples, np.arange(len(x)), x, left=0.0, right=0.0)


def string(f0: float, n: int, ex: np.ndarray, t_low: float, t_high: float, at: float = 4000.0) -> np.ndarray:
    """A vibrating string: ex is fed into a tuned, slightly lossy delay loop.
    t_low and t_high are the seconds it takes to fall 60 dB at f0 and at `at` Hz."""
    d = SR / f0
    lo, hi = 10.0 ** (-3.0 / (t_low * f0)), 10.0 ** (-3.0 / (t_high * f0))
    c1, c2 = 1 - math.cos(TAU * f0 / SR), 1 - math.cos(TAU * at / SR)
    q = hi / lo
    a = min(max((1 - q) / (2 * (c2 - q * c1)), 0.004), 0.25)
    g = min(lo / (1 - 2 * a * c1), 0.99995)
    di = int(d)
    fr = d - di
    m = 4
    k = np.arange(-m + 1, m + 1)
    taps = np.sinc(k - fr) * np.cos(np.pi * (k - fr) / (2 * m + 1)) ** 2
    kern = np.convolve(taps / taps.sum(), [a, 1 - 2 * a, a]) * g
    off = di + m + 1
    y = np.zeros(off + n)
    e = np.zeros(n)
    e[:min(n, len(ex))] = ex[:n]
    step = max(8, di - m)
    for s in range(0, n, step):
        b = min(step, n - s)
        seg = y[off + s - di - m - 1: off + s - di + m + b]
        y[off + s: off + s + b] = np.convolve(seg, kern, "valid") + e[s:s + b]
    return y[off:]


# --------------------------------------------------------------------------
# Space
# --------------------------------------------------------------------------
def room_ir(t60: float, r: np.random.Generator, bright: float = 0.35, pre: float = 0.012, early: int = 7, size: float = 0.04) -> np.ndarray:
    """Stereo impulse response: a few early reflections, then a tail whose highs die first.
    bright = t60 of the highs relative to the lows."""
    n = ns(t60 * 1.15 + pre)
    out = np.zeros((2, n))
    p = ns(pre)
    bands = [(None, 250.0, 1.1), (250.0, 1000.0, 1.0), (1000.0, 4000.0, 0.5 + 0.5 * bright), (4000.0, None, bright)]
    for ch in range(2):
        for lo, hi, k in bands:
            x = white(n - p, r)
            chain = ([("hp", lo, 0.7)] if lo else []) + ([("lp", hi, 0.7)] if hi else [])
            x = filt(x, *chain) * decay(n - p, t60 * k)
            x[:ns(0.004)] *= np.linspace(0, 1, ns(0.004))
            out[ch, p:] += x
    out /= math.sqrt(float(np.mean(np.sum(out ** 2, axis=1)))) + 1e-12
    for _ in range(early):
        at = ns(r.uniform(0.004, size))
        g = r.uniform(0.15, 0.4) * r.choice([-1, 1])
        w = r.uniform(0.2, 1.0)
        out[0, at] += g * w
        out[1, at] += g * (1.2 - w)
    return out


def in_room(x: np.ndarray, ir: np.ndarray, wet: float, loop: bool = False, tail: float = 0.0) -> np.ndarray:
    """x (mono or stereo) with reverb added at the given linear level. Always returns stereo."""
    s = np.stack([x, x]) if x.ndim == 1 else x
    n = s.shape[-1]
    if loop:
        return s + wet * convolve(s, ir, loop=True)
    keep = n + ns(tail)
    y = np.zeros((2, keep))
    y[:, :n] = s
    return y + wet * convolve(s, ir, keep=max(keep, 1))[:, :keep]


def saturate(x: np.ndarray, drive: float, bias: float = 0.0) -> np.ndarray:
    """Soft clipping at twice the rate, so the new harmonics do not fold back audibly."""
    n = x.shape[-1]
    m = good(n + 256)
    up = np.fft.irfft(np.pad(np.fft.rfft(x, m), [(0, 0)] * (x.ndim - 1) + [(0, m // 2)]), 2 * m) * 2.0
    y = np.tanh(drive * up + bias) - math.tanh(bias)
    spec = np.fft.rfft(y)[..., :m // 2 + 1]
    return np.fft.irfft(spec, m)[..., :n] * 0.5


def chorus(x: np.ndarray, r: np.random.Generator, depth: float = 0.0022, rate: float = 0.7, mix: float = 0.5, base: float = 0.012, turns: int | None = None) -> np.ndarray:
    """Two slowly moving copies, one per side. `turns` = whole LFO cycles, for loops."""
    n = len(x)
    t = np.arange(n)
    f = rate if turns is None else turns * SR / n
    out = []
    for ch in range(2):
        lag = (base + depth * np.sin(TAU * f * t / SR + ch * math.pi / 2 + r.uniform(0, 0.4))) * SR
        src = np.concatenate([x[-ns(0.03):], x]) if turns is not None else np.concatenate([np.zeros(ns(0.03)), x])
        wet = np.interp(t + ns(0.03) - lag, np.arange(len(src)), src)
        out.append(x * (1 - mix * 0.5) + wet * mix)
    return np.stack(out)


# --------------------------------------------------------------------------
# Level
# --------------------------------------------------------------------------
def squeeze(x: np.ndarray, threshold: float, ratio: float, attack: float = 0.012, release: float = 0.16) -> np.ndarray:
    """Bus compressor driven by a short RMS window. threshold in dBFS."""
    s = x if x.ndim == 2 else x[None]
    n = s.shape[-1]
    hop = 64
    k = n // hop + 1
    p = np.zeros(k * hop)
    p[:n] = np.mean(s ** 2, axis=0)
    lev = 10 * np.log10(np.convolve(p.reshape(k, hop).mean(axis=1), np.ones(5) / 5, "same") + 1e-12)
    want = np.minimum(0.0, (threshold - lev) * (1 - 1 / ratio))
    ca, cr = math.exp(-hop / SR / attack), math.exp(-hop / SR / release)
    g, out = 0.0, []
    for w in want.tolist():
        c = ca if w < g else cr
        g = w + (g - w) * c
        out.append(g)
    gain = db(np.interp(np.arange(n), np.arange(k) * hop + hop / 2, out))
    return x * gain


def limit(x: np.ndarray, ceiling_db: float = -1.5, release: float = 0.09) -> np.ndarray:
    """Look-ahead peak limiter: no sample passes the ceiling."""
    s = x if x.ndim == 2 else x[None]
    top = db(ceiling_db)
    n = s.shape[-1]
    hop = 32
    k = n // hop + 2
    p = np.zeros(k * hop)
    p[:n] = np.max(np.abs(s), axis=0)
    need = np.minimum(1.0, top / np.maximum(p.reshape(k, hop).max(axis=1), 1e-9))
    ahead = 6
    pad = np.concatenate([np.full(1, need[0]), need, np.full(ahead, 1.0)])
    low = np.min(np.stack([pad[j:j + k] for j in range(ahead + 1)]), axis=0)
    cr = math.exp(-hop / SR / release)
    g, out = 1.0, []
    for w in low.tolist():
        g = w if w < g else w + (g - w) * cr
        out.append(g)
    # ramp over the look-ahead: a moving average of values that are all low enough stays low enough
    sm = np.convolve(np.concatenate([np.full(3, out[0]), out]), np.ones(4) / 4, "valid")[:k]
    sm = np.minimum(sm, need)
    gain = np.interp(np.arange(n), np.arange(k) * hop + hop / 2, sm)
    y = x * gain
    m = float(np.max(np.abs(y))) if y.size else 0.0
    return y * (top / m) if m > top else y


def _k_weight(n: int) -> np.ndarray:
    """Magnitude of the ITU-R BS.1770 weighting."""
    def section(b, a):
        z1 = np.exp(-1j * TAU * np.arange(n // 2 + 1) / n)
        return (b[0] + b[1] * z1 + b[2] * z1 ** 2) / (a[0] + a[1] * z1 + a[2] * z1 ** 2)
    f0, g, q = 1681.974450955533, 3.999843853973347, 0.7071752369554196
    k = math.tan(math.pi * f0 / SR)
    vh, vb = 10 ** (g / 20), (10 ** (g / 20)) ** 0.4996667741545416
    a0 = 1 + k / q + k * k
    h = section(((vh + vb * k / q + k * k) / a0, 2 * (k * k - vh) / a0, (vh - vb * k / q + k * k) / a0),
                (1.0, 2 * (k * k - 1) / a0, (1 - k / q + k * k) / a0))
    f0, q = 38.13547087602444, 0.5003270373238773
    k = math.tan(math.pi * f0 / SR)
    a0 = 1 + k / q + k * k
    return np.abs(h * section((1.0, -2.0, 1.0), (1.0, 2 * (k * k - 1) / a0, (1 - k / q + k * k) / a0)))


def loudness(x: np.ndarray, gate: bool = True) -> float:
    """Integrated loudness in LUFS (BS.1770 weighting, 400 ms blocks, both gates)."""
    s = x if x.ndim == 2 else np.stack([x, x]) * math.sqrt(0.5)
    n = s.shape[-1]
    m = good(n + ns(0.1))
    y = np.fft.irfft(np.fft.rfft(s, m) * _k_weight(m), m)[:, :n]
    p = np.sum(y ** 2, axis=0)
    w, h = ns(0.4), ns(0.1)
    if n <= w:
        return -0.691 + 10 * math.log10(float(np.mean(p)) + 1e-12)
    cum = np.concatenate([[0.0], np.cumsum(p)])
    at = np.arange(0, n - w + 1, h)
    z = (cum[at + w] - cum[at]) / w
    if not gate:
        return -0.691 + 10 * math.log10(float(np.max(z)) + 1e-12)
    lk = -0.691 + 10 * np.log10(z + 1e-12)
    keep = z[lk > -70.0]
    if not len(keep):
        return -99.0
    rel = -0.691 + 10 * math.log10(float(np.mean(keep))) - 10.0
    keep = z[lk > max(rel, -70.0)]
    return -0.691 + 10 * math.log10(float(np.mean(keep)) + 1e-12)


def punch(x: np.ndarray, window: float = 0.05) -> float:
    """Loudest short stretch, K-weighted, in dB. Used to level one-shots against each other."""
    s = x if x.ndim == 2 else x[None]
    n = s.shape[-1]
    m = good(n + ns(0.1))
    y = np.fft.irfft(np.fft.rfft(s, m) * _k_weight(m), m)[:, :n]
    p = np.mean(y ** 2, axis=0)
    w = min(ns(window), n)
    cum = np.concatenate([[0.0], np.cumsum(p)])
    return 10 * math.log10(float(np.max(cum[w:] - cum[:-w])) / w + 1e-12)


def centroid(x: np.ndarray) -> float:
    s = x if x.ndim == 1 else x.mean(axis=0)
    p = np.abs(np.fft.rfft(s)) ** 2
    f = np.fft.rfftfreq(len(s), 1.0 / SR)
    return float(np.sum(p * f) / (np.sum(p) + 1e-20))
