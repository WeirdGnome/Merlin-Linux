#!/usr/bin/env python3
import os
import struct
import subprocess
import wave
import numpy as np

SAMPLE_RATE = 44100
OUT_DIR = os.environ.get("OUT_DIR") or os.path.expanduser("~/.trinity/share/sounds/PlastikEvolution")
os.makedirs(OUT_DIR, exist_ok=True)


def save_sound(name: str, samples: np.ndarray) -> None:
    samples = np.asarray(samples, dtype=np.float64)
    if samples.size == 0:
        return

    peak = np.max(np.abs(samples))
    if peak > 0:
        samples = samples / peak * 0.85

    fade_len = min(int(0.008 * SAMPLE_RATE), len(samples) // 4)
    if fade_len > 0:
        fade_in = np.linspace(0.0, 1.0, fade_len)
        fade_out = np.linspace(1.0, 0.0, fade_len)
        samples[:fade_len] *= fade_in
        samples[-fade_len:] *= fade_out

    wav_path = os.path.join(OUT_DIR, f"{name}.wav")
    ogg_path = os.path.join(OUT_DIR, f"{name}.ogg")

    with wave.open(wav_path, "w") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SAMPLE_RATE)
        pcm = np.int16(np.clip(samples, -1.0, 1.0) * 32767)
        wf.writeframes(struct.pack(f"<{len(pcm)}h", *pcm))

    try:
        subprocess.run(
            [
                "ffmpeg",
                "-y",
                "-loglevel",
                "error",
                "-i",
                wav_path,
                "-c:a",
                "libvorbis",
                "-q:a",
                "4",
                ogg_path,
            ],
            check=True,
        )
        os.remove(wav_path)
    except Exception:
        # Jeśli ffmpeg nie jest zainstalowany, zostaje plik .wav
        pass


def tone(
    freq: float,
    duration: float,
    start: float = 0.0,
    amp: float = 1.0,
    decay: float = 4.0,
) -> np.ndarray:
    n = int(duration * SAMPLE_RATE)
    s_idx = int(start * SAMPLE_RATE)
    out = np.zeros(s_idx + max(n, 0), dtype=np.float64)
    if n <= 0:
        return out
    t = np.linspace(0, duration, n, endpoint=False)
    env = amp * np.exp(-decay * t / max(duration, 1e-6))
    wave_sig = env * (
        0.8 * np.sin(2 * np.pi * freq * t)
        + 0.2 * np.sin(2 * np.pi * freq * 2.0 * t)
    )
    out[s_idx : s_idx + n] += wave_sig
    return out


def sweep(
    f_start: float,
    f_end: float,
    duration: float,
    amp: float = 0.7,
    decay: float = 45.0,
) -> np.ndarray:
    n = int(duration * SAMPLE_RATE)
    if n <= 0:
        return np.zeros(0, dtype=np.float64)
    t = np.linspace(0, duration, n, endpoint=False)
    freqs = np.linspace(f_start, f_end, n)
    phase = 2 * np.pi * np.cumsum(freqs) / SAMPLE_RATE
    env = amp * np.exp(-decay * t)
    return env * (0.8 * np.sin(phase) + 0.2 * np.sin(2 * phase))


def mix(*arrays: np.ndarray) -> np.ndarray:
    if not arrays:
        return np.zeros(0, dtype=np.float64)
    max_len = max(len(a) for a in arrays)
    padded = [np.pad(a, (0, max_len - len(a))) for a in arrays]
    return np.sum(padded, axis=0)


def build_trash() -> np.ndarray:
    duration = 0.38
    t = np.linspace(0, duration, int(duration * SAMPLE_RATE), endpoint=False)

    rng = np.random.default_rng(42)
    noise = rng.normal(0, 1, len(t))
    kernel = np.ones(18) / 18.0
    soft_rustle = np.convolve(noise, kernel, mode="same")
    rustle_env = (
        np.exp(-22 * t) + 0.7 * np.exp(-25 * np.maximum(t - 0.11, 0))
    ) * (t < 0.28)
    rustle = soft_rustle * rustle_env * 0.55

    chime1 = (
        0.35
        * np.exp(-12 * np.maximum(t - 0.14, 0))
        * (t >= 0.14)
        * np.sin(2 * np.pi * 659.25 * t)
    )
    chime2 = (
        0.30
        * np.exp(-10 * np.maximum(t - 0.20, 0))
        * (t >= 0.20)
        * np.sin(2 * np.pi * 987.77 * t)
    )

    return rustle + chime1 + chime2


def main() -> None:
    # 1. Startup (ciepły akord Fmaj7)
    save_sound(
        "startup",
        mix(
            tone(349.23, 0.75, 0.00, 0.60, 3.0),
            tone(440.00, 0.75, 0.08, 0.50, 3.2),
            tone(523.25, 0.85, 0.16, 0.45, 3.5),
            tone(659.25, 0.95, 0.24, 0.35, 4.0),
        ),
    )

    # 2. Login (jasny szklany chime)
    save_sound(
        "login",
        mix(
            tone(523.25, 0.35, 0.00, 0.60, 5.0),
            tone(783.99, 0.45, 0.09, 0.50, 5.5),
        ),
    )

    # 3. Logout (spokojne zejście)
    save_sound(
        "logout",
        mix(
            tone(587.33, 0.35, 0.00, 0.50, 4.5),
            tone(392.00, 0.50, 0.10, 0.55, 4.0),
        ),
    )

    # 4. Click (krótki plastikowy klik)
    t_click = np.linspace(0, 0.025, int(0.025 * SAMPLE_RATE), endpoint=False)
    rng = np.random.default_rng(7)
    click_sig = np.exp(-180 * t_click) * (
        0.7 * np.sin(2 * np.pi * 1150 * t_click)
        + 0.3 * rng.normal(0, 0.2, len(t_click))
    )
    save_sound("click", click_sig)

    # 5. Menu pop (miękkie pyknięcie)
    save_sound("menu_pop", sweep(260, 520, 0.06, 0.75, 65.0))

    # 6. Error (łagodny, stłumiony ton)
    save_sound(
        "error",
        mix(
            tone(220.00, 0.22, 0.00, 0.60, 5.0),
            tone(196.00, 0.28, 0.14, 0.60, 5.0),
        ),
    )

    # 7. Notification (delikatny podwójny sygnał)
    save_sound(
        "notification",
        mix(
            tone(659.25, 0.22, 0.00, 0.55, 6.0),
            tone(880.00, 0.30, 0.15, 0.50, 6.0),
        ),
    )

    # 8. Trash (opróżnianie kosza)
    save_sound("trash", build_trash())

    # 9. Zdarzenia okien i pulpitów
    save_sound("window_close", sweep(480, 240, 0.08, 0.75, 40.0))
    save_sound("minimize", sweep(540, 280, 0.11, 0.70, 32.0))
    save_sound("unminimize", sweep(280, 540, 0.11, 0.70, 32.0))
    save_sound("maximize", sweep(360, 660, 0.10, 0.75, 35.0))
    save_sound("desktop_switch", sweep(420, 490, 0.055, 0.60, 55.0))

    # 10. Pytanie i ważny komunikat (critical)
    save_sound(
        "question",
        mix(
            tone(587.33, 0.20, 0.00, 0.55, 5.0),
            tone(739.99, 0.30, 0.11, 0.55, 5.0),
        ),
    )
    save_sound(
        "critical",
        mix(
            tone(293.66, 0.22, 0.00, 0.75, 4.5),
            tone(261.63, 0.32, 0.13, 0.75, 4.5),
        ),
    )

    # 11. Podłączenie / odłączenie urządzenia
    save_sound(
        "attach",
        mix(
            tone(523.25, 0.18, 0.00, 0.60, 6.0),
            tone(659.25, 0.20, 0.08, 0.60, 6.0),
            tone(783.99, 0.28, 0.16, 0.65, 5.5),
        ),
    )
    save_sound(
        "detach",
        mix(
            tone(783.99, 0.18, 0.00, 0.60, 6.0),
            tone(523.25, 0.28, 0.09, 0.60, 5.5),
        ),
    )

    print(f"Wygenerowano komplet 15 dźwięków w: {OUT_DIR}")


if __name__ == "__main__":
    main()