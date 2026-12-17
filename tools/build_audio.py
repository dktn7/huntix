#!/usr/bin/env python3
"""Builds every sound HUNTIX plays as a 16-bit mono 22050 Hz WAV file.

Zero dependencies. Run from the repository root:

    python3 tools/build_audio.py

The output lands in audio/sfx and audio/music. Edit the recipes below and run
the script again; do not hand-edit the WAV files. Music loops are built with
wrapped note tails so the end joins the start without a click.
"""

import math
import random
import struct
import wave
from pathlib import Path

RATE = 22050
ROOT = Path(__file__).resolve().parent.parent
SFX_DIR = ROOT / "audio" / "sfx"
MUSIC_DIR = ROOT / "audio" / "music"

TAU = math.tau

# Note frequencies used by the music loops.
D1, A1, BB1, C2, D2, F2, G1 = 36.71, 55.00, 58.27, 65.41, 73.42, 87.31, 49.00
G2, A2, BB2, C3, D3, E3, F3, FSHARP3, G3, A3, BB3, C4, CSHARP4, D4, E4, F4, FSHARP4, G4, A4, BB4, B4, C5, CSHARP5, D5, E5, F5, A5 = (
    98.00, 110.00, 116.54, 130.81, 146.83, 164.81, 174.61, 185.00, 196.00, 220.00,
    233.08, 261.63, 277.18, 293.66, 329.63, 349.23, 369.99, 392.00, 440.00, 466.16,
    493.88, 523.25, 554.37, 587.33, 659.26, 698.46, 880.00,
)


def write_wav(path, samples, peak=0.9):
    top = max(abs(x) for x in samples) or 1.0
    gain = peak / top
    frames = bytearray()
    for value in samples:
        clamped = max(-1.0, min(1.0, value * gain))
        frames.extend(struct.pack("<h", int(round(clamped * 32767.0))))
    path.parent.mkdir(parents=True, exist_ok=True)
    with wave.open(str(path), "wb") as handle:
        handle.setnchannels(1)
        handle.setsampwidth(2)
        handle.setframerate(RATE)
        handle.writeframes(bytes(frames))
    print(f"wrote {path.relative_to(ROOT)}  {len(samples) / RATE:.2f} s")


def silence(seconds):
    return [0.0] * int(round(seconds * RATE))


def add(buf, start_s, sound, gain=1.0, wrap=False):
    start = int(round(start_s * RATE))
    total = len(buf)
    for i, value in enumerate(sound):
        index = start + i
        if wrap:
            buf[index % total] += value * gain
        elif 0 <= index < total:
            buf[index] += value * gain


def osc(shape, phase):
    if shape == "saw":
        return (phase / TAU) % 1.0 * 2.0 - 1.0
    if shape == "square":
        return 1.0 if math.sin(phase) >= 0.0 else -1.0
    if shape == "triangle":
        return 1.0 - 4.0 * abs(((phase / TAU + 0.25) % 1.0) - 0.5)
    return math.sin(phase)


def sweep(f0, f1, seconds, shape="sine", gain=0.5, attack=0.004, release=1.6, curve=1.0, vibrato=0.0):
    count = max(1, int(round(seconds * RATE)))
    phase = 0.0
    out = []
    for i in range(count):
        k = i / (count - 1) if count > 1 else 0.0
        f = f0 + (f1 - f0) * (k ** curve)
        if vibrato:
            f *= 1.0 + vibrato * math.sin(TAU * 28.0 * i / RATE)
        phase += TAU * f / RATE
        env = min(1.0, (i / RATE) / attack) * ((1.0 - k) ** release)
        out.append(osc(shape, phase) * gain * env)
    return out


def tone(freq, seconds, shape="sine", gain=0.4, attack=0.01, release=1.5, cutoff=0.0, detune=0.0):
    count = max(1, int(round(seconds * RATE)))
    phase = 0.0
    phase2 = 0.0
    filtered = 0.0
    alpha = 1.0 - math.exp(-TAU * cutoff / RATE) if cutoff > 0.0 else 1.0
    out = []
    for i in range(count):
        t = i / RATE
        k = i / (count - 1) if count > 1 else 0.0
        phase += TAU * freq / RATE
        phase2 += TAU * freq * (1.0 + detune) / RATE
        raw = osc(shape, phase)
        if detune:
            raw = (raw + osc(shape, phase2)) * 0.5
        if cutoff > 0.0:
            filtered += alpha * (raw - filtered)
            raw = filtered
        env = min(1.0, t / attack) * ((1.0 - k) ** release)
        out.append(raw * gain * env)
    return out


def thump(f0, f1, seconds, gain=0.7, noise=0.0, rng=None, release=1.8):
    count = max(1, int(round(seconds * RATE)))
    phase = 0.0
    out = []
    for i in range(count):
        k = i / (count - 1) if count > 1 else 0.0
        f = f0 + (f1 - f0) * (k ** 0.7)
        phase += TAU * f / RATE
        env = (1.0 - k) ** release
        value = math.sin(phase) * gain * env
        if noise and rng is not None:
            value += rng.uniform(-1.0, 1.0) * noise * ((1.0 - k) ** 8)
        out.append(value)
    return out


def noise_burst(seconds, gain=0.4, lowpass=0.3, attack=0.002, release=1.5, rng=None):
    rng = rng or random.Random(7)
    count = max(1, int(round(seconds * RATE)))
    state = 0.0
    out = []
    for i in range(count):
        k = i / (count - 1) if count > 1 else 0.0
        state += lowpass * (rng.uniform(-1.0, 1.0) - state)
        env = min(1.0, (i / RATE) / attack) * ((1.0 - k) ** release)
        out.append(state * gain * env)
    return out


def mix(*layers):
    length = max(len(layer) for layer in layers)
    out = [0.0] * length
    for layer in layers:
        for i, value in enumerate(layer):
            out[i] += value
    return out


# --- Sound effects ---------------------------------------------------------


def sfx_swing_light():
    rng = random.Random(11)
    seconds = 0.14
    count = int(seconds * RATE)
    state = 0.0
    out = []
    phase = 0.0
    for i in range(count):
        k = i / (count - 1)
        cutoff = 0.08 + 0.55 * math.sin(math.pi * k)
        state += cutoff * (rng.uniform(-1.0, 1.0) - state)
        phase += TAU * (880.0 - 560.0 * k) / RATE
        env = (math.sin(math.pi * k) ** 1.3)
        out.append((state * 0.9 + math.sin(phase) * 0.25) * env)
    return out


def sfx_swing_heavy():
    rng = random.Random(12)
    seconds = 0.26
    whoosh = noise_burst(seconds, gain=0.55, lowpass=0.07, attack=0.02, release=1.4, rng=rng)
    blade = sweep(300.0, 95.0, seconds, "saw", gain=0.28, attack=0.015, release=1.7)
    return mix(whoosh, blade)


def sfx_hit():
    rng = random.Random(13)
    body = thump(190.0, 52.0, 0.17, gain=0.75, noise=0.32, rng=rng)
    knock = sweep(420.0, 120.0, 0.06, "square", gain=0.16, attack=0.001, release=2.0)
    return mix(body, knock)


def sfx_kill():
    rng = random.Random(14)
    first = sweep(520.0, 1040.0, 0.22, "triangle", gain=0.5, attack=0.004, release=1.4)
    sparkle = tone(1568.0, 0.22, "sine", gain=0.18, attack=0.002, release=2.6)
    burst = noise_burst(0.1, gain=0.22, lowpass=0.6, rng=rng)
    return mix(first, sparkle, burst)


def sfx_hurt():
    rng = random.Random(15)
    voice = sweep(255.0, 100.0, 0.23, "saw", gain=0.5, attack=0.003, release=1.5)
    grit = noise_burst(0.12, gain=0.28, lowpass=0.25, rng=rng)
    return mix(voice, grit)


def sfx_down():
    rng = random.Random(16)
    fall = sweep(190.0, 44.0, 0.62, "saw", gain=0.55, attack=0.005, release=1.2)
    sub = sweep(110.0, 34.0, 0.7, "sine", gain=0.48, attack=0.01, release=1.1)
    rumble = noise_burst(0.55, gain=0.2, lowpass=0.04, attack=0.04, release=1.5, rng=rng)
    return mix(fall, sub, rumble)


def sfx_upgrade():
    out = silence(0.4)
    for index, note in enumerate((D5, A5, D5 * 2.0)):
        add(out, index * 0.075, tone(note, 0.28, "triangle", gain=0.45, attack=0.003, release=2.2))
        add(out, index * 0.075, tone(note, 0.2, "sine", gain=0.3, attack=0.003, release=2.4))
    return out


def sfx_wave():
    out = silence(0.45)
    for note in (D3, A3, D4):
        add(out, 0.0, tone(note, 0.42, "triangle", gain=0.3, attack=0.04, release=1.2, detune=0.004))
    add(out, 0.0, thump(92.0, 58.0, 0.22, gain=0.5))
    add(out, 0.0, noise_burst(0.25, gain=0.18, lowpass=0.08, attack=0.03, release=1.4))
    return out


def sfx_win():
    out = silence(0.95)
    notes = (D4, F4, A4, D5, F5)
    for index, note in enumerate(notes):
        start = index * 0.09
        add(out, start, tone(note, 0.55, "triangle", gain=0.38, attack=0.004, release=1.8))
        add(out, start, tone(note * 2.0, 0.35, "sine", gain=0.12, attack=0.003, release=2.4))
    add(out, 0.0, tone(D3, 0.85, "sine", gain=0.26, attack=0.05, release=1.4))
    return out


def sfx_loss():
    out = silence(1.05)
    for index, note in enumerate((D4, C4, A3, D3)):
        start = index * 0.13
        add(out, start, tone(note, 0.65, "saw", gain=0.28, attack=0.006, release=1.5, cutoff=900.0))
        add(out, start, tone(note / 2.0, 0.75, "sine", gain=0.28, attack=0.02, release=1.3))
    add(out, 0.0, noise_burst(0.9, gain=0.1, lowpass=0.04, attack=0.1, release=1.2))
    return out


def sfx_step():
    rng = random.Random(21)
    return mix(thump(115.0, 55.0, 0.075, gain=0.55, noise=0.18, rng=rng, release=2.2),
               noise_burst(0.05, gain=0.18, lowpass=0.14, rng=rng))


def sfx_land():
    rng = random.Random(22)
    return mix(thump(96.0, 42.0, 0.18, gain=0.7, noise=0.28, rng=rng),
               noise_burst(0.13, gain=0.22, lowpass=0.09, attack=0.002, release=1.8, rng=rng))


def sfx_respawn():
    rng = random.Random(23)
    air = sweep(280.0, 920.0, 0.46, "triangle", gain=0.36, attack=0.05, release=1.0, vibrato=0.01)
    shimmer = tone(1840.0, 0.42, "sine", gain=0.12, attack=0.05, release=2.0)
    breath = noise_burst(0.4, gain=0.12, lowpass=0.5, attack=0.06, release=1.4, rng=rng)
    return mix(air, shimmer, breath)


def sfx_enemy_windup():
    rising = sweep(170.0, 560.0, 0.3, "triangle", gain=0.5, attack=0.015, release=0.5, curve=1.6, vibrato=0.02)
    high = sweep(340.0, 1120.0, 0.3, "sine", gain=0.16, attack=0.02, release=0.6, curve=1.6)
    return mix(rising, high)


def sfx_enemy_swing():
    rng = random.Random(24)
    whoosh = noise_burst(0.17, gain=0.5, lowpass=0.09, attack=0.01, release=1.5, rng=rng)
    edge = sweep(360.0, 110.0, 0.17, "saw", gain=0.28, attack=0.01, release=1.6)
    return mix(whoosh, edge)


def sfx_bolt_fire():
    rng = random.Random(25)
    zap = sweep(1050.0, 210.0, 0.24, "saw", gain=0.44, attack=0.002, release=1.3, curve=0.7)
    ring = sweep(1600.0, 500.0, 0.2, "triangle", gain=0.22, attack=0.002, release=1.6)
    burst = noise_burst(0.08, gain=0.26, lowpass=0.7, rng=rng)
    return mix(zap, ring, burst)


def sfx_menu_move():
    return mix(tone(780.0, 0.055, "sine", gain=0.5, attack=0.002, release=1.8),
               tone(1560.0, 0.035, "triangle", gain=0.12, attack=0.001, release=2.5))


def sfx_menu_confirm():
    out = silence(0.17)
    add(out, 0.0, tone(660.0, 0.09, "triangle", gain=0.42, attack=0.002, release=1.7))
    add(out, 0.055, tone(990.0, 0.11, "triangle", gain=0.42, attack=0.002, release=1.8))
    return out


def sfx_menu_back():
    out = silence(0.16)
    add(out, 0.0, tone(540.0, 0.09, "triangle", gain=0.38, attack=0.002, release=1.8))
    add(out, 0.05, tone(360.0, 0.11, "triangle", gain=0.36, attack=0.002, release=1.9))
    return out


# --- Music loops -----------------------------------------------------------


def bell(freq, seconds, gain, decay=2.2):
    count = int(seconds * RATE)
    out = []
    active = [0.0, 0.0, 0.0]
    for i in range(count):
        t = i / RATE
        env = math.exp(-decay * t)
        attack = min(1.0, t / 0.006)
        phase = TAU * freq * t
        value = math.sin(phase) * 0.62
        value += math.sin(phase * 2.0) * 0.22 * math.exp(-decay * 2.0 * t)
        value += math.sin(phase * 3.0) * 0.08 * math.exp(-decay * 3.2 * t)
        out.append(value * gain * env * attack)
    # Materialise state to keep the helper simple and deterministic.
    _ = active
    return out


def build_title_music():
    duration = 24.0
    buf = silence(duration)
    beat = 0.75  # 80 BPM, 32 beats
    chords = [
        (D1 * 2.0, [D3, F3, A3, D4]),
        (BB1 * 2.0, [BB2, D3, F3, A3]),
        (G1 * 2.0, [G2, BB2, D3, G3]),
        (A1 * 2.0, [A2, CSHARP4 * 0.5, E3, A3]),
    ]
    for index, (root, notes) in enumerate(chords):
        start = index * beat * 8.0
        add(buf, start, tone(root, beat * 8.0, "sine", gain=0.26, attack=0.5, release=0.14), wrap=True)
        add(buf, start, tone(root, beat * 8.0, "triangle", gain=0.12, attack=0.8, release=0.2), wrap=True)
        for note in notes:
            add(buf, start, tone(note, beat * 8.0, "triangle", gain=0.075, attack=1.4, release=0.25, detune=0.003), wrap=True)
            add(buf, start, tone(note * 2.0, beat * 8.0, "sine", gain=0.03, attack=2.0, release=0.3), wrap=True)
    # Slow heartbeat under the pads.
    for i in range(16):
        at = i * beat * 2.0
        add(buf, at, thump(62.0, 40.0, 0.42, gain=0.24), wrap=True)
        add(buf, at, noise_burst(0.18, gain=0.05, lowpass=0.05, attack=0.01, release=2.0), wrap=True)
    # Sparse bell motif, one chord per two bars.
    motif = [
        [(D4, 0.0), (A4, 2.0), (F4, 4.0), (E4, 5.0), (D4, 6.0)],
        [(D4, 0.0), (BB4, 2.0), (G4, 4.0), (F4, 5.0), (D4, 6.0)],
        [(G4, 0.0), (D5, 2.0), (BB4, 4.0), (A4, 5.0), (G4, 6.0)],
        [(A4, 0.0), (E5, 2.0), (CSHARP5, 4.0), (B4, 5.0), (A4, 6.0)],
    ]
    for index, phrase in enumerate(motif):
        phrase_start = index * beat * 8.0
        for note, at_beat in phrase:
            at = phrase_start + at_beat * beat
            voice = bell(note, 2.4, 0.2, decay=1.5)
            add(buf, at, voice, wrap=True)
            add(buf, at + beat * 0.5, voice, gain=0.35, wrap=True)
            add(buf, at + beat * 1.0, voice, gain=0.16, wrap=True)
    # Airy texture: one soft swell every bar.
    for i in range(16):
        add(buf, i * beat * 2.0, noise_burst(1.2, gain=0.035, lowpass=0.04, attack=0.4, release=1.4), wrap=True)
    return buf


def build_combat_music():
    duration = 30.0
    buf = silence(duration)
    beat = 0.46875  # 128 BPM, 64 beats
    step = beat / 4.0
    bars = 16
    roots = [D2, D2, BB1, C2, D2, D2, F2, A1]  # one root per two bars
    arps = [
        [D4, F4, A4, D5],
        [D4, F4, A4, D5],
        [BB3, D4, F4, BB4],
        [C4, E4, G4, C5],
        [D4, F4, A4, D5],
        [D4, F4, A4, D5],
        [F4, A4, C5, F5],
        [A3, CSHARP4, E4, A4],
    ]
    arp_order = [0, 1, 2, 3, 2, 1, 0, 1, 2, 3, 2, 1, 0, 1, 2, 3]

    for bar in range(bars):
        bar_start = bar * 4.0 * beat
        chord_index = bar // 2
        root = roots[chord_index]
        chord = arps[chord_index]

        # Kick on every beat, with a pushed eighth before beat four.
        for local in (0.0, 1.0, 2.0, 2.5, 3.0):
            at = bar_start + local * beat
            add(buf, at, thump(150.0, 42.0, 0.2, gain=0.58, noise=0.2, rng=random.Random(bar * 7 + int(local * 2))), wrap=True)
        # Snare on beats two and four.
        for local in (1.0, 3.0):
            at = bar_start + local * beat
            snare = mix(
                noise_burst(0.14, gain=0.3, lowpass=0.55, attack=0.001, release=2.4, rng=random.Random(bar * 11 + int(local))),
                thump(190.0, 120.0, 0.09, gain=0.16),
            )
            add(buf, at, snare, wrap=True)
        # Closed hats on eighths and sixteenths, softened on off steps.
        for s in range(16):
            if s % 2 == 0 or s % 4 == 3:
                at = bar_start + s * step
                accent = 0.085 if s % 4 == 0 else 0.05
                add(buf, at, noise_burst(0.035, gain=accent, lowpass=0.9, attack=0.001, release=2.6, rng=random.Random(bar * 31 + s)), wrap=True)
        # Driving bass on eighth notes, octave jump on the second half.
        for s in range(0, 16, 2):
            at = bar_start + s * step
            note = root * (2.0 if (s // 2) % 4 == 2 else 1.0)
            add(buf, at, tone(note, 0.2, "saw", gain=0.22, attack=0.004, release=1.1, cutoff=380.0), wrap=True)
            add(buf, at, tone(note, 0.2, "sine", gain=0.16, attack=0.004, release=1.4), wrap=True)
        # Sixteenth-note arpeggio in the upper register.
        for s in range(16):
            at = bar_start + s * step
            note = chord[arp_order[s]]
            add(buf, at, tone(note, 0.13, "saw", gain=0.075, attack=0.003, release=1.8, cutoff=2300.0), wrap=True)
            if s % 4 == 0:
                add(buf, at, tone(note * 2.0, 0.1, "triangle", gain=0.035, attack=0.003, release=2.0), wrap=True)
        # Low pad under each bar.
        for note in chord[:3]:
            add(buf, bar_start, tone(note / 2.0, 4.0 * beat, "triangle", gain=0.06, attack=0.5, release=0.5, detune=0.004), wrap=True)

    # Riser into the loop point every four bars, wrapped so the tail meets the start.
    for bar in (3, 7, 11, 15):
        at = (bar + 1) * 4.0 * beat - 1.0 * beat
        riser = sweep(200.0, 1600.0, 1.0 * beat, "saw", gain=0.05, attack=0.3, release=0.5, curve=1.8)
        add(buf, at, riser, wrap=True)
    return buf


def sfx_vrael_entrance():
    """Access relay, steel footfalls and a detuned furnace chord."""
    rng = random.Random(312)
    samples = []
    rumble = 0.0
    for i in range(int(5.6 * RATE)):
        t = i / RATE
        rumble += 0.06 * (rng.uniform(-1, 1) - rumble)
        sound = (rumble + 0.12 * math.sin(TAU * D1 * t)) * min(1, t * 3)
        for start in (0.17, 0.33):
            x = t - start
            if 0 <= x < 0.13:
                sound += 0.085 * math.sin(TAU * 1230 * x) * math.exp(-36 * x)
        for start, strength in ((0.56, 0.4), (0.97, 0.65), (1.32, 0.95), (1.67, 1.3), (3.53, 1.15), (4.16, 1.55), (4.59, 1.05), (5.02, 1.2)):
            x = t - start
            if 0 <= x < 1.5:
                sound += strength * (math.sin(TAU * (42*x + 2.8*(1-math.exp(-32*x)))) * math.exp(-7*x)
                                     + 1.7 * rumble * math.exp(-12*x)
                                     + 0.08 * math.sin(TAU * 723 * x) * math.exp(-9*x))
        # Metal tearing loose, then short scattering impacts after the slam.
        for start, hz in ((3.53, 112), (3.59, 328), (3.72, 551), (4.22, 214), (4.32, 456), (4.55, 660)):
            dt = t - start
            if 0 <= dt < 0.5:
                sound += (0.32 * rng.uniform(-1, 1) + 0.14 * math.sin(TAU * hz * dt)) * math.exp(-11*dt)
        x = t - 1.67
        if x > 0:
            chord = sum(math.sin(TAU * f * x) for f in (D2, 74.1, A2, 146.8, 221.3))
            sound += 0.31 * math.tanh(chord * 1.5) * math.exp(-0.85*x)
        samples.append(sound * min(1, (5.6-t)*5))
    return samples


SFX = {
    "vrael_entrance": sfx_vrael_entrance,
    "swing_light": sfx_swing_light,
    "swing_heavy": sfx_swing_heavy,
    "hit": sfx_hit,
    "kill": sfx_kill,
    "hurt": sfx_hurt,
    "down": sfx_down,
    "upgrade": sfx_upgrade,
    "wave": sfx_wave,
    "win": sfx_win,
    "loss": sfx_loss,
    "step": sfx_step,
    "land": sfx_land,
    "respawn": sfx_respawn,
    "enemy_windup": sfx_enemy_windup,
    "enemy_swing": sfx_enemy_swing,
    "bolt_fire": sfx_bolt_fire,
    "menu_move": sfx_menu_move,
    "menu_confirm": sfx_menu_confirm,
    "menu_back": sfx_menu_back,
}


def main():
    for name, builder in SFX.items():
        write_wav(SFX_DIR / f"{name}.wav", builder(), peak=0.86)
    write_wav(MUSIC_DIR / "title_music.wav", build_title_music(), peak=0.8)
    write_wav(MUSIC_DIR / "combat_music.wav", build_combat_music(), peak=0.84)


if __name__ == "__main__":
    main()
