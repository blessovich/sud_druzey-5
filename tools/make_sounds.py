#!/usr/bin/env python3
"""Синтезирует короткие звуки интерфейса. Запуск из корня проекта."""
import math, random, struct, wave

RATE = 44100
random.seed(7)


def save(name, seconds, fn):
    n = int(RATE * seconds)
    data = [fn(i / RATE) * min(1, i / 200) * min(1, (n - i) / 400) for i in range(n)]
    with wave.open(f"assets/audio/{name}.wav", "wb") as f:
        f.setnchannels(1); f.setsampwidth(2); f.setframerate(RATE)
        f.writeframes(b"".join(struct.pack("<h", int(max(-1, min(1, v)) * 30000)) for v in data))


def tone(f, t):
    return math.sin(2 * math.pi * f * t)


save("click", 0.12, lambda t: 0.6 * tone(520 + 2400 * t, t) * math.exp(-28 * t))
save("back", 0.14, lambda t: 0.6 * tone(640 - 1500 * t, t) * math.exp(-22 * t))
save("start", 0.45, lambda t: 0.35 * sum(tone(f, t - d) * math.exp(-9 * (t - d))
     for f, d in ((523, 0), (659, 0.08), (784, 0.16)) if t >= d))
save("gavel", 0.35, lambda t: (0.7 * tone(150, t) + 0.3 * tone(410, t)) * math.exp(-18 * t)
     + 0.6 * random.uniform(-1, 1) * math.exp(-120 * t))
save("honk", 0.28, lambda t: 0.25 * sum(tone(290 * k * (1 - 0.25 * t), t) / k for k in (1, 2, 3, 5))
     * math.sin(math.pi * t / 0.28))
