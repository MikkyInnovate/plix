"""Synthesise the S07 'box opens' sound: a soft cardboard pop, a flap puff and a short paper rustle.
Pure stdlib, deterministic (seeded). Mono, 16-bit, 32 kHz."""
import math, random, struct, sys, wave

SR, DUR = 32000, 0.34
N = int(SR * DUR)
rnd = random.Random(7)
out = [0.0] * N

def biquad(xs, kind, f, q):
    w = 2 * math.pi * f / SR; a = math.sin(w) / (2 * q); c = math.cos(w)
    if kind == 'bp': b0, b1, b2 = a, 0, -a
    else:            b0, b1, b2 = (1 - c) / 2, 1 - c, (1 - c) / 2  # lowpass
    a0, a1, a2 = 1 + a, -2 * c, 1 - a
    y, x1, x2, y1, y2 = [], 0, 0, 0, 0
    for x in xs:
        v = (b0 * x + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2) / a0
        x2, x1, y2, y1 = x1, x, y1, v
        y.append(v)
    return y

noise = [rnd.uniform(-1, 1) for _ in range(N)]

# 1. the pop: a short pitch-dropping thump (cardboard giving way)
ph = 0.0
for i in range(N):
    t = i / SR
    f = 70 + 120 * math.exp(-t / 0.025)
    ph += 2 * math.pi * f / SR
    env = min(1, t / 0.002) * math.exp(-t / 0.038)
    out[i] += 0.6 * env * math.sin(ph)

# 2. the tape letting go: a 4 ms bright click
click = biquad(noise, 'bp', 3800, 0.9)
for i in range(int(SR * 0.004)):
    out[i] += 1.4 * click[i] * (1 - i / (SR * 0.004))

# 3. the flaps: two soft air puffs ~70 ms apart (the reveal's flap gap)
puff = biquad(biquad(noise, 'lp', 700, 0.7), 'lp', 700, 0.7)
for start, amp in ((0.075, 1.3), (0.145, 1.0)):
    s = int(SR * start)
    for i in range(s, N):
        t = (i - s) / SR
        out[i] += amp * puff[i] * min(1, t / 0.006) * math.exp(-t / 0.035)

# 4. the paper: band-passed noise in little crackly grains, fading out
paper = biquad(biquad(noise, 'bp', 2600, 0.8), 'bp', 4200, 1.2)
grain, g_left = 0.0, 0
for i in range(N):
    t = i / SR
    if g_left <= 0:
        grain, g_left = rnd.uniform(0.2, 1.0) ** 2, int(SR * rnd.uniform(0.003, 0.011))
    g_left -= 1
    env = 0 if t < 0.02 else min(1, (t - 0.02) / 0.03) * math.exp(-(t - 0.02) / 0.09)
    out[i] += 2.2 * paper[i] * grain * env

# tail fade, normalise to a quiet peak (-5 dBFS): it's a UI sound, not a fanfare
fade = int(SR * 0.03)
for i in range(fade):
    out[N - fade + i] *= 1 - i / fade
peak = max(abs(v) for v in out)
gain = 10 ** (-5 / 20) / peak
path = sys.argv[1]
with wave.open(path, 'wb') as w:
    w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
    w.writeframes(b''.join(struct.pack('<h', int(max(-1, min(1, v * gain)) * 32767)) for v in out))
print(path, N, 'samples')
