import math, struct, wave, sys, os
SR = 16000
def tone(freqs, dur, vol=0.5):
    n = int(SR * dur); out = []
    for i in range(n):
        t = i / SR
        env = min(1.0, t / 0.01) * math.exp(-4.0 * t / dur)  # quick attack, decay
        s = sum(math.sin(2 * math.pi * f * t) for f in freqs) / len(freqs)
        out.append(s * env * vol)
    return out
def silence(d): return [0.0] * int(SR * d)
def write(path, samples):
    with wave.open(path, "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes(b"".join(struct.pack("<h", int(max(-1, min(1, s)) * 32767)) for s in samples))
d = sys.argv[1]
write(os.path.join(d, "wake.wav"), tone([880, 1320], 0.12) + tone([1175, 1760], 0.18))
write(os.path.join(d, "error.wav"), tone([440], 0.18) + silence(0.05) + tone([330], 0.3))
write(os.path.join(d, "timer.wav"), (tone([1047, 1568], 0.15) + silence(0.08)) * 3)
