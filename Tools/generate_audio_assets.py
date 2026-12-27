#!/usr/bin/env python3
"""Render original, loop-safe Japanese-inspired Sudoku audio with stdlib synthesis."""

from array import array
from math import ceil, cos, exp, pi, sin, sqrt
from pathlib import Path
import random
import struct
import wave


ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "SudokuGame" / "Resources" / "Audio"
MUSIC_RATE = 24_000
EFFECT_RATE = 22_050
BPM = 68.0
BEAT = 60.0 / BPM
BARS_PER_LOOP = 8
LOOPS = 5


def midi_hz(note: int) -> float:
    return 440.0 * (2.0 ** ((note - 69) / 12.0))


def add_pluck(left, right, rate, start, note, amplitude=0.15, decay=1.5, pan=0.0, dark=False, cyclic=False, seed=0):
    start_index = round(start * rate)
    length = min(round((decay * 5.0 + 0.04) * rate), round(rate * 3.0))
    frequency = midi_hz(note)
    harmonics = ((1.0, 1.0), (2.01, 0.42), (3.98, 0.18), (5.96, 0.075)) if not dark else ((1.0, 1.0), (2.0, 0.25), (3.0, 0.08))
    rng = random.Random(seed + note * 31 + start_index)
    gain_left = min(1.0, 1.0 - pan)
    gain_right = min(1.0, 1.0 + pan)
    for frame in range(length):
        t = frame / rate
        attack = 1.0 - exp(-t * 145.0)
        sample = 0.0
        for harmonic, level in harmonics:
            harmonic_decay = decay / (1.0 + (harmonic - 1.0) * 0.55)
            sample += level * exp(-t / harmonic_decay) * sin(2.0 * pi * frequency * harmonic * t)
        transient = rng.uniform(-1.0, 1.0) * exp(-t * 430.0) * 0.055
        sample = (sample + transient) * attack * amplitude
        index = start_index + frame
        if cyclic:
            index %= len(left)
        elif index >= len(left):
            break
        left[index] += sample * gain_left
        right[index] += sample * gain_right


def add_flute(left, right, rate, start, note, duration, amplitude=0.055, pan=0.15, cyclic=False):
    start_index = round(start * rate)
    length = min(round((duration + 1.2) * rate), round(rate * 5.0))
    frequency = midi_hz(note)
    rng = random.Random(note * 19 + start_index)
    gain_left = min(1.0, 1.0 - pan)
    gain_right = min(1.0, 1.0 + pan)
    release = 0.9
    for frame in range(length):
        t = frame / rate
        if t < duration:
            envelope = min(1.0, t / 0.32) * min(1.0, (duration - t) / 0.12 + 0.15)
        else:
            envelope = max(0.0, 1.0 - (t - duration) / release)
        vibrato = 1.0 + 0.0045 * sin(2.0 * pi * 4.4 * t)
        phase = 2.0 * pi * frequency * t * vibrato
        breath = rng.uniform(-1.0, 1.0) * 0.018
        sample = (sin(phase) + 0.19 * sin(2.0 * phase + 0.3) + 0.055 * sin(3.0 * phase) + breath) * envelope * amplitude
        index = start_index + frame
        if cyclic:
            index %= len(left)
        elif index >= len(left):
            break
        left[index] += sample * gain_left
        right[index] += sample * gain_right


def add_soft_tap(left, right, rate, start, amplitude=0.12, duration=0.12, pan=0.0, seed=1):
    start_index = round(start * rate)
    length = min(round(duration * rate), round(rate * 0.7))
    rng = random.Random(seed + start_index)
    for frame in range(length):
        t = frame / rate
        envelope = exp(-t * (24.0 / max(duration, 0.01)))
        noise = rng.uniform(-1.0, 1.0) * exp(-t * 145.0)
        body = sin(2.0 * pi * (230.0 - 105.0 * min(1.0, t / duration)) * t)
        sample = amplitude * envelope * (0.55 * body + 0.23 * noise)
        index = start_index + frame
        if index >= len(left):
            break
        left[index] += sample * min(1.0, 1.0 - pan)
        right[index] += sample * min(1.0, 1.0 + pan)


def add_reverb(left, right, rate, circular=False):
    delays = ((0.083, 0.12), (0.151, 0.085), (0.238, 0.058), (0.347, 0.037), (0.491, 0.023))
    dry_left = array("f", left)
    dry_right = array("f", right)
    for delay, amount in delays:
        offset = round(delay * rate)
        for index in range(len(left)):
            target = index + offset
            if circular:
                target %= len(left)
            elif target >= len(left):
                continue
            left[target] += dry_left[index] * amount
            right[target] += dry_right[index] * amount * (0.94 if offset % 2 else 1.0)


def write_wav(path: Path, left, right, rate, repeats=1, target_peak=0.72):
    peak = max(max(abs(value) for value in left), max(abs(value) for value in right), 1e-8)
    gain = min(target_peak / peak, 3.0)
    frame_count = len(left) * repeats
    pcm = array("h")
    for _ in range(repeats):
        for l_value, r_value in zip(left, right):
            pcm.append(max(-32767, min(32767, round(l_value * gain * 32767))))
            pcm.append(max(-32767, min(32767, round(r_value * gain * 32767))))
    if struct.pack("=H", 1) != struct.pack("<H", 1):
        pcm.byteswap()
    path.parent.mkdir(parents=True, exist_ok=True)
    with wave.open(str(path), "wb") as output:
        output.setnchannels(2)
        output.setsampwidth(2)
        output.setframerate(rate)
        output.setnframes(frame_count)
        output.writeframes(pcm.tobytes())


def render_music():
    period_seconds = BARS_PER_LOOP * 4.0 * BEAT
    frames = round(period_seconds * MUSIC_RATE)
    left = array("f", [0.0]) * frames
    right = array("f", [0.0]) * frames
    # D major pentatonic: D, E, F-sharp, A, B. The eight-bar phrase repeats exactly.
    patterns = [
        [(0.00, 62), (1.28, 69), (2.62, 76)],
        [(0.00, 71), (1.48, 74), (2.78, 69)],
        [(0.00, 64), (1.16, 71), (2.58, 78)],
        [(0.00, 69), (1.43, 76), (2.65, 74)],
        [(0.00, 62), (1.36, 66), (2.60, 69)],
        [(0.00, 71), (1.30, 78), (2.72, 74)],
        [(0.00, 64), (1.42, 69), (2.62, 76)],
        [(0.00, 69), (1.24, 74), (2.56, 71)],
    ]
    for bar, notes in enumerate(patterns):
        bar_start = bar * 4.0 * BEAT
        for note_index, (beat, pitch) in enumerate(notes):
            add_pluck(left, right, MUSIC_RATE, bar_start + beat * BEAT, pitch,
                     amplitude=0.105 if note_index else 0.125, decay=1.7,
                     pan=(-0.32 + note_index * 0.31), cyclic=True, seed=68 + bar)
        if bar in (0, 4):
            add_pluck(left, right, MUSIC_RATE, bar_start + 0.04, 50, amplitude=0.045,
                     decay=2.0, pan=-0.18, dark=True, cyclic=True, seed=17 + bar)
        if bar in (2, 6):
            add_pluck(left, right, MUSIC_RATE, bar_start + 0.08, 57, amplitude=0.034,
                     decay=1.6, pan=0.24, dark=True, cyclic=True, seed=29 + bar)
    flute_phrase = ((1, 74, 2.5), (3, 71, 2.6), (5, 69, 2.5), (7, 66, 2.1))
    for bar, pitch, length in flute_phrase:
        add_flute(left, right, MUSIC_RATE, (bar * 4.0 + 0.1) * BEAT, pitch,
                  length * BEAT, amplitude=0.041, pan=0.24, cyclic=True)
    add_reverb(left, right, MUSIC_RATE, circular=True)
    path = OUT / "JapaneseGardenLoop.wav"
    write_wav(path, left, right, MUSIC_RATE, repeats=LOOPS, target_peak=0.68)
    duration = round(period_seconds * LOOPS, 2)
    print(f"{path.name}: {duration}s, {BPM:g} BPM, seamless {BARS_PER_LOOP}-bar cycle x {LOOPS}")


def render_effect(name, seconds, notes=(), flute=None, taps=(), peak=0.50):
    frames = round(seconds * EFFECT_RATE)
    left = array("f", [0.0]) * frames
    right = array("f", [0.0]) * frames
    for start, pitch, amplitude, decay, pan, dark in notes:
        add_pluck(left, right, EFFECT_RATE, start, pitch, amplitude, decay, pan, dark=dark, seed=41)
    if flute:
        start, pitch, duration, amplitude = flute
        add_flute(left, right, EFFECT_RATE, start, pitch, duration, amplitude, pan=0.06)
    for start, amplitude, duration, pan in taps:
        add_soft_tap(left, right, EFFECT_RATE, start, amplitude, duration, pan=pan, seed=67)
    add_reverb(left, right, EFFECT_RATE, circular=False)
    path = OUT / name
    write_wav(path, left, right, EFFECT_RATE, target_peak=peak)
    print(f"{path.name}: {seconds:.2f}s")


def render_effects():
    render_effect("ButtonTap.wav", 0.26, taps=((0.008, 0.18, 0.10, -0.05),), peak=0.34)
    render_effect("CellSelect.wav", 0.36, notes=((0.0, 86, 0.095, 0.24, 0.16, False),), peak=0.34)
    render_effect("CorrectEntry.wav", 0.62, notes=((0.0, 74, 0.10, 0.31, -0.10, False), (0.13, 81, 0.085, 0.30, 0.12, False)), peak=0.40)
    render_effect("IncorrectEntry.wav", 0.46, notes=((0.0, 59, 0.075, 0.20, 0.0, True), (0.14, 57, 0.064, 0.19, 0.0, True)), peak=0.32)
    render_effect("Hint.wav", 0.86, notes=((0.0, 74, 0.07, 0.55, -0.08, False), (0.16, 81, 0.065, 0.55, 0.09, False)), flute=(0.03, 78, 0.50, 0.026), peak=0.36)
    render_effect("Undo.wav", 0.48, notes=((0.0, 81, 0.07, 0.25, 0.09, False), (0.16, 74, 0.064, 0.22, -0.08, False)), peak=0.34)
    render_effect("Erase.wav", 0.30, taps=((0.0, 0.10, 0.16, 0.06),), notes=((0.01, 62, 0.035, 0.20, -0.05, True),), peak=0.30)
    render_effect("Victory.wav", 2.30, notes=((0.0, 74, 0.085, 0.78, -0.15, False), (0.22, 81, 0.078, 0.78, 0.0, False), (0.46, 86, 0.068, 0.95, 0.13, False), (0.82, 81, 0.050, 0.85, 0.0, False)), flute=(0.18, 74, 1.30, 0.025), peak=0.38)
    render_effect("GameOver.wav", 1.75, notes=((0.0, 71, 0.070, 0.62, 0.08, True), (0.28, 69, 0.060, 0.70, -0.06, True), (0.58, 62, 0.050, 0.80, 0.0, True)), flute=(0.05, 66, 0.72, 0.018), peak=0.34)


if __name__ == "__main__":
    render_music()
    render_effects()
