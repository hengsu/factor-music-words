// WebAudio 再生: 純正律の周波数で物理モデル (Karplus-Strong 弦)
// ピアノを鳴らす。依存なし・周波数は正確な比のまま (サンプル再生の
// ような録音調律への依存がない)。ペダル中はダンパーが上がったまま
// 弦が鳴り続け、ペダルを離すと減衰する。
// Sonic Pi 的な Run / Stop / Loop と、演奏中の再実行 (次の小節からではなく
// 先頭から即時) に対応する。

import {
  barBeatsOf,
  freqFor,
  percussionEntry,
  type NoteEv,
  type Score,
} from "./music";

export interface PlayOptions {
  tempo: number;
  tuning: string;
  loop: boolean;
  volume: number;
  startBar: number;
  /**
   * 開始位置 (0始まりの拍)。指定時は startBar より優先する
   * (ピアノロールのスクラブ用)。曲の長さで丸められる。
   */
  startBeat?: number;
  onBar?: (bar: number) => void;
  onEnd?: () => void;
}

export interface ScheduledNote {
  freq: number;
  /** 打楽器の本名。あるときはドラム合成で鳴らす (freq はティンパニ用)。 */
  instrument?: string;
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
        if (note.pitches.length === 0 && !note.percussion?.length)
          tiedEvents.clear();
        const isTieEnd = note.marks.includes("tie-end");
        for (const head of note.percussion ?? []) {
          // タイで小節をまたいだ打楽器は再発音しない
          if (isTieEnd) continue;
          const graces = note.marks.includes("flam")
            ? 1
            : note.marks.includes("drag")
              ? 2
              : 0;
          const delay = graces / 8;
          for (let g = 0; g < graces; g++)
            events.push({
              freq: 0,
              instrument: head.instrument,
              startBeat: note.startBeat + g / 16,
              beats: 1 / 16,
              ringBeats: 1 / 16,
              velocity: Math.max(0.05, vel - 0.16),
              bar: note.bar,
            });
          if (note.marks.includes("roll")) {
            const hits = Math.max(1, Math.ceil((note.beats - delay) * 8));
            for (let h = 0; h < hits; h++)
              events.push({
                freq: 0,
                instrument: head.instrument,
                startBeat: note.startBeat + delay + h / 8,
                beats: 1 / 8,
                ringBeats: 1 / 8,
                velocity: vel,
                bar: note.bar,
              });
          } else {
            events.push({
              freq: 0,
              instrument: head.instrument,
              startBeat: note.startBeat + delay,
              beats: Math.max(1 / 16, note.beats - delay),
              ringBeats: Math.max(1 / 16, note.beats - delay),
              velocity: vel,
              bar: note.bar,
            });
          }
        }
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
            ...(note.marks.includes("instrument:timpani")
              ? { instrument: "timpani" }
              : {}),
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

// --- 打楽器合成 ---------------------------------------------------
// サンプルは埋め込まず、膜 (ピッチが下がる正弦波)・ノイズ
// (フィルタ+減衰)・金属部分音の物理モデルで鳴らす。楽器表の
// GM番号と名前から音色パラメータを決めるので、56楽器すべてに
// 音がある (GMに対応のない whip / anvil / brake-drum も含む)。
// 決定的な疑似ノイズを使うので WAV 書き出しも再現する。

export interface DrumSynthParams {
  /** 膜の基音 (Hz)。0 なら膜なし。endFreq まで下がる。 */
  membraneFreq: number;
  membraneEndFreq: number;
  membraneDecay: number; // 秒 (指数減衰の時定数)
  membraneGain: number;
  noiseGain: number;
  noiseDecay: number;
  noiseFilter: "highpass" | "bandpass" | "lowpass";
  noiseFreq: number;
  noiseQ: number;
  /** 金属部分音 [周波数, ゲイン, 減衰秒]。 */
  partials: [number, number, number][];
  /** クラップ等のバースト反復回数 (0 = なし)。 */
  bursts: number;
  /** 全体の長さ (秒)。 */
  seconds: number;
}

const P = (
  partial: Partial<DrumSynthParams>,
): DrumSynthParams => ({
  membraneFreq: 0,
  membraneEndFreq: 0,
  membraneDecay: 0.1,
  membraneGain: 0,
  noiseGain: 0,
  noiseDecay: 0.1,
  noiseFilter: "bandpass",
  noiseFreq: 2000,
  noiseQ: 0.8,
  partials: [],
  bursts: 0,
  seconds: 0.5,
  ...partial,
});

/** 楽器名から合成パラメータを決める。timpani は音高を freq で受ける。 */
export function drumSynthParams(
  instrument: string,
  freq = 0,
): DrumSynthParams {
  const gm = percussionEntry(instrument)?.gm ?? null;
  switch (instrument) {
    case "timpani":
      return P({
        membraneFreq: freq * 1.4, membraneEndFreq: freq,
        membraneDecay: 0.9, membraneGain: 0.9,
        noiseGain: 0.12, noiseDecay: 0.05, noiseFilter: "lowpass",
        noiseFreq: 900, seconds: 2.2,
        partials: [[freq * 1.5, 0.25, 0.7], [freq * 2.02, 0.18, 0.5]],
      });
    case "kick":
      return P({
        membraneFreq: 130, membraneEndFreq: 46, membraneDecay: 0.11,
        membraneGain: 1, noiseGain: 0.25, noiseDecay: 0.02,
        noiseFilter: "lowpass", noiseFreq: 1200, seconds: 0.45,
      });
    case "bass-drum":
      return P({
        membraneFreq: 95, membraneEndFreq: 40, membraneDecay: 0.35,
        membraneGain: 1, noiseGain: 0.3, noiseDecay: 0.08,
        noiseFilter: "lowpass", noiseFreq: 700, seconds: 1.4,
      });
    case "snare":
    case "snare-drum":
      return P({
        membraneFreq: 195, membraneEndFreq: 165, membraneDecay: 0.07,
        membraneGain: 0.55, noiseGain: 0.85, noiseDecay: 0.09,
        noiseFilter: "bandpass", noiseFreq: 2100, noiseQ: 0.6,
        seconds: 0.4,
      });
    case "side-stick":
      return P({
        noiseGain: 0.7, noiseDecay: 0.025, noiseFilter: "bandpass",
        noiseFreq: 1700, noiseQ: 2.5, seconds: 0.12,
        partials: [[840, 0.3, 0.03]],
      });
    case "clap":
      return P({
        noiseGain: 0.9, noiseDecay: 0.16, noiseFilter: "bandpass",
        noiseFreq: 1200, noiseQ: 1.4, bursts: 3, seconds: 0.5,
      });
    case "hihat-closed":
      return P({
        noiseGain: 0.5, noiseDecay: 0.03, noiseFilter: "highpass",
        noiseFreq: 7500, seconds: 0.12,
        partials: [[9800, 0.12, 0.03], [12400, 0.08, 0.02]],
      });
    case "hihat-pedal":
      return P({
        noiseGain: 0.45, noiseDecay: 0.045, noiseFilter: "highpass",
        noiseFreq: 7000, seconds: 0.16,
      });
    case "hihat-open":
      return P({
        noiseGain: 0.5, noiseDecay: 0.28, noiseFilter: "highpass",
        noiseFreq: 7500, seconds: 0.9,
        partials: [[9800, 0.1, 0.2], [13100, 0.07, 0.15]],
      });
    case "crash":
    case "crash-2":
    case "cymbal":
    case "suspended-cymbal":
      return P({
        noiseGain: 0.8, noiseDecay: 0.65, noiseFilter: "highpass",
        noiseFreq: 5200, seconds: 2.4,
        partials: [[6300, 0.14, 0.8], [8900, 0.1, 0.6], [11700, 0.07, 0.4]],
      });
    case "china":
      return P({
        noiseGain: 0.8, noiseDecay: 0.4, noiseFilter: "bandpass",
        noiseFreq: 3800, noiseQ: 0.7, seconds: 1.5,
        partials: [[2900, 0.16, 0.4], [5100, 0.12, 0.3]],
      });
    case "splash":
      return P({
        noiseGain: 0.65, noiseDecay: 0.18, noiseFilter: "highpass",
        noiseFreq: 6800, seconds: 0.7,
      });
    case "ride":
    case "ride-2":
      return P({
        noiseGain: 0.4, noiseDecay: 0.3, noiseFilter: "highpass",
        noiseFreq: 8200, seconds: 1.1,
        partials: [[5200, 0.22, 0.35], [7400, 0.14, 0.25], [10300, 0.08, 0.15]],
      });
    case "ride-bell":
      return P({
        noiseGain: 0.25, noiseDecay: 0.12, noiseFilter: "highpass",
        noiseFreq: 8000, seconds: 0.9,
        partials: [[3400, 0.35, 0.4], [5100, 0.22, 0.3], [6900, 0.12, 0.2]],
      });
    case "tamtam":
    case "gong":
      return P({
        membraneFreq: 72, membraneEndFreq: 58, membraneDecay: 1.4,
        membraneGain: 0.5, noiseGain: 0.55, noiseDecay: 1.1,
        noiseFilter: "bandpass", noiseFreq: 900, noiseQ: 0.5,
        seconds: 3.5,
        partials: [[148, 0.3, 1.6], [223, 0.22, 1.3], [317, 0.16, 1], [463, 0.1, 0.7]],
      });
    case "triangle":
    case "triangle-open":
      return P({
        noiseGain: 0.06, noiseDecay: 0.02, noiseFilter: "highpass",
        noiseFreq: 9000,
        seconds: instrument === "triangle-open" ? 2.4 : 1.2,
        partials: [
          [5230, 0.4, instrument === "triangle-open" ? 0.9 : 0.45],
          [7410, 0.26, 0.6], [10230, 0.16, 0.4], [13900, 0.08, 0.25],
        ],
      });
    case "cowbell":
      return P({
        seconds: 0.5,
        partials: [[587, 0.5, 0.18], [845, 0.4, 0.14], [1175, 0.15, 0.08]],
      });
    case "agogo-high":
    case "agogo-low": {
      const base = instrument === "agogo-high" ? 880 : 660;
      return P({
        seconds: 0.6,
        partials: [[base, 0.5, 0.25], [base * 1.51, 0.28, 0.18], [base * 2.74, 0.12, 0.1]],
      });
    }
    case "tambourine":
      return P({
        noiseGain: 0.55, noiseDecay: 0.14, noiseFilter: "highpass",
        noiseFreq: 8600, bursts: 2, seconds: 0.55,
        partials: [[10200, 0.14, 0.12], [12800, 0.1, 0.09]],
      });
    case "cabasa":
    case "maracas":
      return P({
        noiseGain: 0.55, noiseDecay: 0.07, noiseFilter: "highpass",
        noiseFreq: 6200, seconds: 0.3,
      });
    case "claves":
    case "castanets":
      return P({
        seconds: 0.16,
        partials: [[2480, 0.55, 0.045], [3720, 0.25, 0.03]],
        noiseGain: 0.2, noiseDecay: 0.015, noiseFilter: "bandpass",
        noiseFreq: 2600, noiseQ: 2,
      });
    case "woodblock-high":
    case "woodblock-low":
    case "temple-block": {
      const base =
        instrument === "woodblock-high" ? 1080
        : instrument === "temple-block" ? 760 : 840;
      return P({
        seconds: 0.25,
        partials: [[base, 0.6, 0.07], [base * 2.76, 0.2, 0.04]],
        noiseGain: 0.18, noiseDecay: 0.02, noiseFilter: "bandpass",
        noiseFreq: base * 1.4, noiseQ: 2,
      });
    }
    case "vibraslap":
      return P({
        noiseGain: 0.5, noiseDecay: 0.35, noiseFilter: "bandpass",
        noiseFreq: 2400, noiseQ: 1.2, bursts: 6, seconds: 0.9,
        partials: [[1180, 0.2, 0.3]],
      });
    case "whistle-short":
    case "whistle-long":
      return P({
        seconds: instrument === "whistle-long" ? 0.8 : 0.3,
        partials: [[2350, 0.4, instrument === "whistle-long" ? 0.35 : 0.13]],
        noiseGain: 0.22, noiseDecay: 0.12, noiseFilter: "bandpass",
        noiseFreq: 2350, noiseQ: 6,
      });
    case "guiro-short":
    case "guiro-long":
      return P({
        noiseGain: 0.6, noiseDecay: instrument === "guiro-long" ? 0.3 : 0.12,
        noiseFilter: "bandpass", noiseFreq: 1800, noiseQ: 1.6,
        bursts: instrument === "guiro-long" ? 9 : 4,
        seconds: instrument === "guiro-long" ? 0.8 : 0.35,
      });
    case "whip":
      return P({
        noiseGain: 0.95, noiseDecay: 0.05, noiseFilter: "bandpass",
        noiseFreq: 1500, noiseQ: 0.8, seconds: 0.25,
        partials: [[420, 0.4, 0.05]],
      });
    case "anvil":
      return P({
        seconds: 1.1,
        partials: [[1560, 0.45, 0.4], [2340, 0.3, 0.3], [3890, 0.18, 0.2], [5230, 0.1, 0.12]],
        noiseGain: 0.25, noiseDecay: 0.03, noiseFilter: "highpass",
        noiseFreq: 4000,
      });
    case "brake-drum":
      return P({
        seconds: 0.7,
        partials: [[720, 0.5, 0.25], [1085, 0.32, 0.18], [1730, 0.16, 0.1]],
        noiseGain: 0.3, noiseDecay: 0.04, noiseFilter: "bandpass",
        noiseFreq: 1100, noiseQ: 1.5,
      });
    default:
      break;
  }
  // 膜楽器 (タム・コンガ・ボンゴ・ティンバレス・クイーカ) は
  // GM番号が高いほど高く短い。
  if (gm !== null && gm >= 41 && gm <= 79) {
    const base = 82 * Math.pow(2, (gm - 41) / 14);
    const cuica = instrument.startsWith("cuica");
    return P({
      membraneFreq: base * 1.25, membraneEndFreq: base,
      membraneDecay: cuica ? 0.3 : 0.16, membraneGain: 0.85,
      noiseGain: 0.22, noiseDecay: 0.03, noiseFilter: "bandpass",
      noiseFreq: base * 6, noiseQ: 1, seconds: 0.7,
      partials: cuica ? [[base * 2.4, 0.25, 0.25]] : [[base * 1.59, 0.2, 0.1]],
    });
  }
  return P({
    noiseGain: 0.5, noiseDecay: 0.12, noiseFilter: "bandpass",
    noiseFreq: 2000, seconds: 0.4,
  });
}

const drumCache = new Map<string, AudioBuffer>();

function drumBuffer(
  ctx: BaseAudioContext,
  instrument: string,
  freq: number,
  velocity: number,
): AudioBuffer {
  const bucket = Math.round(velocity * 4);
  const key = `${ctx.sampleRate}:${instrument}:${Math.round(freq)}:${bucket}`;
  const cached = drumCache.get(key);
  if (cached) return cached;
  const sr = ctx.sampleRate;
  const params = drumSynthParams(instrument, freq);
  const length = Math.ceil(params.seconds * sr);
  const buffer = ctx.createBuffer(1, length, sr);
  const out = buffer.getChannelData(0);
  const noise = seededNoise(
    [...instrument].reduce((a, c) => a * 31 + c.charCodeAt(0), 7) * 2654435761,
  );
  // ノイズ成分: RBJバイカッドで帯域を切り、指数減衰させる。
  // bursts がある楽器は短い間隔で包絡を再励振する。
  if (params.noiseGain > 0) {
    const w0 = (2 * Math.PI * Math.min(params.noiseFreq, sr * 0.45)) / sr;
    const alpha = Math.sin(w0) / (2 * params.noiseQ);
    const cos = Math.cos(w0);
    let b0 = 0, b1 = 0, b2 = 0;
    if (params.noiseFilter === "highpass") {
      b0 = (1 + cos) / 2; b1 = -(1 + cos); b2 = (1 + cos) / 2;
    } else if (params.noiseFilter === "lowpass") {
      b0 = (1 - cos) / 2; b1 = 1 - cos; b2 = (1 - cos) / 2;
    } else {
      b0 = alpha; b1 = 0; b2 = -alpha;
    }
    const a0 = 1 + alpha;
    const a1 = (-2 * cos) / a0;
    const a2 = (1 - alpha) / a0;
    b0 /= a0; b1 /= a0; b2 /= a0;
    let x1 = 0, x2 = 0, y1 = 0, y2 = 0;
    const burstGap = params.bursts > 0 ? Math.round(0.028 * sr) : 0;
    for (let i = 0; i < length; i++) {
      const x = noise();
      const y = b0 * x + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2;
      x2 = x1; x1 = x; y2 = y1; y1 = y;
      const t = i / sr;
      let env = Math.exp(-t / params.noiseDecay);
      if (burstGap > 0) {
        const phase = i % burstGap;
        const burstIndex = Math.floor(i / burstGap);
        env =
          burstIndex < params.bursts
            ? Math.exp(-phase / (0.012 * sr)) * Math.exp(-t / params.noiseDecay)
            : env * 0.4;
      }
      out[i] = (out[i] ?? 0) + y * env * params.noiseGain;
    }
  }
  // 膜成分: 周波数が下がりながら減衰する正弦波。
  if (params.membraneGain > 0 && params.membraneFreq > 0) {
    let phase = 0;
    for (let i = 0; i < length; i++) {
      const t = i / sr;
      const f =
        params.membraneEndFreq +
        (params.membraneFreq - params.membraneEndFreq) *
          Math.exp(-t / 0.03);
      phase += (2 * Math.PI * f) / sr;
      out[i] =
        (out[i] ?? 0) +
        Math.sin(phase) *
          Math.exp(-t / params.membraneDecay) *
          params.membraneGain;
    }
  }
  // 金属部分音。
  for (const [f, gain, decay] of params.partials) {
    if (f >= sr / 2) continue;
    for (let i = 0; i < length; i++) {
      const t = i / sr;
      out[i] =
        (out[i] ?? 0) + Math.sin(2 * Math.PI * f * t) * Math.exp(-t / decay) * gain;
    }
  }
  // 頭のクリックを避ける短いフェードインとピーク正規化。
  const fade = Math.min(length, Math.round(0.0015 * sr));
  for (let i = 0; i < fade; i++) out[i] = (out[i] ?? 0) * (i / fade);
  let peak = 0;
  for (let i = 0; i < length; i++) peak = Math.max(peak, Math.abs(out[i] ?? 0));
  if (peak > 0) {
    const scale = 0.9 / peak;
    for (let i = 0; i < length; i++) out[i] = (out[i] ?? 0) * scale;
  }
  if (drumCache.size >= 128) drumCache.clear();
  drumCache.set(key, buffer);
  return buffer;
}

function synthDrum(
  ctx: BaseAudioContext,
  dest: AudioNode,
  instrument: string,
  freq: number,
  start: number,
  velocity: number,
): void {
  const source = ctx.createBufferSource();
  source.buffer = drumBuffer(ctx, instrument, freq, velocity);
  const gain = ctx.createGain();
  gain.gain.value = 0.55 * Math.pow(Math.min(1, velocity), 1.1);
  source.connect(gain);
  gain.connect(dest);
  source.start(start);
}

export class Player {
  private ctx: AudioContext | null = null;
  private master: GainNode | null = null;
  private timers: number[] = [];
  private generation = 0;
  // 再生位置の追跡 (ピアノロールのプレイヘッド用)。
  // 開始時刻・開始拍・拍あたり秒数から現在拍を導出する。
  private startedAtCtx = 0;
  private startedBeat = 0;
  private secPerBeat = 0.5;
  private totalBeatsValue = 0;
  playing = false;
  currentBar = 0;

  /** 現在の再生位置 (0始まりの拍)。停止中は null。 */
  positionBeats(): number | null {
    if (!this.playing || !this.ctx) return null;
    const pos =
      this.startedBeat +
      (this.ctx.currentTime - this.startedAtCtx) / this.secPerBeat;
    return Math.min(this.totalBeatsValue, Math.max(this.startedBeat, pos));
  }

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
   * 演奏パッドの即時発音。同じ Karplus-Strong 弦モデルを使い、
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

  /**
   * 演奏パッドのドラム配置の即時発音。freq はティンパニ等の
   * 有音高打楽器用 (無音高は 0)。
   */
  playDrum(
    instrument: string,
    volume: number,
    velocity: number,
    freq = 0,
  ): void {
    const ctx = this.ensureCtx();
    void ctx.resume();
    if (this.master) {
      this.master.gain.cancelScheduledValues(ctx.currentTime);
      this.master.gain.setValueAtTime(volume, ctx.currentTime);
    }
    synthDrum(
      ctx,
      this.master as GainNode,
      instrument,
      freq,
      ctx.currentTime + 0.005,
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
    const total = totalBeats(score);
    const startBeat = Math.min(
      Math.max(0, total),
      Math.max(0, opts.startBeat ?? (opts.startBar - 1) * barBeats),
    );
    const secPerBeat = 60 / opts.tempo;
    const t0 = ctx.currentTime + 0.06;
    this.playing = true;
    this.startedAtCtx = t0;
    this.startedBeat = startBeat;
    this.secPerBeat = secPerBeat;
    this.totalBeatsValue = total;
    for (const ev of events) {
      if (ev.startBeat + ev.beats <= startBeat + 1e-9) continue;
      if (ev.startBeat < startBeat - 1e-9) {
        // 開始位置をまたいで鳴っている音は、残りの長さで即時発音する
        // (スクラブ・途中小節からの再生)。無音高打楽器は打ち直さない。
        if (ev.instrument && ev.freq <= 0) continue;
        const ringBeats = ev.ringBeats - (startBeat - ev.startBeat);
        if (ringBeats <= 0.02) continue;
        if (ev.instrument)
          synthDrum(ctx, this.master as GainNode, ev.instrument, ev.freq, t0, ev.velocity);
        else
          synthNote(
            ctx,
            this.master as GainNode,
            ev.freq,
            t0,
            ringBeats * secPerBeat,
            ev.velocity,
          );
        continue;
      }
      const start = t0 + (ev.startBeat - startBeat) * secPerBeat;
      if (ev.instrument)
        synthDrum(ctx, this.master as GainNode, ev.instrument, ev.freq, start, ev.velocity);
      else
        synthNote(
          ctx,
          this.master as GainNode,
          ev.freq,
          start,
          ev.ringBeats * secPerBeat,
          ev.velocity,
        );
    }
    const bars = Math.max(1, Math.ceil(total / barBeats));
    const firstBar = Math.min(bars, Math.floor(startBeat / barBeats) + 1);
    for (let bar = firstBar; bar <= bars; bar++) {
      const at = (bar - 1) * barBeats;
      const delayMs = Math.max(0, (at - startBeat) * secPerBeat * 1000);
      const timer = window.setTimeout(() => {
        if (this.generation !== gen) return;
        this.currentBar = bar;
        opts.onBar?.(bar);
      }, delayMs);
      this.timers.push(timer);
    }
    const endMs = Math.max(0, (total - startBeat) * secPerBeat * 1000) + 400;
    const endTimer = window.setTimeout(() => {
      if (this.generation !== gen) return;
      if (opts.loop) {
        this.play(score, { ...opts, startBar: 1, startBeat: 0 });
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
    if (ev.instrument)
      synthDrum(offline, master, ev.instrument, ev.freq, ev.startBeat * secPerBeat + 0.05, ev.velocity);
    else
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
