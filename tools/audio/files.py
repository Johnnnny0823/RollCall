"""Reading and writing sound files. ffmpeg is only the Ogg Vorbis converter."""
from __future__ import annotations

import os
import subprocess
import wave

import numpy as np

from dsp import SR

FFMPEG = r"D:\AI-Workspace\downloads\nudge-presentation-ffmpeg\ffmpeg-9.1-essentials_build\bin\ffmpeg.exe"
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.environ.get("ROLLCALL_AUDIO_OUT") or os.path.join(ROOT, "game", "assets", "audio")      # elsewhere: a trial build that leaves the game alone


def write_wav(path: str, x: np.ndarray) -> None:
    s = x if x.ndim == 2 else x[None]
    pcm = np.clip(np.round(s.T * 32767.0), -32768, 32767).astype("<i2")
    with wave.open(path, "wb") as f:
        f.setnchannels(s.shape[0])
        f.setsampwidth(2)
        f.setframerate(SR)
        f.writeframes(pcm.tobytes())


def read_wav(path: str) -> np.ndarray:
    with wave.open(path, "rb") as f:
        x = np.frombuffer(f.readframes(f.getnframes()), dtype="<i2").reshape(-1, f.getnchannels()).T / 32768.0
    return x[0] if x.shape[0] == 1 else x


def write_ogg(path: str, x: np.ndarray, quality: float) -> None:
    """Bit-exact flags keep the encoder from stamping a random stream number, so rebuilds hash the same."""
    s = x if x.ndim == 2 else x[None]
    raw = s.T.astype("<f4").tobytes()
    cmd = [FFMPEG, "-hide_banner", "-loglevel", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", str(s.shape[0]), "-i", "-",
           "-map_metadata", "-1", "-c:a", "libvorbis", "-q:a", str(quality), "-fflags", "+bitexact", "-flags:a", "+bitexact", path]
    p = subprocess.run(cmd, input=raw, capture_output=True)
    if p.returncode:
        raise RuntimeError(p.stderr.decode("utf-8", "replace"))


def read_ogg(path: str) -> np.ndarray:
    """What a player hears after decoding, as floats that may exceed 1."""
    info = subprocess.run([FFMPEG, "-hide_banner", "-i", path], capture_output=True).stderr.decode("utf-8", "replace")
    ch = 1 if "mono" in info else 2
    p = subprocess.run([FFMPEG, "-hide_banner", "-loglevel", "error", "-i", path, "-f", "f32le", "-"], capture_output=True, check=True)
    x = np.frombuffer(p.stdout, dtype="<f4").reshape(-1, ch).T.astype(float)
    return x[0] if ch == 1 else x


def read(path: str) -> np.ndarray:
    return read_wav(path) if path.endswith(".wav") else read_ogg(path)
