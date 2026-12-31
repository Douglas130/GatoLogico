#!/usr/bin/env python3
"""Gera os sons próprios do Gato Lógico em assets/sounds/*.wav.

Tudo é sintetizado aqui, sem baixar áudio de terceiros. Formato: WAV PCM
mono 16 bits, 44.1 kHz. Os arquivos são normalizados para não estourar.
"""
from __future__ import annotations

import math
import random
import struct
import wave
from pathlib import Path

SR = 44100
OUT = Path(__file__).resolve().parent.parent / "assets" / "sounds"


def silence(seconds: float) -> list[float]:
    return [0.0] * int(SR * seconds)


def tone(freq: float, seconds: float, amp: float = 1.0, phase: float = 0.0,
         attack: float = 0.004, release: float = 0.03, harmonics: tuple[float, ...] = (1.0,)) -> list[float]:
    n = int(SR * seconds)
    out: list[float] = []
    for i in range(n):
        t = i / SR
        value = 0.0
        for h, h_amp in enumerate(harmonics, start=1):
            value += h_amp * math.sin(2.0 * math.pi * freq * h * t + phase)
        env = 1.0
        if attack > 0.0:
            env *= min(1.0, t / attack)
        if release > 0.0:
            env *= min(1.0, max(0.0, (seconds - t) / release))
        out.append(amp * env * value)
    return out


def mix(target: list[float], source: list[float], offset: float = 0.0, gain: float = 1.0) -> None:
    start = int(SR * offset)
    need = start + len(source)
    if need > len(target):
        target.extend([0.0] * (need - len(target)))
    for i, sample in enumerate(source):
        target[start + i] += gain * sample


def normalize(samples: list[float], peak: float = 0.82) -> list[float]:
    max_abs = max(1e-9, max(abs(x) for x in samples))
    return [x * (peak / max_abs) for x in samples]


def write_wav(name: str, samples: list[float], peak: float = 0.82) -> None:
    samples = normalize(samples, peak)
    # Fade curtinho nas pontas para evitar clique.
    fade = min(int(SR * 0.004), len(samples) // 4)
    for i in range(fade):
        k = i / max(1, fade - 1)
        samples[i] *= k
        samples[-1 - i] *= k
    OUT.mkdir(parents=True, exist_ok=True)
    path = OUT / name
    with wave.open(str(path), "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        frames = bytearray()
        for sample in samples:
            v = int(round(max(-1.0, min(1.0, sample)) * 32767.0))
            frames += struct.pack("<h", v)
        wf.writeframes(bytes(frames))
    print(f"{path.name}: {len(samples) / SR:.2f}s, {path.stat().st_size} bytes")


def make_mark_x() -> None:
    """Rabisco curto de lápis: ruído em banda com duas pinceladas."""
    rng = random.Random(20261230)
    dur = 0.16
    n = int(SR * dur)
    out: list[float] = []
    hp_prev = 0.0
    lp = 0.0
    for i in range(n):
        t = i / SR
        noise = rng.uniform(-1.0, 1.0)
        # Passa-alta simples e passa-baixa para dar corpo de lápis em papel.
        hp = noise - 0.86 * hp_prev
        hp_prev = noise
        lp = lp + 0.42 * (hp - lp)
        grain = 0.72 + 0.28 * math.sin(2.0 * math.pi * 42.0 * t + 0.3)
        # Duas pinceladas curtas com pequeno intervalo.
        stroke1 = math.exp(-((t - 0.042) / 0.030) ** 2)
        stroke2 = 0.78 * math.exp(-((t - 0.105) / 0.035) ** 2)
        env = min(1.0, (stroke1 + stroke2) * 1.35) * grain
        out.append(lp * env * 0.9)
    write_wav("mark_x.wav", out, 0.68)


def make_erase_x() -> None:
    """Bolha estourando: blip senoidal com pitch subindo."""
    dur = 0.13
    n = int(SR * dur)
    out: list[float] = []
    phase = 0.0
    for i in range(n):
        t = i / SR
        u = t / dur
        freq = 330.0 * ((980.0 / 330.0) ** (u ** 0.72))
        phase += 2.0 * math.pi * freq / SR
        env = min(1.0, t / 0.006) * math.exp(-t * 23.0)
        pop = 0.94 * math.sin(phase) + 0.10 * math.sin(2.0 * phase)
        # Pequeno estalo de bolha no início.
        if i < int(SR * 0.008):
            pop += 0.18 * (1.0 - i / (SR * 0.008))
        out.append(env * pop)
    write_wav("erase_x.wav", out, 0.72)


def make_cat_correct() -> None:
    """Acerto: sininhos suaves com um miadinho curto e discreto."""
    out = silence(0.52)
    # Arpejo curto e redondo.
    mix(out, tone(783.99, 0.18, 0.55, attack=0.004, release=0.10,
                  harmonics=(1.0, 0.25, 0.08)), 0.0)
    mix(out, tone(1046.50, 0.20, 0.50, attack=0.004, release=0.12,
                  harmonics=(1.0, 0.22, 0.06)), 0.065)
    mix(out, tone(1318.51, 0.28, 0.42, attack=0.004, release=0.18,
                  harmonics=(1.0, 0.18, 0.04)), 0.13)
    # Miadinho sintetizado bem leve: glide de pitch com formantes simples.
    meow_dur = 0.24
    meow_n = int(SR * meow_dur)
    meow: list[float] = []
    phase = 0.0
    for i in range(meow_n):
        t = i / SR
        u = t / meow_dur
        # Sobe e desce suavemente, como um "mrr-iau" curto.
        freq = 620.0 + 310.0 * math.sin(math.pi * min(1.0, u * 1.15)) - 120.0 * u
        phase += 2.0 * math.pi * freq / SR
        w = min(1.0, t / 0.035) * min(1.0, max(0.0, (meow_dur - t) / 0.09))
        # Harmônicos com peso de vogal, sem ser estridente.
        v = (0.52 * math.sin(phase)
             + 0.24 * math.sin(2.0 * phase + 0.2)
             + 0.09 * math.sin(3.0 * phase + 0.7)
             + 0.03 * math.sin(4.0 * phase))
        meow.append(v * w)
    mix(out, meow, 0.035, 0.30)
    write_wav("cat_correct.wav", out, 0.78)


def make_cat_wrong() -> None:
    """Gato errado: dois baques graves e abafados, sem agressividade."""
    out = silence(0.34)
    for start, f1, f2 in ((0.0, 196.0, 150.0), (0.13, 170.0, 126.0)):
        n = int(SR * 0.16)
        seg: list[float] = []
        phase = 0.0
        for i in range(n):
            t = i / SR
            u = t / 0.16
            freq = f1 + (f2 - f1) * u
            phase += 2.0 * math.pi * freq / SR
            env = min(1.0, t / 0.008) * math.exp(-t * 15.0)
            seg.append(env * (0.78 * math.sin(phase) + 0.16 * math.sin(2.0 * phase)))
        mix(out, seg, start, 0.72)
    write_wav("cat_wrong.wav", out, 0.68)


def make_victory() -> None:
    """Vitória: arpejo alegre e brilho final."""
    out = silence(1.35)
    notes = [
        (0.00, 523.25, 0.34, 0.42),
        (0.11, 659.25, 0.34, 0.42),
        (0.22, 783.99, 0.36, 0.45),
        (0.34, 1046.50, 0.55, 0.48),
        (0.48, 1318.51, 0.55, 0.34),
        (0.62, 1567.98, 0.65, 0.28),
    ]
    for offset, freq, dur, amp in notes:
        mix(out, tone(freq, dur, amp, attack=0.006, release=min(0.25, dur * 0.6),
                      harmonics=(1.0, 0.22, 0.08, 0.03)), offset)
    # Acorde final macio.
    for freq, amp in ((523.25, 0.20), (659.25, 0.17), (783.99, 0.16)):
        mix(out, tone(freq, 0.72, amp, attack=0.02, release=0.45,
                      harmonics=(1.0, 0.16, 0.05)), 0.56)
    write_wav("victory.wav", out, 0.86)


def make_button() -> None:
    """Clique de botão: tique curto e macio."""
    out = silence(0.075)
    n = int(SR * 0.065)
    phase = 0.0
    seg: list[float] = []
    for i in range(n):
        t = i / SR
        u = t / 0.065
        freq = 720.0 - 210.0 * u
        phase += 2.0 * math.pi * freq / SR
        env = min(1.0, t / 0.003) * math.exp(-t * 42.0)
        seg.append(env * (0.78 * math.sin(phase) + 0.18 * math.sin(2.0 * phase)))
    mix(out, seg, 0.0, 0.85)
    write_wav("button.wav", out, 0.52)


def make_line_complete() -> None:
    """Linha/coluna completa: onda luminosa subindo com sinos."""
    out = silence(0.72)
    dur = 0.60
    n = int(SR * dur)
    sweep: list[float] = []
    phase = 0.0
    for i in range(n):
        t = i / SR
        u = t / dur
        freq = 440.0 * ((1760.0 / 440.0) ** (u ** 1.25))
        phase += 2.0 * math.pi * freq / SR
        trem = 0.72 + 0.28 * math.sin(2.0 * math.pi * 13.0 * t)
        env = math.sin(math.pi * min(1.0, u * 1.05)) ** 0.8
        sweep.append(0.50 * env * trem * (math.sin(phase) + 0.18 * math.sin(2.0 * phase)))
    mix(out, sweep, 0.0, 0.55)
    for offset, freq, amp in ((0.0, 880.0, 0.28), (0.10, 1174.66, 0.26),
                              (0.20, 1567.98, 0.24), (0.31, 2093.0, 0.18)):
        mix(out, tone(freq, 0.30, amp, attack=0.004, release=0.20,
                      harmonics=(1.0, 0.15, 0.04)), offset)
    write_wav("line_complete.wav", out, 0.78)


def make_reveal() -> None:
    """Revelar gato: brilho curto de descoberta."""
    out = silence(0.62)
    for offset, freq, amp in ((0.0, 659.25, 0.22), (0.08, 987.77, 0.22),
                              (0.16, 1318.51, 0.24), (0.24, 1975.53, 0.18)):
        mix(out, tone(freq, 0.34, amp, attack=0.004, release=0.22,
                      harmonics=(1.0, 0.16, 0.05)), offset)
    # Pequeno "pop" luminoso.
    n = int(SR * 0.16)
    pop: list[float] = []
    phase = 0.0
    for i in range(n):
        t = i / SR
        u = t / 0.16
        freq = 520.0 + 460.0 * u
        phase += 2.0 * math.pi * freq / SR
        env = math.sin(math.pi * u) ** 1.2
        pop.append(env * math.sin(phase))
    mix(out, pop, 0.02, 0.22)
    write_wav("reveal.wav", out, 0.74)


def make_answer_right() -> None:
    """Acerto na pergunta: dois sinos macios e ascendentes."""
    out = silence(0.44)
    for offset, freq, amp in ((0.0, 659.25, 0.48), (0.085, 880.0, 0.48),
                              (0.17, 1318.51, 0.34)):
        mix(out, tone(freq, 0.26, amp, attack=0.004, release=0.18,
                      harmonics=(1.0, 0.20, 0.06)), offset)
    write_wav("answer_right.wav", out, 0.66)


def make_answer_wrong() -> None:
    """Erro na pergunta: descida curta e abafada, sem punição sonora agressiva."""
    out = silence(0.32)
    for offset, freq, amp in ((0.0, 392.0, 0.50), (0.12, 311.13, 0.44)):
        mix(out, tone(freq, 0.20, amp, attack=0.006, release=0.15,
                      harmonics=(1.0, 0.18, 0.05)), offset)
    write_wav("answer_wrong.wav", out, 0.52)


def make_life_lost() -> None:
    """Vida perdida na pergunta: baque grave curto + estalo suave de coração."""
    out = silence(0.50)
    # Baque grave descendente e abafado.
    dur = 0.34
    n = int(SR * dur)
    seg: list[float] = []
    phase = 0.0
    for i in range(n):
        t = i / SR
        u = t / dur
        freq = 330.0 * ((150.0 / 330.0) ** (u ** 0.8))
        phase += 2.0 * math.pi * freq / SR
        env = min(1.0, t / 0.008) * math.exp(-t * 9.0)
        seg.append(env * (0.80 * math.sin(phase) + 0.18 * math.sin(2.0 * phase)))
    mix(out, seg, 0.0, 0.80)
    # Estalo curto de "quebra" no início, sem estridência.
    rng = random.Random(77)
    crack_n = int(SR * 0.035)
    crack: list[float] = []
    prev = 0.0
    for i in range(crack_n):
        t = i / SR
        noise = rng.uniform(-1.0, 1.0)
        hp = noise - 0.82 * prev
        prev = noise
        env = math.exp(-t * 110.0) * min(1.0, t / 0.002)
        crack.append(hp * env)
    mix(out, crack, 0.012, 0.32)
    write_wav("life_lost.wav", out, 0.70)


def make_music() -> None:
    """Loop musical próprio, suave e baixo: progressão C-G-Am-F com arpejo.

    O arquivo é curto (9,6 s) e o SoundFx configura repetição em loop.
    """
    chord_dur = 2.4
    total = chord_dur * 4
    out = silence(total + 0.4)
    # (baixo, notas do acorde, arpejo)
    chords = [
        (130.81, [261.63, 329.63, 392.00], [523.25, 659.25, 783.99]),  # C
        (98.00, [196.00, 246.94, 293.66], [392.00, 493.88, 587.33]),   # G
        (110.00, [220.00, 261.63, 329.63], [440.00, 523.25, 659.25]),  # Am
        (87.31, [174.61, 220.00, 261.63], [349.23, 440.00, 523.25]),   # F
    ]
    for ci, (bass, pad, arp) in enumerate(chords):
        start = ci * chord_dur
        # Colchão macio do acorde.
        for freq in pad:
            seg = tone(freq, chord_dur + 0.25, amp=0.055, attack=0.35, release=0.65,
                       harmonics=(1.0, 0.22, 0.08))
            mix(out, seg, start, 1.0)
        # Baixo no início e na metade.
        for off in (0.0, chord_dur * 0.5):
            seg = tone(bass, 1.05, amp=0.10, attack=0.02, release=0.22,
                       harmonics=(1.0, 0.18))
            mix(out, seg, start + off, 1.0)
        # Arpejo em oitavas, oito notas por acorde.
        step = chord_dur / 8.0
        pattern = [0, 1, 2, 1, 2, 1, 0, 1]
        for i, idx in enumerate(pattern):
            freq = arp[idx % len(arp)]
            seg = tone(freq, 0.42, amp=0.075, attack=0.006, release=0.16,
                       harmonics=(1.0, 0.12))
            mix(out, seg, start + i * step, 1.0)
    # Normaliza com pico baixo de propósito; o volume final ainda é ajustado no jogo.
    write_wav("music_loop.wav", out, 0.55)


def main() -> None:
    make_mark_x()
    make_erase_x()
    make_cat_correct()
    make_cat_wrong()
    make_victory()
    make_button()
    make_line_complete()
    make_reveal()
    make_answer_right()
    make_answer_wrong()
    make_life_lost()
    make_music()


if __name__ == "__main__":
    main()
