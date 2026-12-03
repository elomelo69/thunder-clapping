"""Audit every generated WAV for level, clipping and loop-seam problems.

Reports per file: sample rate, channels, bit depth, duration, peak dBFS, RMS
dBFS, the number of full-scale samples, DC offset, and the discontinuity at the
loop seam (first vs. last samples) for looping beds.

Run: ``python tools/audio_audit.py``
"""

from __future__ import annotations

import json
import math
import struct
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
AUDIO = ROOT / "assets" / "audio"


def read_wav(path: Path):
    data = path.read_bytes()
    if data[:4] != b"RIFF" or data[8:12] != b"WAVE":
        raise ValueError("not a RIFF/WAVE file")
    pos = 12
    fmt = None
    samples = b""
    while pos + 8 <= len(data):
        chunk_id = data[pos:pos + 4]
        size = struct.unpack("<I", data[pos + 4:pos + 8])[0]
        body = data[pos + 8:pos + 8 + size]
        if chunk_id == b"fmt ":
            fmt = struct.unpack("<HHIIHH", body[:16])
        elif chunk_id == b"data":
            samples = body
        pos += 8 + size + (size & 1)
    if fmt is None:
        raise ValueError("missing fmt chunk")
    _format, channels, rate, _byte_rate, block, bits = fmt
    width = bits // 8
    count = len(samples) // block
    values = []
    for i in range(count):
        frame = samples[i * block:(i + 1) * block]
        if bits == 16:
            values.append(struct.unpack("<h", frame[:2])[0] / 32768.0)
        elif bits == 8:
            values.append((frame[0] - 128) / 128.0)
        elif bits == 32:
            values.append(struct.unpack("<i", frame[:4])[0] / 2147483648.0)
        else:
            raise ValueError(f"unsupported bit depth {bits}")
    return rate, channels, bits, values


def db(value: float) -> float:
    return 20.0 * math.log10(max(value, 1e-9))


def dip_db(values, rate: int, window: float = 0.2) -> float:
    """How far the quietest window falls below the file's average level.

    A fade-to-silence loop seam shows up here as a large dip; a continuous bed
    stays within a few dB. Measured over 200 ms windows, stepped by 100 ms.
    """
    if not values:
        return 0.0
    size = max(1, int(window * rate))
    step = max(1, size // 2)
    overall = math.sqrt(sum(v * v for v in values) / len(values))
    quietest = float("inf")
    for start in range(0, len(values) - size + 1, step):
        chunk = values[start:start + size]
        level = math.sqrt(sum(v * v for v in chunk) / len(chunk))
        quietest = min(quietest, level)
    if quietest == float("inf"):
        return 0.0
    return max(0.0, db(overall) - db(quietest))


def measure(path: Path) -> dict:
    rate, channels, bits, values = read_wav(path)
    peak = max(abs(v) for v in values) if values else 0.0
    rms = math.sqrt(sum(v * v for v in values) / len(values)) if values else 0.0
    clipped = sum(1 for v in values if abs(v) >= 0.999)
    dc = sum(values) / len(values) if values else 0.0
    seam = abs(values[0] - values[-1]) if len(values) > 1 else 0.0
    dur = len(values) / rate if rate else 0.0
    return {
        "rate": rate, "bits": bits, "channels": channels, "seconds": round(dur, 3),
        "peak_db": round(db(peak), 2), "rms_db": round(db(rms), 2),
        "clipped": clipped, "dc": round(dc, 5), "seam": round(seam, 5),
        "dip_db": round(dip_db(values, rate), 2),
    }


def audit(path: Path, stats: dict) -> str:
    s = stats
    return (f"{path.relative_to(AUDIO)} | {s['rate']} Hz {s['bits']}-bit "
            f"{s['channels']}ch {s['seconds']:6.2f}s | peak {s['peak_db']:6.1f} dBFS "
            f"| rms {s['rms_db']:6.1f} dBFS | clip {s['clipped']:5d} | dc {s['dc']:+.4f} "
            f"| seam {s['seam']:.4f} | dip {s['dip_db']:5.1f} dB")


def main() -> int:
    files = sorted(AUDIO.rglob("*.wav"))
    if not files:
        print("no wav files found")
        return 1
    print(f"{len(files)} wav files")
    manifest = {"rate": 44100, "files": {}}
    rates = {}
    for path in files:
        try:
            stats = measure(path)
        except Exception as exc:  # noqa: BLE001 - report and keep auditing
            print(f"{path.relative_to(AUDIO)} | ERROR {exc}")
            continue
        key = path.relative_to(AUDIO).as_posix()
        manifest["files"][key] = stats
        rates[(stats["rate"], stats["bits"], stats["channels"])] = rates.get(
            (stats["rate"], stats["bits"], stats["channels"]), 0) + 1
        print(audit(path, stats))
    print("rates:", rates)
    worst = max((s["peak_db"] for s in manifest["files"].values()), default=-200)
    seams = [(key, s["seam"]) for key, s in manifest["files"].items()
             if key.startswith("amb") or key.startswith("music")]
    dips = [(key, s["dip_db"]) for key, s in manifest["files"].items()
            if key.startswith("amb")]
    print(f"loudest peak {worst:.2f} dBFS; worst loop seam "
          f"{max(seams, key=lambda item: item[1])[1]:.4f}; "
          f"largest ambience dip {max(dips, key=lambda item: item[1])[1]:.2f} dB")
    if "--manifest" in sys.argv:
        out = AUDIO / "audio_stats.json"
        out.write_text(json.dumps(manifest, indent=2) + "\n")
        print("wrote", out.relative_to(ROOT))
    return 0


if __name__ == "__main__":
    sys.exit(main())
