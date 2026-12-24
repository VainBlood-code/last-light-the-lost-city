"""Procedural audio generator for LAST LIGHT: THE LOST CITY.

Synthesizes normalized SFX and ambient loops using NumPy, then encodes
to OGG Vorbis via FFmpeg for compact mobile game size.
"""
import os
import subprocess
import wave
import numpy as np

SR = 22050
OUT_DIR = os.path.join("assets", "audio")
TMP_DIR = os.path.join("tools", "audio", "_tmp_wav")


def save_ogg(name: str, samples: np.ndarray) -> None:
    os.makedirs(OUT_DIR, exist_ok=True)
    os.makedirs(TMP_DIR, exist_ok=True)
    samples = np.asarray(samples, dtype=np.float32)
    peak = np.max(np.abs(samples))
    if peak > 1e-6:
        samples = samples / peak * 0.85
    pcm = np.clip(samples * 32767.0, -32768, 32767).astype(np.int16)

    wav_path = os.path.join(TMP_DIR, f"{name}.wav")
    ogg_path = os.path.join(OUT_DIR, f"{name}.ogg")
    with wave.open(wav_path, "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        wf.writeframes(pcm.tobytes())

    subprocess.run(
        ["ffmpeg", "-y", "-loglevel", "error", "-i", wav_path, "-c:a", "libvorbis", "-q:a", "3", ogg_path],
        check=True,
    )
    os.remove(wav_path)


def env_decay(n: int, tau: float) -> np.ndarray:
    t = np.linspace(0, n / SR, n, endpoint=False)
    return np.exp(-t / tau)


def main() -> None:
    rng = np.random.default_rng(42)

    # Footstep
    n = int(SR * 0.16)
    t = np.linspace(0, 0.16, n, endpoint=False)
    step = (rng.standard_normal(n) * 0.6 + np.sin(2 * np.pi * 95 * t) * 0.4) * env_decay(n, 0.04)
    save_ogg("footstep", step)

    # Enemy growl
    n = int(SR * 0.9)
    t = np.linspace(0, 0.9, n, endpoint=False)
    mod = 1.0 + 0.4 * np.sin(2 * np.pi * 18 * t)
    growl = (np.sin(2 * np.pi * 68 * t * mod) + 0.4 * rng.standard_normal(n)) * np.sin(np.pi * t / 0.9)
    save_ogg("enemy_growl", growl)

    # Rain loop (4s)
    n = SR * 4
    rain = rng.standard_normal(n).astype(np.float32)
    rain = np.convolve(rain, np.ones(6) / 6, mode="same")
    save_ogg("rain_loop", rain)

    if os.path.isdir(TMP_DIR) and not os.listdir(TMP_DIR):
        os.rmdir(TMP_DIR)
    print(f"Generated 3 normalized OGG audio assets in {OUT_DIR}")


if __name__ == "__main__":
    main()
