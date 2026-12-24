// OMT2拡張のチェック: 非和声音の分類・拍節的不協和・比分布。
// React/DOM/WebAudio 非依存の純粋ロジック。
//
// 正本は Factor 本体 (factor-music-words) の
// music.notation.nonchord / music.notation.metrical /
// music.notation.ratio-distribution で、判定が食い違う場合は
// 本体が正。エディタ側は次の点で近似である。
//
// - 非和声音: 運動の分類 (classify-nonchord) と強拍判定は本体を
//   そのまま移植したが、「どの和音の外か」は本体が roman の
//   和音判定を使うのに対し、こちらは拍単位の窓で推定した和音
//   (音級の重み付き当てはめ) を使う。二次ドミナントや借用和音
//   など推定候補にない和音、拍の途中で変わる和声ではずれる。
// - 拍節的不協和: 層の推定 (等間隔4音以上の最長連なり) と
//   grouping/displacement の判定は本体どおり。ただしエディタの
//   音符モデルには反復展開・装飾音の区別がないため、書かれた
//   音符の発音位置そのままで数える。
// - 比分布: 本体は正確な有理数で数えるが、エディタの調律表は
//   浮動小数点なので、ペア比を分母・分子128以下の分数へ復元
//   して数える (復元できないものは「その他」)。meantone の
//   ような無理数比は本体では「その他」に入るが、こちらでは
//   近い分数に寄ることがある。

import {
  barBeatsOf,
  beatsToFraction,
  pitchName,
  ratioFor,
  type Pitch,
  type Score,
} from "./music";

// ------------------------------------------------------------ fractions

export interface Fraction {
  n: number;
  d: number;
}

function gcd(a: number, b: number): number {
  a = Math.abs(a);
  b = Math.abs(b);
  while (b !== 0) [a, b] = [b, a % b];
  return a || 1;
}

export function makeFraction(n: number, d: number): Fraction {
  if (d < 0) {
    n = -n;
    d = -d;
  }
  const g = gcd(n, d);
  return { n: n / g, d: d / g };
}

function fracFromBeats(beats: number): Fraction {
  const [n, d] = beatsToFraction(beats);
  return makeFraction(n, d);
}

function fracSub(a: Fraction, b: Fraction): Fraction {
  return makeFraction(a.n * b.d - b.n * a.d, a.d * b.d);
}

function fracCmp(a: Fraction, b: Fraction): number {
  return a.n * b.d - b.n * a.d;
}

function fracEq(a: Fraction, b: Fraction): boolean {
  return a.n === b.n && a.d === b.d;
}

/** a mod b (a >= 0, b > 0)。本体の phase = start mod period に対応。 */
function fracMod(a: Fraction, b: Fraction): Fraction {
  const q = Math.floor((a.n * b.d) / (a.d * b.n));
  return makeFraction(a.n * b.d - q * b.n * a.d, a.d * b.d);
}

export function formatFraction(f: Fraction): string {
  return f.d === 1 ? `${f.n}` : `${f.n}/${f.d}`;
}

/** 本体 realign-period: 有理数周期の最小公倍数。 */
export function realignPeriod(a: Fraction, b: Fraction): Fraction {
  const lcm = (x: number, y: number) => (x * y) / gcd(x, y);
  return makeFraction(lcm(a.n, b.n), gcd(a.d, b.d));
}

// ------------------------------------------------------------ segments

interface Segment {
  voice: number; // 全段通しの声部番号 (0始まり)
  pitch: Pitch;
  onset: number; // 曲頭からの拍
  end: number;
  bar: number; // 発音開始の小節 (1始まり)
  beat: number; // 小節内の位置 (拍)
}

const EPS = 1e-9;

/** 声部を段をまたいだ通し番号で平らにする (本体 score-voices 順)。 */
function flatVoices(score: Score) {
  const voices = [];
  for (const staff of score.staves) voices.push(...staff.voices);
  return voices;
}

/**
 * 鳴っている音高の区間。本体 score-nonchord-segments と同じく
 * タイは併合し、書かれた順に読む。打楽器の頭部は含めない
 * (ティンパニ等の有音高は pitches 側に入る)。
 */
function scoreSegments(score: Score): Segment[] {
  const segments: Segment[] = [];
  flatVoices(score).forEach((voice, vi) => {
    const pending = new Map<string, Segment>();
    for (const note of voice.notes) {
      if (note.rest || note.spacer) continue;
      const tieStart = note.marks.includes("tie-start");
      for (const pitch of note.pitches) {
        const key = `${pitch.step},${pitch.semi}`;
        const held = pending.get(key);
        if (held) {
          held.end = note.startBeat + note.beats;
          if (!tieStart) pending.delete(key);
        } else {
          const segment: Segment = {
            voice: vi,
            pitch,
            onset: note.startBeat,
            end: note.startBeat + note.beats,
            bar: note.bar,
            beat: note.beatInBar,
          };
          segments.push(segment);
          if (tieStart) pending.set(key, segment);
        }
      }
    }
  });
  return segments;
}

function samePitch(a: Pitch, b: Pitch): boolean {
  return a.step === b.step && a.semi === b.semi;
}

/**
 * 同じ声部で隣接する区間 (本体 (neighbour))。候補が複数ある
 * 和音声部では同音高のものだけを信じ、それ以外は「なし」。
 */
function neighbour(
  segments: Segment[],
  segment: Segment,
  prev: boolean,
): Segment | null {
  const candidates = segments.filter(
    (other) =>
      other !== segment &&
      other.voice === segment.voice &&
      (prev
        ? Math.abs(other.end - segment.onset) < 1e-6
        : Math.abs(other.onset - segment.end) < 1e-6),
  );
  if (candidates.length === 1) return candidates[0] ?? null;
  const same = candidates.filter((c) => samePitch(c.pitch, segment.pitch));
  return same.length === 1 ? (same[0] ?? null) : null;
}

// ------------------------------------------------------- 非和声音の分類

export type NonchordKind =
  | "PT"
  | "NT"
  | "APP"
  | "ESC"
  | "SUS"
  | "RET"
  | "ANT"
  | "PED";

export const NONCHORD_KIND_JA: Record<NonchordKind, string> = {
  PT: "経過音",
  NT: "刺繍音",
  APP: "倚音",
  ESC: "逸音",
  SUS: "掛留音",
  RET: "遅延音",
  ANT: "先行音",
  PED: "保続音",
};

/**
 * 強拍判定 (本体 accented-beat?)。拍子の拍単位 (6/8 では八分)
 * の上にあれば強拍。弱起小節の拍0も強拍と読むのは本体と同じ制限。
 */
export function accentedBeat(beat: number, time: [number, number]): boolean {
  const unit = 4 / time[1];
  const q = beat / unit;
  return Math.abs(q - Math.round(q)) < 1e-6;
}

type MotionClass = "same" | "step" | "leap";

/** 本体 (motion)。半音の動き (F→F#) は順次、増二度は跳躍。 */
function motion(from: Pitch, to: Pitch): { cls: MotionClass; dir: number } {
  const dstep = to.step - from.step;
  const dsemi = to.semi - from.semi;
  const sign = (n: number) => (n > 0 ? 1 : n < 0 ? -1 : 0);
  if (dstep === 0 && dsemi === 0) return { cls: "same", dir: 0 };
  if (Math.abs(dstep) === 1 && Math.abs(dsemi) <= 2)
    return { cls: "step", dir: sign(dsemi === 0 ? dstep : dsemi) };
  if (dstep === 0 && Math.abs(dsemi) === 1)
    return { cls: "step", dir: sign(dsemi) };
  return { cls: "leap", dir: sign(dsemi) };
}

/**
 * 運動による分類 (本体 classify-nonchord の移植)。
 * prev/next が null のときは句頭・休符後・曲末として扱う。
 * 跳躍で入って跳躍で出るもの、接近のないものは分類なし (null)。
 */
export function classifyNonchord(
  prev: Pitch | null,
  pitch: Pitch,
  next: Pitch | null,
  accented: boolean,
): NonchordKind | null {
  const into = prev ? motion(prev, pitch) : null;
  const out = next ? motion(pitch, next) : null;
  const inSame = into?.cls === "same";
  const outSame = out?.cls === "same";
  const inStep = into?.cls === "step";
  const outStep = out?.cls === "step";
  const inLeap = into?.cls === "leap";
  const outLeap = out?.cls === "leap";
  if (inSame && outSame) return "PED";
  if (inSame && outStep && out?.dir === -1) return "SUS";
  if (inSame && outStep && out?.dir === 1) return "RET";
  if (inSame) return accented ? "SUS" : "PED";
  if (outSame && into) return "ANT";
  if (inStep && outStep && into?.dir === out?.dir) return "PT";
  if (inStep && outStep) return "NT";
  if (inLeap && outStep) return "APP";
  if (inLeap && !out && accented) return "APP";
  if (inStep && outLeap && into?.dir !== out?.dir) return "ESC";
  return null;
}

// --- 和音推定 (エディタ側の近似。本体は roman の判定を使う) ---

const NATURAL_SEMI = [0, 2, 4, 5, 7, 9, 11];
const LETTER_UPPER = ["C", "D", "E", "F", "G", "A", "B"];
const MODE_SEMIS: Record<string, number[]> = {
  major: [0, 2, 4, 5, 7, 9, 11],
  ionian: [0, 2, 4, 5, 7, 9, 11],
  dorian: [0, 2, 3, 5, 7, 9, 10],
  phrygian: [0, 1, 3, 5, 7, 8, 10],
  lydian: [0, 2, 4, 6, 7, 9, 11],
  mixolydian: [0, 2, 4, 5, 7, 9, 10],
  minor: [0, 2, 3, 5, 7, 8, 10],
  aeolian: [0, 2, 3, 5, 7, 8, 10],
  locrian: [0, 1, 3, 5, 6, 8, 10],
};

/** 音級 (本体 (pc): 綴りの段と半音の組)。異名同音は別音級。 */
function pcKey(p: Pitch): string {
  const step = ((p.step % 7) + 7) % 7;
  const semi = ((p.semi % 12) + 12) % 12;
  return `${step},${semi}`;
}

interface ChordCandidate {
  pcs: ReadonlySet<string>;
  rootPc: string;
  label: string;
  diatonic: boolean;
}

const CHORD_QUALITIES: {
  suffix: string;
  steps: number[];
  semis: number[];
}[] = [
  { suffix: "", steps: [0, 2, 4], semis: [0, 4, 7] },
  { suffix: "m", steps: [0, 2, 4], semis: [0, 3, 7] },
  { suffix: "dim", steps: [0, 2, 4], semis: [0, 3, 6] },
  { suffix: "aug", steps: [0, 2, 4], semis: [0, 4, 8] },
  { suffix: "7", steps: [0, 2, 4, 6], semis: [0, 4, 7, 10] },
  { suffix: "maj7", steps: [0, 2, 4, 6], semis: [0, 4, 7, 11] },
  { suffix: "m7", steps: [0, 2, 4, 6], semis: [0, 3, 7, 10] },
  { suffix: "m7♭5", steps: [0, 2, 4, 6], semis: [0, 3, 6, 10] },
  { suffix: "dim7", steps: [0, 2, 4, 6], semis: [0, 3, 6, 9] },
];

/** 調の音階から作れる三和音・七和音の音級集合 (短調は導音上げも)。 */
function diatonicChordSets(score: Score): Set<string> {
  const semis = MODE_SEMIS[score.mode] ?? MODE_SEMIS["major"] ?? [];
  const scalePc = (degree: number, raisedLeading: boolean): string => {
    const d = ((degree % 7) + 7) % 7;
    const step = (((score.tonic.step + d) % 7) + 7) % 7;
    let semi = score.tonic.semi + (semis[d] ?? 0);
    if (raisedLeading && d === 6) semi += 1;
    return `${step},${((semi % 12) + 12) % 12}`;
  };
  const sets = new Set<string>();
  const minor = score.mode === "minor" || score.mode === "aeolian";
  for (const raised of minor ? [false, true] : [false]) {
    for (let root = 0; root < 7; root++) {
      for (const tones of [
        [0, 2, 4],
        [0, 2, 4, 6],
      ]) {
        const pcs = tones.map((t) => scalePc(root + t, raised));
        sets.add([...pcs].sort().join(" "));
      }
    }
  }
  return sets;
}

function chordCandidates(score: Score): ChordCandidate[] {
  const diatonic = diatonicChordSets(score);
  const bySet = new Map<string, ChordCandidate>();
  for (let rootStep = 0; rootStep < 7; rootStep++) {
    for (const alter of [-1, 0, 1]) {
      const rootSemi = ((NATURAL_SEMI[rootStep] ?? 0) + alter + 12) % 12;
      for (const quality of CHORD_QUALITIES) {
        const pcs = new Set(
          quality.steps.map((stepOff, i) => {
            const step = (rootStep + stepOff) % 7;
            const semi = (rootSemi + (quality.semis[i] ?? 0)) % 12;
            return `${step},${semi}`;
          }),
        );
        const setKey = [...pcs].sort().join(" ");
        if (bySet.has(setKey)) continue;
        const alterMark = alter > 0 ? "♯" : alter < 0 ? "♭" : "";
        bySet.set(setKey, {
          pcs,
          rootPc: `${rootStep},${rootSemi}`,
          label: `${LETTER_UPPER[rootStep] ?? "?"}${alterMark}${quality.suffix}`,
          diatonic: diatonic.has(setKey),
        });
      }
    }
  }
  return [...bySet.values()];
}

interface WindowChord {
  start: number;
  chord: ChordCandidate | null;
}

/**
 * 拍単位の窓ごとに和音を推定する。窓の中で鳴る音級を
 * 長さ (強拍発音は1.5倍) で重み付けし、覆える重みが最大の
 * 候補を選ぶ。七和音・非調内和音・欠けた構成音には罰点、
 * バスが根音・直前の和音と同じ場合には加点して、装飾音を
 * 吸収しない側へ倒す。
 */
function estimateChords(
  score: Score,
  segments: Segment[],
): { unit: number; windows: WindowChord[] } {
  const unit = 4 / score.time[1];
  const candidates = chordCandidates(score);
  const maxEnd = segments.reduce((m, s) => Math.max(m, s.end), 0);
  const windows: WindowChord[] = [];
  let previous: ChordCandidate | null = null;
  for (let start = 0; start < maxEnd - EPS; start += unit) {
    const end = start + unit;
    const weights = new Map<string, number>();
    let total = 0;
    let bass: Segment | null = null;
    for (const segment of segments) {
      const overlap =
        Math.min(segment.end, end) - Math.max(segment.onset, start);
      if (overlap <= EPS) continue;
      const accentedOnset =
        segment.onset >= start - EPS &&
        segment.onset < end - EPS &&
        accentedBeat(segment.beat, score.time);
      const weight = overlap * (accentedOnset ? 1.5 : 1);
      const key = pcKey(segment.pitch);
      weights.set(key, (weights.get(key) ?? 0) + weight);
      total += weight;
      if (
        !bass ||
        segment.pitch.semi < bass.pitch.semi ||
        (segment.pitch.semi === bass.pitch.semi &&
          segment.pitch.step < bass.pitch.step)
      )
        bass = segment;
    }
    if (total <= EPS) {
      windows.push({ start, chord: previous });
      continue;
    }
    const bassPc = bass ? pcKey(bass.pitch) : null;
    let best: ChordCandidate | null = null;
    let bestScore = -Infinity;
    for (const candidate of candidates) {
      let covered = 0;
      let absent = 0;
      for (const pc of candidate.pcs) {
        const w = weights.get(pc) ?? 0;
        covered += w;
        if (w <= EPS) absent++;
      }
      let value = covered;
      value -= 0.12 * total * (candidate.pcs.size - 3);
      value -= 0.03 * total * absent;
      if (!candidate.diatonic) value -= 0.06 * total;
      if (bassPc !== null && candidate.rootPc === bassPc)
        value += 0.08 * total;
      if (previous && candidate === previous) value += 0.08 * total;
      if (
        value > bestScore + EPS ||
        (Math.abs(value - bestScore) <= EPS &&
          best !== null &&
          ((candidate.diatonic && !best.diatonic) ||
            (candidate.diatonic === best.diatonic &&
              candidate.pcs.size < best.pcs.size)))
      ) {
        best = candidate;
        bestScore = value;
      }
    }
    windows.push({ start, chord: best });
    if (best) previous = best;
  }
  return { unit, windows };
}

export interface NonchordTone {
  kind: NonchordKind;
  kindJa: string;
  accented: boolean;
  voice: number; // 0始まり
  bar: number;
  beat: number; // 小節内の位置 (拍)
  onset: number;
  pitch: Pitch;
  prev: Pitch | null;
  next: Pitch | null;
  /** 推定和音の表示名 (近似)。 */
  chordLabel: string;
  /** 解決先への比 (next/pitch)。分数で表せないときは null。 */
  resolutionRatio: Fraction | null;
  /** 解決先へのセント (next がないときは null)。 */
  resolutionCents: number | null;
}

/** 浮動小数点の比を分母・分子上限内の分数へ復元する。 */
export function ratioToFraction(
  ratio: number,
  limit: number,
  toleranceCents: number,
): Fraction | null {
  if (!(ratio > 0) || !Number.isFinite(ratio)) return null;
  let best: Fraction | null = null;
  let bestErr = Infinity;
  for (let d = 1; d <= limit; d++) {
    const n = Math.round(ratio * d);
    if (n < 1 || n > limit) continue;
    const err = Math.abs(1200 * Math.log2(ratio / (n / d)));
    if (err < bestErr - 1e-12) {
      bestErr = err;
      best = makeFraction(n, d);
    }
  }
  return bestErr <= toleranceCents ? best : null;
}

/**
 * 非和声音の一覧 (本体 score-decorations の形)。発音開始の
 * 切れ目ごとに、その時点で推定和音の外にある音を分類し、
 * 同じ音は最初に非和声音として聞こえた位置で一度だけ出す
 * (掛留音は和声が離れた位置に出る)。分類できない音は出さない。
 */
export function nonchordTones(score: Score, tuning: string): NonchordTone[] {
  const segments = scoreSegments(score);
  if (segments.length === 0) return [];
  const { unit, windows } = estimateChords(score, segments);
  const chordAt = (t: number): ChordCandidate | null => {
    const index = Math.floor((t + EPS) / unit);
    return windows[index]?.chord ?? null;
  };
  const boundaries = [...new Set(segments.map((s) => Math.round(s.onset * 1e6)))]
    .sort((a, b) => a - b)
    .map((t) => t / 1e6);
  const reported = new Set<Segment>();
  const tones: NonchordTone[] = [];
  for (const t of boundaries) {
    const chord = chordAt(t);
    if (!chord) continue;
    const starter = segments.find((s) => Math.abs(s.onset - t) < 1e-6);
    if (!starter) continue;
    const accented = accentedBeat(starter.beat, score.time);
    for (const segment of segments) {
      if (reported.has(segment)) continue;
      if (!(segment.onset <= t + EPS && t < segment.end - EPS)) continue;
      if (chord.pcs.has(pcKey(segment.pitch))) continue;
      const prev =
        segment.onset < t - EPS
          ? segment.pitch
          : (neighbour(segments, segment, true)?.pitch ?? null);
      const next = neighbour(segments, segment, false)?.pitch ?? null;
      const kind = classifyNonchord(prev, segment.pitch, next, accented);
      if (!kind) continue;
      reported.add(segment);
      let resolutionRatio: Fraction | null = null;
      let resolutionCents: number | null = null;
      if (next) {
        const ratio =
          ratioFor(next, score.tonic, tuning) /
          ratioFor(segment.pitch, score.tonic, tuning);
        resolutionCents = 1200 * Math.log2(ratio);
        resolutionRatio = ratioToFraction(ratio, 128, 0.5);
      }
      tones.push({
        kind,
        kindJa: NONCHORD_KIND_JA[kind],
        accented,
        voice: segment.voice,
        bar: starter.bar,
        beat: starter.beat,
        onset: t,
        pitch: segment.pitch,
        prev,
        next,
        chordLabel: chord.label,
        resolutionRatio,
        resolutionCents,
      });
    }
  }
  return tones.sort((a, b) => a.onset - b.onset || a.voice - b.voice);
}

/** 非和声音1件の表示行。 */
export function nonchordToneLabel(tone: NonchordTone): string {
  const beatLabel = `${trimNumber(tone.beat + 1)}拍目`;
  const parts = [
    `${tone.kindJa} ${tone.kind}`,
    tone.accented ? "強拍" : "弱拍",
    `推定和音 ${tone.chordLabel} の外`,
  ];
  if (tone.next) {
    const ratio = tone.resolutionRatio
      ? `比 ${formatFraction(tone.resolutionRatio)}`
      : tone.resolutionCents !== null
        ? `約 ${tone.resolutionCents >= 0 ? "+" : ""}${Math.round(tone.resolutionCents)}¢`
        : "";
    parts.push(`${pitchName(tone.next)} へ解決 ${ratio}`.trim());
  } else if (tone.kind === "SUS" || tone.kind === "APP") {
    parts.push("未解決");
  }
  return `第${tone.bar}小節 ${beatLabel} 声部${tone.voice + 1} ${pitchName(tone.pitch)}（${parts.join("、")}）`;
}

function trimNumber(n: number): string {
  return `${Math.round(n * 1000) / 1000}`;
}

// ------------------------------------------------------- 拍節的不協和

export interface MetricalLayer {
  voice: number; // 0始まり。-1 は拍子 (小節) の層
  period: Fraction;
  phase: Fraction;
  start: Fraction;
  end: Fraction;
  onsets: number; // 層をなす等間隔の発音数
}

export interface MetricalDissonance {
  kind: "grouping" | "displacement";
  kindJa: string;
  layers: [MetricalLayer, MetricalLayer];
  realign: Fraction;
}

/** 声部の発音位置 (タイ継続は発音でない)。打楽器の打撃も含む。 */
function voiceOnsets(score: Score): Fraction[][] {
  return flatVoices(score).map((voice) => {
    const seen = new Set<string>();
    const onsets: Fraction[] = [];
    for (const note of voice.notes) {
      if (note.rest || note.spacer) continue;
      if (note.pitches.length === 0 && (note.percussion?.length ?? 0) === 0)
        continue;
      if (note.marks.includes("tie-end")) continue;
      const onset = fracFromBeats(note.startBeat);
      const key = formatFraction(onset);
      if (seen.has(key)) continue;
      seen.add(key);
      onsets.push(onset);
    }
    return onsets.sort(fracCmp);
  });
}

/**
 * 層の推定 (本体 metrical-layers)。声部ごとに、等間隔の発音が
 * 4音以上続く最長の連なりだけを層とみなす。変化に富むリズムは
 * 層にならず、何も報告しない (誤検出を避ける側の設計)。
 */
export function metricalLayers(score: Score): MetricalLayer[] {
  const layers: MetricalLayer[] = [];
  voiceOnsets(score).forEach((onsets, voice) => {
    if (onsets.length < 4) return;
    const gaps: Fraction[] = [];
    for (let i = 0; i + 1 < onsets.length; i++) {
      const a = onsets[i];
      const b = onsets[i + 1];
      if (a && b) gaps.push(fracSub(b, a));
    }
    // 等しい間隔の連なり {開始index, 間隔の数, 間隔}
    const runs: { startIndex: number; length: number; gap: Fraction }[] = [];
    gaps.forEach((gap, i) => {
      const last = runs[runs.length - 1];
      if (last && fracEq(last.gap, gap)) last.length++;
      else runs.push({ startIndex: i, length: 1, gap });
    });
    let best: (typeof runs)[number] | null = null;
    for (const run of runs) {
      if (run.length < 3) continue;
      if (!best || run.length > best.length) best = run;
    }
    if (!best) return;
    const start = onsets[best.startIndex];
    if (!start || best.gap.n <= 0) return;
    const end = makeFraction(
      start.n * best.gap.d + best.length * best.gap.n * start.d,
      start.d * best.gap.d,
    );
    layers.push({
      voice,
      period: best.gap,
      phase: fracMod(start, best.gap),
      start,
      end,
      onsets: best.length + 1,
    });
  });
  return layers;
}

function pairFinding(
  a: MetricalLayer,
  b: MetricalLayer,
): MetricalDissonance | null {
  const ratio = makeFraction(a.period.n * b.period.d, a.period.d * b.period.n);
  const overlap = fracSub(
    fracCmp(a.end, b.end) <= 0 ? a.end : b.end,
    fracCmp(a.start, b.start) >= 0 ? a.start : b.start,
  );
  const realign = realignPeriod(a.period, b.period);
  if (ratio.n === 1 && ratio.d === 1) {
    // 同周期: 位相が周期で割って一致すれば協和、ずれれば転位型
    return fracEq(fracMod(a.phase, a.period), fracMod(b.phase, b.period))
      ? null
      : { kind: "displacement", kindJa: "転位型", layers: [a, b], realign };
  }
  // 整数比の細分は協和として報告しない
  if (ratio.n === 1 || ratio.d === 1) return null;
  // 重なりが再一致周期に届かないものは報告しない
  if (fracCmp(overlap, realign) < 0) return null;
  return { kind: "grouping", kindJa: "グルーピング型", layers: [a, b], realign };
}

/**
 * 拍節的不協和 (本体 metrical-dissonances)。声部層どうしの組と、
 * 周期2拍以上の層と拍子 (小節) の層との組を調べる。
 */
export function metricalDissonances(score: Score): {
  layers: MetricalLayer[];
  findings: MetricalDissonance[];
} {
  const layers = metricalLayers(score);
  const findings: MetricalDissonance[] = [];
  for (let i = 0; i < layers.length; i++) {
    for (let j = i + 1; j < layers.length; j++) {
      const a = layers[i];
      const b = layers[j];
      if (!a || !b) continue;
      const finding = pairFinding(a, b);
      if (finding) findings.push(finding);
    }
  }
  if (layers.length > 0) {
    const barBeats = fracFromBeats(barBeatsOf(score));
    const end = layers.reduce(
      (m, layer) => (fracCmp(layer.end, m) > 0 ? layer.end : m),
      makeFraction(0, 1),
    );
    const meter: MetricalLayer = {
      voice: -1,
      period: barBeats,
      phase: makeFraction(0, 1),
      start: makeFraction(0, 1),
      end,
      onsets: 0,
    };
    for (const layer of layers) {
      if (fracCmp(layer.period, makeFraction(2, 1)) < 0) continue;
      const finding = pairFinding(layer, meter);
      if (finding) findings.push(finding);
    }
  }
  return { layers, findings };
}

export function metricalLayerLabel(layer: MetricalLayer): string {
  const who = layer.voice < 0 ? "拍子" : `声部${layer.voice + 1}`;
  return `${who}（周期 ${formatFraction(layer.period)}拍・位相 ${formatFraction(layer.phase)}）`;
}

export function metricalFindingLabel(finding: MetricalDissonance): string {
  const [a, b] = finding.layers;
  if (finding.kind === "displacement") {
    const shift = fracMod(fracSub(b.phase, a.phase), a.period);
    const shiftLabel =
      fracCmp(shift, makeFraction(0, 1)) < 0
        ? formatFraction(makeFraction(-shift.n, shift.d))
        : formatFraction(shift);
    return `${finding.kindJa} displacement: ${metricalLayerLabel(a)} と ${metricalLayerLabel(b)}、位相のずれ ${shiftLabel}拍`;
  }
  return `${finding.kindJa} grouping: ${metricalLayerLabel(a)} と ${metricalLayerLabel(b)}、再一致は ${formatFraction(finding.realign)}拍ごと`;
}

// ------------------------------------------------------------ 比分布

export interface RatioComponent {
  /** "3/2" のような比の名前。「その他」は上限128を超える比の集まり。 */
  ratio: string;
  /** 長さで重み付けした量 (拍)。 */
  weight: number;
  share: number; // 全ペア量に対する割合 0..1
}

export interface RatioDistributionSummary {
  tuning: string;
  /** 重い順の上位5成分 (本体 ratio-distribution-summary と同じ)。 */
  top: RatioComponent[];
  totalWeight: number;
  /** コンマ摩擦: 81/80 のペアの重み付き量 (拍)。 */
  commaFriction: number;
  otherWeight: number;
  distinctRatios: number;
  sonorities: number;
}

const RATIO_LIMIT = 128;

/**
 * 比分布の要約 (本体 score-ratio-distribution / comma-friction)。
 * 同時音ごとに音級比の全ペア商をオクターブ内に収めて数え、
 * 長さで重み付ける。比の名前は分子・分母128以下の分数へ
 * 復元できたものだけ付け、それ以外は「その他」。
 */
export function ratioDistribution(
  score: Score,
  tuning: string,
): RatioDistributionSummary {
  const segments = scoreSegments(score);
  const cuts = new Set<number>();
  for (const segment of segments) {
    cuts.add(Math.round(segment.onset * 1e6));
    cuts.add(Math.round(segment.end * 1e6));
  }
  const times = [...cuts].sort((a, b) => a - b).map((t) => t / 1e6);
  const counts = new Map<string, number>();
  let sonorities = 0;
  for (let i = 0; i + 1 < times.length; i++) {
    const t = times[i] ?? 0;
    const next = times[i + 1] ?? t;
    const duration = next - t;
    if (duration <= EPS) continue;
    const ratios: number[] = [];
    for (const segment of segments) {
      if (!(segment.onset <= t + EPS && t < segment.end - EPS)) continue;
      let ratio = ratioFor(segment.pitch, score.tonic, tuning);
      while (ratio >= 2) ratio /= 2;
      while (ratio < 1) ratio *= 2;
      if (!ratios.some((r) => Math.abs(r - ratio) / ratio < 1e-9))
        ratios.push(ratio);
    }
    if (ratios.length < 2) continue;
    sonorities++;
    ratios.sort((a, b) => a - b);
    for (let a = 0; a < ratios.length; a++) {
      for (let b = a + 1; b < ratios.length; b++) {
        let quotient = (ratios[b] ?? 1) / (ratios[a] ?? 1);
        while (quotient >= 2) quotient /= 2;
        while (quotient < 1) quotient *= 2;
        const fraction = ratioToFraction(quotient, RATIO_LIMIT, 0.5);
        const key = fraction ? formatFraction(fraction) : "その他";
        counts.set(key, (counts.get(key) ?? 0) + duration);
      }
    }
  }
  const totalWeight = [...counts.values()].reduce((s, w) => s + w, 0);
  const components = [...counts.entries()]
    .map(([ratio, weight]) => ({
      ratio,
      weight,
      share: totalWeight > 0 ? weight / totalWeight : 0,
    }))
    .sort((a, b) => b.weight - a.weight || a.ratio.localeCompare(b.ratio));
  return {
    tuning,
    top: components.slice(0, 5),
    totalWeight,
    commaFriction: counts.get("81/80") ?? 0,
    otherWeight: counts.get("その他") ?? 0,
    distinctRatios: counts.size,
    sonorities,
  };
}
