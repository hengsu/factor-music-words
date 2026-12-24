#!/usr/bin/env python3
"""Transcribe audio to note events with Spotify Basic Pitch (ONNX).

Prototype: the official basic-pitch package cannot be pip-installed on
Python 3.12 (TensorFlow < 2.15.1 has no 3.12 wheel), so this script runs
the official ONNX model directly with onnxruntime and reimplements the
windowing / unwrapping / note-formation post-processing from the
published specification (basic_pitch/inference.py and note_creation.py,
Apache-2.0, Copyright Spotify AB). No official code is copied verbatim;
constants and algorithm structure follow the spec.

Model: nmp.onnx from https://github.com/spotify/basic-pitch
(basic_pitch/saved_models/icassp_2022/nmp.onnx, Apache-2.0). The model
takes raw mono audio at 22050 Hz in windows of AUDIO_N_SAMPLES and
returns note / onset / contour activations; the constant-Q front end
is inside the model.

Output: JSON list of {start_s, end_s, midi, amplitude}, and with
--factor-events a Factor literal of event bars
{ { start-tick midi dur-tick } ... } per bar, the input shape of
music.notation.from-events (event-bars>voices). Quantization assumes
a constant tempo/meter given by --bpm / --beats-per-bar; spelling and
just-intonation ratios are decided on the Factor side.

Requires: onnxruntime, numpy, scipy (see
~/workspace/tools/basic-pitch-env). WAV input only (any sample rate,
mono or stereo); convert other formats beforehand.
"""

import argparse
import json
import pathlib
import sys
import urllib.request

import numpy as np
from scipy.io import wavfile
from scipy.signal import argrelmax, resample_poly

# --- constants from the Basic Pitch specification ---
AUDIO_SAMPLE_RATE = 22050
FFT_HOP = 256
AUDIO_WINDOW_LENGTH = 2  # seconds
ANNOTATIONS_FPS = AUDIO_SAMPLE_RATE // FFT_HOP  # 86
ANNOT_N_FRAMES = ANNOTATIONS_FPS * AUDIO_WINDOW_LENGTH  # 172
AUDIO_N_SAMPLES = AUDIO_SAMPLE_RATE * AUDIO_WINDOW_LENGTH - FFT_HOP  # 43844
N_OVERLAPPING_FRAMES = 30
MIDI_OFFSET = 21  # lowest piano key A0
MAX_FREQ_IDX = 87
MAGIC_ALIGNMENT_OFFSET = 0.0018
ENERGY_TOLERANCE = 11

MODEL_URL = (
    "https://raw.githubusercontent.com/spotify/basic-pitch/main/"
    "basic_pitch/saved_models/icassp_2022/nmp.onnx"
)
DEFAULT_MODEL_CACHE = (
    pathlib.Path.home() / "workspace/tools/basic-pitch-env/model/nmp.onnx"
)


def load_audio(path):
    """Read a WAV file as mono float32 at 22050 Hz."""
    sr, data = wavfile.read(path)
    if data.ndim > 1:
        data = data.mean(axis=1)
    if np.issubdtype(data.dtype, np.integer):
        data = data.astype(np.float32) / np.iinfo(data.dtype).max
    else:
        data = data.astype(np.float32)
    if sr != AUDIO_SAMPLE_RATE:
        from math import gcd

        g = gcd(sr, AUDIO_SAMPLE_RATE)
        data = resample_poly(data, AUDIO_SAMPLE_RATE // g, sr // g).astype(
            np.float32
        )
    return data


def window_audio(audio, overlap_len, hop_size):
    """Pad by half the overlap, then yield fixed-length windows."""
    padded = np.concatenate(
        [np.zeros(overlap_len // 2, dtype=np.float32), audio]
    )
    for i in range(0, padded.shape[0], hop_size):
        window = padded[i : i + AUDIO_N_SAMPLES]
        if len(window) < AUDIO_N_SAMPLES:
            window = np.pad(window, (0, AUDIO_N_SAMPLES - len(window)))
        yield window.reshape(1, AUDIO_N_SAMPLES, 1)


def unwrap_output(output, audio_length, n_overlapping_frames, hop_size):
    """Stitch overlapping window outputs into one (n_times, n_freqs)."""
    n_olap = n_overlapping_frames // 2
    if n_olap > 0:
        output = output[:, n_olap:-n_olap, :]
    unwrapped = output.reshape(-1, output.shape[2])
    n_expected_windows = audio_length / hop_size
    n_frames_per_window = ANNOT_N_FRAMES - n_overlapping_frames
    return unwrapped[: int(n_expected_windows * n_frames_per_window), :]


def run_model(audio, model_path):
    import onnxruntime as ort

    session = ort.InferenceSession(
        str(model_path), providers=["CPUExecutionProvider"]
    )
    overlap_len = N_OVERLAPPING_FRAMES * FFT_HOP
    hop_size = AUDIO_N_SAMPLES - overlap_len
    outputs = {"note": [], "onset": [], "contour": []}
    for window in window_audio(audio, overlap_len, hop_size):
        note, onset, contour = session.run(
            [
                "StatefulPartitionedCall:1",
                "StatefulPartitionedCall:2",
                "StatefulPartitionedCall:0",
            ],
            {"serving_default_input_2:0": window},
        )
        outputs["note"].append(note)
        outputs["onset"].append(onset)
        outputs["contour"].append(contour)
    return {
        k: unwrap_output(
            np.concatenate(v), len(audio), N_OVERLAPPING_FRAMES, hop_size
        )
        for k, v in outputs.items()
    }


def infer_onsets(onsets, frames, n_diff=2):
    """Add onsets inferred from large frame-activation increases."""
    diffs = []
    for n in range(1, n_diff + 1):
        appended = np.concatenate([np.zeros((n, frames.shape[1])), frames])
        diffs.append(appended[n:, :] - appended[:-n, :])
    frame_diff = np.min(diffs, axis=0)
    frame_diff[frame_diff < 0] = 0
    frame_diff[:n_diff, :] = 0
    if np.max(frame_diff) > 0:
        frame_diff = np.max(onsets) * frame_diff / np.max(frame_diff)
    return np.max([onsets, frame_diff], axis=0)


def output_to_notes(frames, onsets, onset_thresh=0.5, frame_thresh=0.3,
                    min_note_len=11, melodia_trick=True):
    """Decode note/onset activations to (start, end, midi, amplitude).

    Times are in model frames. Follows the published algorithm: onset
    peaks scanned backwards in time, note extent by frame energy with
    an 11-frame tolerance, neighbour bins consumed; then the melodia
    trick recovers notes whose onset was missed.
    """
    onsets = infer_onsets(onsets, frames)
    n_frames = frames.shape[0]

    peak_mat = np.zeros(onsets.shape)
    peaks = argrelmax(onsets, axis=0)
    peak_mat[peaks] = onsets[peaks]
    onset_idx = np.where(peak_mat >= onset_thresh)
    onset_time_idx = onset_idx[0][::-1]
    onset_freq_idx = onset_idx[1][::-1]

    remaining = frames.copy()
    notes = []

    def consume(start, end, freq):
        remaining[start:end, freq] = 0
        if freq < MAX_FREQ_IDX:
            remaining[start:end, freq + 1] = 0
        if freq > 0:
            remaining[start:end, freq - 1] = 0

    for start, freq in zip(onset_time_idx, onset_freq_idx):
        if start >= n_frames - 1:
            continue
        i, k = start + 1, 0
        while i < n_frames - 1 and k < ENERGY_TOLERANCE:
            k = k + 1 if remaining[i, freq] < frame_thresh else 0
            i += 1
        i -= k
        if i - start <= min_note_len:
            continue
        consume(start, i, freq)
        notes.append((start, i, freq + MIDI_OFFSET,
                      float(np.mean(frames[start:i, freq]))))

    if melodia_trick:
        while np.max(remaining) > frame_thresh:
            i_mid, freq = np.unravel_index(np.argmax(remaining),
                                           remaining.shape)
            remaining[i_mid, freq] = 0
            i, k = i_mid + 1, 0
            while i < n_frames - 1 and k < ENERGY_TOLERANCE:
                k = k + 1 if remaining[i, freq] < frame_thresh else 0
                consume(i, i + 1, freq)
                i += 1
            i_end = i - 1 - k
            i, k = i_mid - 1, 0
            while i > 0 and k < ENERGY_TOLERANCE:
                k = k + 1 if remaining[i, freq] < frame_thresh else 0
                consume(i, i + 1, freq)
                i -= 1
            i_start = i + 1 + k
            if i_end - i_start <= min_note_len:
                continue
            notes.append((i_start, i_end, freq + MIDI_OFFSET,
                          float(np.mean(frames[i_start:i_end, freq]))))

    return sorted(notes)


def frames_to_time(n_frames):
    """Model frame index -> seconds (spec's window alignment)."""
    original = np.arange(n_frames) * FFT_HOP / AUDIO_SAMPLE_RATE
    window_numbers = np.floor(np.arange(n_frames) / ANNOT_N_FRAMES)
    window_offset = (FFT_HOP / AUDIO_SAMPLE_RATE) * (
        ANNOT_N_FRAMES - AUDIO_N_SAMPLES / FFT_HOP
    ) + MAGIC_ALIGNMENT_OFFSET
    return original - window_offset * window_numbers


def transcribe(audio, model_path, onset_thresh=0.5, frame_thresh=0.3):
    output = run_model(audio, model_path)
    notes = output_to_notes(output["note"], output["onset"],
                            onset_thresh, frame_thresh)
    times = frames_to_time(output["contour"].shape[0])
    return [
        {
            "start_s": round(float(times[s]), 4),
            "end_s": round(float(times[e]), 4),
            "midi": int(midi),
            "amplitude": round(amp, 4),
        }
        for s, e, midi, amp in notes
    ]


def factor_event_bars(notes, bpm, beats_per_bar, ticks_per_quarter=384):
    """Quantize to event bars for music.notation.from-events.

    Returns a Factor literal: { { { start midi dur } ... } ... }
    with one inner array per bar, ticks relative to the bar start.
    """
    sec_per_tick = 60.0 / bpm / ticks_per_quarter
    bar_ticks = beats_per_bar * ticks_per_quarter
    grid = ticks_per_quarter // 8  # from-events grid: 32nd note
    bars = {}
    for n in notes:
        start = round(n["start_s"] / sec_per_tick / grid) * grid
        dur = max(grid, round((n["end_s"] - n["start_s"])
                               / sec_per_tick / grid) * grid)
        bar, offset = divmod(start, bar_ticks)
        bars.setdefault(bar, []).append((offset, n["midi"], dur))
    if not bars:
        return "{ }"
    rendered = []
    for bar in range(max(bars) + 1):
        events = sorted(bars.get(bar, []))
        inner = " ".join("{ %d %d %d }" % e for e in events)
        rendered.append("{ %s }" % inner if inner else "{ }")
    return "{ " + " ".join(rendered) + " }"


def ensure_model(model_path):
    if model_path.exists():
        return model_path
    model_path.parent.mkdir(parents=True, exist_ok=True)
    print(f"downloading model from {MODEL_URL}", file=sys.stderr)
    urllib.request.urlretrieve(MODEL_URL, model_path)
    return model_path


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("wav", help="input WAV file")
    parser.add_argument("--model", type=pathlib.Path,
                        default=DEFAULT_MODEL_CACHE)
    parser.add_argument("--onset-thresh", type=float, default=0.5)
    parser.add_argument("--frame-thresh", type=float, default=0.3)
    parser.add_argument("--factor-events", action="store_true",
                        help="print Factor event bars instead of JSON")
    parser.add_argument("--bpm", type=float, default=120.0)
    parser.add_argument("--beats-per-bar", type=int, default=4)
    args = parser.parse_args(argv)

    audio = load_audio(args.wav)
    notes = transcribe(audio, ensure_model(args.model),
                       args.onset_thresh, args.frame_thresh)
    if args.factor_events:
        print(factor_event_bars(notes, args.bpm, args.beats_per_bar))
    else:
        print(json.dumps(notes, indent=2))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
