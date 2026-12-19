// WebAudio 再生: 純正律の周波数で物理モデル (Karplus-Strong 弦)
// ピアノを鳴らす。依存なし・周波数は正確な比のまま (サンプル再生の
// ような録音調律への依存がない)。ペダル中はダンパーが上がったまま
// 弦が鳴り続け、ペダルを離すと減衰する。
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
  /** 弦が鳴り続ける長さ (拍)。ペダル中はペダル終了まで伸びる。 */
  ringBeats: number;
  velocity: number;
  bar: number;
  ornament?: string;
}

const DYNAMIC_VEL: Record<string, number> = {
  pp: 0.32, p: 0.45, piano: 0.45, mp: 0.58, mf: 0.72,
  f: 0.88, forte: 0.88, ff: 1, sfz: 1,
};

export function scoreToEvents(score: Score, tuning: string): ScheduledNote[] {
  // ペダル区間 (拍)。pedal-end の音符はその音符の終わりまで
  // ペダルが踏まれていると読む。閉じていないペダルは曲末まで。
  const pedalSpans: [number, number][] = [];
  {
    let open: number | null = null;
    const marks: { beat: number; end: number; kind: string }[] = [];
    for (const staff of score.staves)
      for (const voice of staff.voices)
        for (const note of voice.notes)
          for (const m of note.marks)
            if (m === "pedal-start" || m === "pedal-end")
              marks.push({ beat: note.startBeat, end: note.startBeat + note.beats, kind: m });
    marks.sort((a, b) => a.beat - b.beat);
    for (const mark of marks) {
      if (mark.kind === "pedal-start" && open === null) open = mark.beat;
      if (mark.kind === "pedal-end" && open !== null) {
        pedalSpans.push([open, mark.end]);
        open = null;
      }
    }
    if (open !== null) pedalSpans.push([open, totalBeats(score)]);
  }
  const ringFor = (startBeat: number, beats: number): number => {
    let ring = beats;
    for (const [from, to] of pedalSpans)
      if (startBeat >= from - 1e-9 && startBeat < to - 1e-9)
        ring = Math.max(ring, to - startBeat);
    return ring;
  };
  const events: ScheduledNote[] = [];
  for (const staff of score.staves) {
    for (const voice of staff.voices) {
      let velocity = 0.6;
      let crescFrom: number | null = null;
      let dimFrom: number | null = null;
      // タイで伸びる音: 音高キー -> 発音済みイベント。再発音せず長さを足す。
      const tiedEvents = new Map<string, ScheduledNote>();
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
        if (note.marks.includes("accent")) vel = Math.min(1, vel * 1.3);
        const ornament = note.marks.find((m) =>
          ["prall", "turn", "mordent", "trill"].includes(m),
        );
        if (note.pitches.length === 0) tiedEvents.clear();
        const isTieEnd = note.marks.includes("tie-end");
        for (const p of note.pitches) {
          const key = `${p.step}:${p.semi}:${p.comma ?? 0}`;
          const tied = isTieEnd ? tiedEvents.get(key) : undefined;
          if (tied) {
            tied.beats += note.beats;
            tied.ringBeats = Math.max(
              tied.ringBeats,
              note.startBeat + ringFor(note.startBeat, note.beats) - tied.startBeat,
            );
            continue;
          }
          const ev: ScheduledNote = {
            freq: freqFor(p, score.tonic, tuning),
            startBeat: note.startBeat,
            beats: note.beats,
            ringBeats: ringFor(note.startBeat, note.beats),
            velocity: vel,
            bar: note.bar,
            ornament,
          };
          events.push(ev);
          tiedEvents.set(key, ev);
          if (ornament) {
            // grace-note figure: upper neighbor then back
            const upper = freqFor(
              { step: p.step + 1, semi: p.semi + 2, comma: p.comma },
              score.tonic,
              tuning,
            );
            events.push({
              freq: upper,
              startBeat: note.startBeat + Math.min(0.25, note.beats / 4),
              beats: 0.25,
              ringBeats: 0.25,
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

// --- Karplus-Strong 弦モデル -------------------------------------
// 励振ノイズを遅延線に通し、帰還の低域通過で高次倍音から先に
// 減衰させる。遅延は分数サンプル補間で正確な周波数に合わせる
// ので、純正律の比はセント単位でそのまま保たれる。バッファは
// 音高 (セント丸め) と強さの段でキャッシュし、iPad でも同じ音の
// 再計算を避ける。決定的な疑似ノイズを使うので WAV 書き出しも
// 同じ入力で同じ波形になる。

const stringCache = new Map<string, AudioBuffer>();
const STRING_CACHE_MAX = 96;

function seededNoise(seed: number): () => number {
  let state = seed >>> 0 || 1;
  return () => {
    state = (state * 1664525 + 1013904223) >>> 0;
    return state / 0x80000000 - 1;
  };
}

function stringBuffer(
  ctx: BaseAudioContext,
  freq: number,
  velocity: number,
): AudioBuffer {
  const bucket = Math.round(velocity * 4);
  const key = `${ctx.sampleRate}:${Math.round(1200 * Math.log2(freq / 440))}:${bucket}`;
  const cached = stringCache.get(key);
  if (cached) return cached;
  const sr = ctx.sampleRate;
  // 低音ほど長く鳴る。T60 (60dB 減衰) の目安。
  const t60 = Math.min(7, Math.max(1.4, 7 * Math.sqrt(110 / freq)));
  const seconds = Math.min(t60, 6);
  const length = Math.ceil(seconds * sr);
  const buffer = ctx.createBuffer(1, length, sr);
  const out = buffer.getChannelData(0);
  const period = sr / freq;
  const whole = Math.floor(period);
  const frac = period - whole;
  // 強く弾くほど励振が明るく、帰還の低域通過も弱い。
  const bright = 0.25 + 0.55 * Math.min(1, velocity);
  const blend = 0.5 - 0.28 * Math.min(1, velocity);
  const gainPerPeriod = Math.pow(10, -3 / (freq * t60));
  const noise = seededNoise(Math.round(freq * 100) * 2654435761);
  let smoothed = 0;
  for (let i = 0; i < Math.min(length, Math.ceil(period) + 2); i++) {
    smoothed += bright * (noise() - smoothed);
    out[i] = smoothed;
  }
  // ハンマーの打撃音: 短い低域ノイズを頭に足す。
  const thump = Math.min(length, Math.round(0.02 * sr));
  let thumpState = 0;
  for (let i = 0; i < thump; i++) {
    thumpState += 0.12 * (noise() - thumpState);
    out[i] = (out[i] ?? 0) + thumpState * 0.6 * (1 - i / thump);
  }
  for (let i = Math.ceil(period) + 2; i < length; i++) {
    const a = out[i - whole] ?? 0;
    const b = out[i - whole - 1] ?? 0;
    const c = out[i - whole - 2] ?? 0;
    // 分数遅延の線形補間 + 帰還低域通過。
    const delayed = a * (1 - frac) + b * frac;
    const delayedNext = b * (1 - frac) + c * frac;
    out[i] = gainPerPeriod * ((1 - blend) * delayed + blend * delayedNext);
  }
  // ピーク正規化 (強さは再生側ゲインで付ける)。
  let peak = 0;
  for (let i = 0; i < length; i++) peak = Math.max(peak, Math.abs(out[i] ?? 0));
  if (peak > 0) {
    const scale = 0.9 / peak;
    for (let i = 0; i < length; i++) out[i] = (out[i] ?? 0) * scale;
  }
  if (stringCache.size >= STRING_CACHE_MAX) stringCache.clear();
  stringCache.set(key, buffer);
  return buffer;
}

function synthNote(
  ctx: BaseAudioContext,
  dest: AudioNode,
  freq: number,
  start: number,
  durSec: number,
  velocity: number,
): void {
  // durSec は弦が鳴る長さ (ペダル込み)。終わりでダンパーが
  // 降りる減衰を付ける。短い音でも弦の余韻は少し残す。
  const ring = Math.max(durSec, Math.min(1.2, durSec + 0.5));
  const source = ctx.createBufferSource();
  source.buffer = stringBuffer(ctx, freq, velocity);
  const filter = ctx.createBiquadFilter();
  filter.type = "lowpass";
  filter.frequency.value = Math.min(9000, 1400 + freq * 6 + velocity * 2500);
  filter.Q.value = 0.3;
  const gain = ctx.createGain();
  const peak = 0.3 * Math.pow(Math.min(1, velocity), 1.2);
  gain.gain.setValueAtTime(0, start);
  gain.gain.linearRampToValueAtTime(peak, start + 0.004);
  gain.gain.setValueAtTime(peak, start + Math.max(0.01, ring - 0.05));
  gain.gain.exponentialRampToValueAtTime(0.0001, start + ring + 0.3);
  source.connect(filter);
  filter.connect(gain);
  gain.connect(dest);
  source.start(start);
  source.stop(start + ring + 0.4);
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
    this.playPad(freq, volume, 0.7, false);
  }

  /**
   * Push パッドの即時発音。同じ Karplus-Strong 弦モデルを使い、
   * 強弱 (velocity) で明るさと大きさが変わる。ペダル中はダンパーが
   * 上がったまま長く鳴り、離すと自然減衰する (設計11)。
   */
  playPad(freq: number, volume: number, velocity: number, pedal: boolean): void {
    const ctx = this.ensureCtx();
    void ctx.resume();
    if (this.master) {
      this.master.gain.cancelScheduledValues(ctx.currentTime);
      this.master.gain.setValueAtTime(volume, ctx.currentTime);
    }
    synthNote(
      ctx,
      this.master as GainNode,
      freq,
      ctx.currentTime + 0.005,
      pedal ? 4 : 1.1,
      Math.min(1, Math.max(0.05, velocity)),
    );
  }

  /** リアルタイム録音のメトロノーム。拍頭は高く強く鳴らす。 */
  click(volume: number, accent: boolean): void {
    const ctx = this.ensureCtx();
    void ctx.resume();
    if (this.master) {
      this.master.gain.cancelScheduledValues(ctx.currentTime);
      this.master.gain.setValueAtTime(volume, ctx.currentTime);
    }
    const osc = ctx.createOscillator();
    osc.type = "sine";
    osc.frequency.value = accent ? 1568 : 1046;
    const gain = ctx.createGain();
    const t = ctx.currentTime + 0.005;
    gain.gain.setValueAtTime(accent ? 0.22 : 0.13, t);
    gain.gain.exponentialRampToValueAtTime(0.0001, t + 0.07);
    osc.connect(gain);
    gain.connect(this.master as GainNode);
    osc.start(t);
    osc.stop(t + 0.09);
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
        ev.ringBeats * secPerBeat,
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
      ev.ringBeats * secPerBeat,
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
