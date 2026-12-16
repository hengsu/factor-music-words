// WebAudio 再生: 純正律の周波数でピアノ風シンセを鳴らす。
// Sonic Pi 的な Run / Stop / Loop と、演奏中の再実行 (次の小節からではなく
// 先頭から即時) に対応する。

import { freqFor, barBeatsOf, type Score, type NoteEv } from "./music";

export interface PlayOptions {
  tempo: number;
  tuning: string;
  loop: boolean;
  volume: number;
  startBar: number;
  onBar?: (bar: number) => void;
  onEnd?: () => void;
}

interface ScheduledNote {
  freq: number;
  startBeat: number;
  beats: number;
  velocity: number;
  bar: number;
  ornament?: string;
}

const DYNAMIC_VEL: Record<string, number> = {
  pp: 0.32, p: 0.45, piano: 0.45, mp: 0.58, mf: 0.72,
  f: 0.88, forte: 0.88, ff: 1, sfz: 1,
};

export function scoreToEvents(score: Score, tuning: string): ScheduledNote[] {
  const events: ScheduledNote[] = [];
  for (const staff of score.staves) {
    for (const voice of staff.voices) {
      let velocity = 0.6;
      let crescFrom: number | null = null;
      let dimFrom: number | null = null;
      for (const note of voice.notes) {
        for (const m of note.marks) {
          if (DYNAMIC_VEL[m] !== undefined) velocity = DYNAMIC_VEL[m] ?? velocity;
          if (m === "cresc-start") crescFrom = velocity;
          if (m === "dim-start") dimFrom = velocity;
          if (m === "cresc-end" && crescFrom !== null) {
            velocity = Math.min(1, crescFrom + 0.25);
            crescFrom = null;
          }
          if (m === "dim-end" && dimFrom !== null) {
            velocity = Math.max(0.25, dimFrom - 0.25);
            dimFrom = null;
          }
        }
        let vel = velocity;
        if (crescFrom !== null) vel = Math.min(1, velocity + 0.12);
        if (dimFrom !== null) vel = Math.max(0.25, velocity - 0.1);
        const ornament = note.marks.find((m) =>
          ["prall", "turn", "mordent", "trill"].includes(m),
        );
        for (const p of note.pitches) {
          events.push({
            freq: freqFor(p, score.tonic, tuning),
            startBeat: note.startBeat,
            beats: note.beats,
            velocity: vel,
            bar: note.bar,
            ornament,
          });
          if (ornament) {
            // grace-note figure: upper neighbor then back
            const upper = freqFor(
              { step: p.step + 1, semi: p.semi + 2 },
              score.tonic,
              tuning,
            );
            events.push({
              freq: upper,
              startBeat: note.startBeat + Math.min(0.25, note.beats / 4),
              beats: 0.25,
              velocity: vel * 0.8,
              bar: note.bar,
            });
          }
        }
      }
    }
  }
  return events.sort((a, b) => a.startBeat - b.startBeat);
}

function totalBeats(score: Score): number {
  let max = 0;
  for (const staff of score.staves)
    for (const voice of staff.voices)
      for (const n of voice.notes) max = Math.max(max, n.startBeat + n.beats);
  return max;
}

function synthNote(
  ctx: BaseAudioContext,
  dest: AudioNode,
  freq: number,
  start: number,
  durSec: number,
  velocity: number,
): void {
  const gain = ctx.createGain();
  const filter = ctx.createBiquadFilter();
  filter.type = "lowpass";
  filter.frequency.value = Math.min(6500, 900 + freq * 4);
  filter.Q.value = 0.4;
  const peak = 0.24 * velocity;
  const release = Math.max(durSec, Math.min(2.8, durSec + 1.6));
  gain.gain.setValueAtTime(0, start);
  gain.gain.linearRampToValueAtTime(peak, start + 0.008);
  gain.gain.exponentialRampToValueAtTime(Math.max(0.0001, peak * 0.35), start + 0.35);
  gain.gain.exponentialRampToValueAtTime(0.0001, start + release);
  const partials: [number, number, OscillatorType][] = [
    [1, 1, "triangle"],
    [2, 0.42, "sine"],
    [3, 0.16, "sine"],
    [4, 0.06, "sine"],
  ];
  for (const [mult, amp, type] of partials) {
    const osc = ctx.createOscillator();
    osc.type = type;
    osc.frequency.value = freq * mult;
    const og = ctx.createGain();
    og.gain.value = amp;
    osc.connect(og);
    og.connect(filter);
    osc.start(start);
    osc.stop(start + release + 0.1);
  }
  filter.connect(gain);
  gain.connect(dest);
}

export class Player {
  private ctx: AudioContext | null = null;
  private master: GainNode | null = null;
  private timers: number[] = [];
  private generation = 0;
  playing = false;
  currentBar = 0;

  private ensureCtx(): AudioContext {
    if (!this.ctx) {
      const AC =
        window.AudioContext ??
        (window as unknown as { webkitAudioContext: typeof AudioContext })
          .webkitAudioContext;
      this.ctx = new AC();
      this.master = this.ctx.createGain();
      // gentle generated reverb via feedback delay
      const delay = this.ctx.createDelay(1);
      delay.delayTime.value = 0.16;
      const fb = this.ctx.createGain();
      fb.gain.value = 0.22;
      const wet = this.ctx.createGain();
      wet.gain.value = 0.16;
      this.master.connect(this.ctx.destination);
      this.master.connect(delay);
      delay.connect(fb);
      fb.connect(delay);
      delay.connect(wet);
      wet.connect(this.ctx.destination);
    }
    return this.ctx;
  }

  playPitch(freq: number, volume = 0.8): void {
    const ctx = this.ensureCtx();
    void ctx.resume();
    if (this.master) this.master.gain.value = volume;
    synthNote(ctx, this.master as GainNode, freq, ctx.currentTime + 0.01, 0.8, 0.7);
  }

  stop(): void {
    this.generation++;
    this.playing = false;
    this.currentBar = 0;
    for (const t of this.timers) window.clearTimeout(t);
    this.timers = [];
    if (this.ctx && this.master) {
      // quick fade by suspending; resume on next play
      const ctx = this.ctx;
      const master = this.master;
      master.gain.cancelScheduledValues(ctx.currentTime);
      master.gain.setValueAtTime(master.gain.value, ctx.currentTime);
      master.gain.linearRampToValueAtTime(0, ctx.currentTime + 0.08);
      window.setTimeout(() => void ctx.suspend(), 120);
    }
  }

  play(score: Score, opts: PlayOptions): void {
    const ctx = this.ensureCtx();
    const gen = ++this.generation;
    for (const t of this.timers) window.clearTimeout(t);
    this.timers = [];
    void ctx.resume();
    if (this.master) {
      this.master.gain.cancelScheduledValues(ctx.currentTime);
      this.master.gain.setValueAtTime(opts.volume, ctx.currentTime);
    }
    const events = scoreToEvents(score, opts.tuning);
    const barBeats = barBeatsOf(score);
    const startBeat = Math.max(0, (opts.startBar - 1) * barBeats);
    const secPerBeat = 60 / opts.tempo;
    const total = totalBeats(score);
    const t0 = ctx.currentTime + 0.06;
    this.playing = true;
    for (const ev of events) {
      if (ev.startBeat < startBeat - 1e-9) continue;
      const start = t0 + (ev.startBeat - startBeat) * secPerBeat;
      synthNote(
        ctx,
        this.master as GainNode,
        ev.freq,
        start,
        ev.beats * secPerBeat,
        ev.velocity,
      );
    }
    const bars = Math.ceil(total / barBeats);
    for (let bar = opts.startBar; bar <= bars; bar++) {
      const at = (bar - 1) * barBeats;
      const delayMs = Math.max(0, (at - startBeat) * secPerBeat * 1000);
      const timer = window.setTimeout(() => {
        if (this.generation !== gen) return;
        this.currentBar = bar;
        opts.onBar?.(bar);
      }, delayMs);
      this.timers.push(timer);
    }
    const endMs = (total - startBeat) * secPerBeat * 1000 + 400;
    const endTimer = window.setTimeout(() => {
      if (this.generation !== gen) return;
      if (opts.loop) {
        this.play(score, { ...opts, startBar: 1 });
      } else {
        this.playing = false;
        this.currentBar = 0;
        opts.onEnd?.();
      }
    }, endMs);
    this.timers.push(endTimer);
  }
}

// ------------------------------------------------------------ WAV export

export async function renderWav(
  score: Score,
  tempo: number,
  tuning: string,
): Promise<Blob> {
  const events = scoreToEvents(score, tuning);
  const secPerBeat = 60 / tempo;
  const totalSec = totalBeats(score) * secPerBeat + 2;
  const sampleRate = 22050;
  const offline = new OfflineAudioContext(
    1,
    Math.ceil(totalSec * sampleRate),
    sampleRate,
  );
  const master = offline.createGain();
  master.gain.value = 0.9;
  master.connect(offline.destination);
  for (const ev of events) {
    synthNote(
      offline,
      master,
      ev.freq,
      ev.startBeat * secPerBeat + 0.05,
      ev.beats * secPerBeat,
      ev.velocity,
    );
  }
  const buffer = await offline.startRendering();
  return encodeWav(buffer);
}

function encodeWav(buffer: AudioBuffer): Blob {
  const channel = buffer.getChannelData(0);
  const sampleRate = buffer.sampleRate;
  const bytes = 44 + channel.length * 2;
  const ab = new ArrayBuffer(bytes);
  const view = new DataView(ab);
  const writeStr = (off: number, s: string) => {
    for (let i = 0; i < s.length; i++) view.setUint8(off + i, s.charCodeAt(i));
  };
  writeStr(0, "RIFF");
  view.setUint32(4, bytes - 8, true);
  writeStr(8, "WAVE");
  writeStr(12, "fmt ");
  view.setUint32(16, 16, true);
  view.setUint16(20, 1, true);
  view.setUint16(22, 1, true);
  view.setUint32(24, sampleRate, true);
  view.setUint32(28, sampleRate * 2, true);
  view.setUint16(32, 2, true);
  view.setUint16(34, 16, true);
  writeStr(36, "data");
  view.setUint32(40, channel.length * 2, true);
  for (let i = 0; i < channel.length; i++) {
    const s = Math.max(-1, Math.min(1, channel[i] ?? 0));
    view.setInt16(44 + i * 2, s * 0x7fff, true);
  }
  return new Blob([ab], { type: "audio/wav" });
}

export function blobToBase64(blob: Blob): Promise<string> {
  return new Promise((resolve, reject) => {
    const reader = new FileReader();
    reader.onload = () => {
      const result = reader.result as string;
      resolve(result.split(",")[1] ?? "");
    };
    reader.onerror = () => reject(reader.error);
    reader.readAsDataURL(blob);
  });
}

export type { NoteEv };
