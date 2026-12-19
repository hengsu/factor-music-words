// Push シミュレータの純粋ロジック。React / DOM / WebAudio には依存せず、
// 配置計算・声部末尾への追記・小節またぎタイ分割・クオンタイズだけを
// 扱う (standalone 版でもそのまま再利用でき、bun test で検証できる)。
// 設計は PUSH-TAB-DESIGN.md の決定事項と未決事項の確定15項目に従う。

import {
  barBeatsOf,
  beatsToDurTok,
  centsOf,
  freqFor,
  keySignatureAlters,
  naturalSemi,
  pitchAlter,
  percussionEntry,
  pitchName,
  ratioFor,
  tuningHasSpelling,
  type NoteEv,
  type PercussionHead,
  type Pitch,
  type Score,
  type Voice,
} from "./music";
import { SYNTONIC_COMMA } from "./generated/musicData";

export type PushLayout = "scale" | "lattice" | "chromatic" | "drums";
export type PushInputMode = "step" | "realtime";

export const PUSH_LAYOUTS: { id: PushLayout; label: string }[] = [
  { id: "scale", label: "スケール" },
  { id: "lattice", label: "純正律格子" },
  { id: "chromatic", label: "半音階" },
  { id: "drums", label: "ドラム" },
];

export const PUSH_DYNAMICS = ["pp", "p", "mp", "mf", "f", "ff"] as const;
export type PushDynamic = (typeof PUSH_DYNAMICS)[number];

export const DYNAMIC_VELOCITY: Record<string, number> = {
  pp: 0.32,
  p: 0.45,
  mp: 0.58,
  mf: 0.72,
  f: 0.88,
  ff: 1,
};

/** 教会旋法を含む音階 (主音からの半音)。短調は自然短音階。 */
export const MODE_INTERVALS: Record<string, readonly number[]> = {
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

export function modeIntervals(mode: string): readonly number[] {
  return MODE_INTERVALS[mode] ?? MODE_INTERVALS["major"] ?? [0, 2, 4, 5, 7, 9, 11];
}

/** 度数位置 (主音=0) の音高。綴りは音階の文字位置で決まる。 */
export function scaleDegreePitch(tonic: Pitch, mode: string, degree: number): Pitch {
  const intervals = modeIntervals(mode);
  const oct = Math.floor(degree / 7);
  const idx = ((degree % 7) + 7) % 7;
  return {
    step: tonic.step + degree,
    semi: tonic.semi + (intervals[idx] ?? 0) + oct * 12,
  };
}

export interface PushPad {
  /** 0..63。row 0 が最下段、col 0 が最左列。 */
  index: number;
  row: number;
  col: number;
  pitch: Pitch;
  /** 鳴らす周波数。格子配置では正確な比 (3/2)^a (5/4)^b のまま。 */
  freq: number;
  /** 主音からの正確な比 (格子以外は調律表の比)。 */
  ratio: number;
  name: string;
  degreeLabel: string;
  isTonic: boolean;
  inScale: boolean;
  isOrigin: boolean;
  /** ピアノ音域 (A0–C8) と DSL のオクターブ表記範囲の外。 */
  disabled: boolean;
  /**
   * 調律表の比とのずれがコンマ指数で表せない (残差が大きい) 格子点。
   * 警告色で示し、入力時は最も近いコンマ指数で保持する。
   */
  warning: boolean;
  /** 表せないずれの残差 (セント)。warning のときだけ意味を持つ。 */
  residualCents: number;
}

const PIANO_LOW = 21; // A0
const PIANO_HIGH = 108; // C8
/** 格子配置の原点位置。五度・長三度の両方向へ探索できるよう中央寄りに置く。 */
export const LATTICE_ORIGIN = { col: 3, row: 3 } as const;
/** コンマ指数で表せたとみなす残差の上限 (セント)。 */
export const COMMA_RESIDUAL_TOLERANCE_CENTS = 3;

function prettyPitchName(p: Pitch): string {
  const alter = pitchAlter(p);
  const letter = "CDEFGAB"[((p.step % 7) + 7) % 7] ?? "C";
  const oct = Math.floor(p.step / 7);
  const acc =
    alter > 0 ? "♯".repeat(alter) : alter < 0 ? "♭".repeat(-alter) : "";
  const comma = p.comma ?? 0;
  const commaLabel =
    comma > 0 ? `+${comma}c` : comma < 0 ? `${comma}c` : "";
  return `${letter}${acc}${oct}${commaLabel}`;
}

function degreeLabelFor(p: Pitch, tonic: Pitch, mode: string): string {
  const intervals = modeIntervals(mode);
  const dstep = (((p.step - tonic.step) % 7) + 7) % 7;
  const dsemi = (((p.semi - tonic.semi) % 12) + 12) % 12;
  const diff = dsemi - (intervals[dstep] ?? 0);
  // オクターブ跨ぎの綴り (例: 主音の半音下) は差を -6..+6 に寄せる
  const wrapped = diff > 6 ? diff - 12 : diff < -6 ? diff + 12 : diff;
  const acc =
    wrapped > 0 ? "♯".repeat(wrapped) : wrapped < 0 ? "♭".repeat(-wrapped) : "";
  return `${acc}${dstep + 1}`;
}

function isInScale(p: Pitch, tonic: Pitch, mode: string): boolean {
  const intervals = modeIntervals(mode);
  const dstep = (((p.step - tonic.step) % 7) + 7) % 7;
  const dsemi = (((p.semi - tonic.semi) % 12) + 12) % 12;
  return dsemi === (intervals[dstep] ?? -1);
}

function padDisabled(p: Pitch): boolean {
  const oct = Math.floor(p.step / 7);
  return p.semi < PIANO_LOW || p.semi > PIANO_HIGH || oct < 0 || oct > 8;
}

/**
 * 半音階配置の綴り決定。調律表に比がある綴りを優先し (設計10)、
 * 次に音階内の綴り、調号に合う綴り、変化記号の少ない綴りの順。
 */
export function spellChromatic(
  semi: number,
  tonic: Pitch,
  mode: string,
  tuning: string,
): Pitch {
  const keyAlters = keySignatureAlters(tonic, mode);
  const preferFlat = [...keyAlters.values()].some((a) => a < 0);
  let best: Pitch | null = null;
  let bestScore = Number.POSITIVE_INFINITY;
  for (let step = 0; step <= 8 * 7 + 6; step++) {
    const alter = semi - naturalSemi(step);
    if (Math.abs(alter) > 2) continue;
    const candidate: Pitch = { step, semi };
    const letter = ((step % 7) + 7) % 7;
    let score = Math.abs(alter) * 10;
    if (!tuningHasSpelling(candidate, tonic, tuning)) score += 100;
    if (!isInScale(candidate, tonic, mode)) score += 40;
    if ((keyAlters.get(letter) ?? 0) !== alter) score += 5;
    if (alter !== 0 && (preferFlat ? alter > 0 : alter < 0)) score += 2;
    if (score < bestScore) {
      bestScore = score;
      best = candidate;
    }
  }
  return best ?? { step: 28, semi };
}

export interface PushGridOptions {
  layout: PushLayout;
  tonic: Pitch;
  mode: string;
  tuning: string;
  /** 原点のオクターブ移動 (-3..+3)。 */
  octaveShift: number;
}

/**
 * 8×8 パッド配置。index は row*8+col (row 0 = 最下段)。
 * - scale: 右へ音階の次、上へ完全四度 (度数+3)。原点は左下。
 * - chromatic: 右へ半音、上へ四度 (半音+5)。原点は左下。
 * - lattice: 右へ五度 3/2、上へ長三度 5/4。原点は (3,3)。
 */
export function buildPushGrid(opts: PushGridOptions): PushPad[] {
  if (opts.layout === "drums") return []; // ドラム配置は buildDrumGrid
  const { layout, tonic, mode, tuning, octaveShift } = opts;
  const origin: Pitch = {
    step: tonic.step + octaveShift * 7,
    semi: tonic.semi + octaveShift * 12,
  };
  const pads: PushPad[] = [];
  for (let row = 0; row < 8; row++) {
    for (let col = 0; col < 8; col++) {
      let pitch: Pitch;
      let ratio: number;
      let freq: number;
      let warning = false;
      let residualCents = 0;
      let isOrigin = false;
      if (layout === "scale") {
        pitch = scaleDegreePitch(origin, mode, col + row * 3);
        ratio = ratioFor(pitch, tonic, tuning);
        freq = freqFor(pitch, tonic, tuning);
        isOrigin = row === 0 && col === 0;
      } else if (layout === "chromatic") {
        const semi = origin.semi + col + row * 5;
        pitch = spellChromatic(semi, tonic, mode, tuning);
        ratio = ratioFor(pitch, tonic, tuning);
        freq = freqFor(pitch, tonic, tuning);
        isOrigin = row === 0 && col === 0;
      } else {
        const a = col - LATTICE_ORIGIN.col; // 五度の指数
        const b = row - LATTICE_ORIGIN.row; // 長三度の指数
        const spelled: Pitch = {
          step: origin.step + a * 4 + b * 2,
          semi: origin.semi + a * 7 + b * 4,
        };
        ratio = Math.pow(3 / 2, a) * Math.pow(5 / 4, b) * Math.pow(2, octaveShift);
        const tonicFreq = 440 * Math.pow(2, (tonic.semi - 69) / 12);
        freq = tonicFreq * ratio;
        // 調律表の比とのずれをコンマ指数で表す。表せなければ警告。
        const tableRatio = ratioFor(spelled, tonic, tuning);
        const deviation = ratio / tableRatio;
        const comma = Math.round(
          Math.log(deviation) / Math.log(SYNTONIC_COMMA),
        );
        residualCents = centsOf(deviation / Math.pow(SYNTONIC_COMMA, comma));
        warning =
          !tuningHasSpelling(spelled, tonic, tuning) ||
          Math.abs(residualCents) > COMMA_RESIDUAL_TOLERANCE_CENTS;
        pitch = comma === 0 ? spelled : { ...spelled, comma };
        isOrigin = col === LATTICE_ORIGIN.col && row === LATTICE_ORIGIN.row;
      }
      pads.push({
        index: row * 8 + col,
        row,
        col,
        pitch,
        freq,
        ratio,
        name: prettyPitchName(pitch),
        degreeLabel: degreeLabelFor(pitch, tonic, mode),
        isTonic:
          (((pitch.step - tonic.step) % 7) + 7) % 7 === 0 &&
          (((pitch.semi - tonic.semi) % 12) + 12) % 12 === 0,
        inScale: isInScale(pitch, tonic, mode),
        isOrigin,
        disabled: padDisabled(pitch),
        warning,
        residualCents,
      });
    }
  }
  return pads;
}

export function originLabel(opts: PushGridOptions): string {
  const origin: Pitch = {
    step: opts.tonic.step + opts.octaveShift * 7,
    semi: opts.tonic.semi + opts.octaveShift * 12,
  };
  return pitchName(origin);
}

// ------------------------------------------------------------ ドラム配置
// 楽器表56件が8×8に収まるので全面配置にする (最上段は空き)。
// 下段ほどキットの中心: キック・スネア・ハイハット・タム・
// シンバルを手の届く位置に置き、管弦楽打楽器を上段へ。

export const DRUM_PAD_ORDER: readonly (string | null)[] = [
  // row 0 (最下段)
  "kick", "snare", "side-stick", "clap",
  "hihat-closed", "hihat-pedal", "hihat-open", "crash",
  // row 1
  "tom-floor-low", "tom-floor-high", "tom-low", "tom-mid-low",
  "tom-mid-high", "tom-high", "ride", "ride-bell",
  // row 2
  "china", "splash", "crash-2", "ride-2",
  "tambourine", "cowbell", "vibraslap", "triangle",
  // row 3
  "bongo-high", "bongo-low", "conga-mute", "conga-open",
  "conga-low", "timbale-high", "timbale-low", "agogo-high",
  // row 4
  "agogo-low", "cabasa", "maracas", "claves",
  "woodblock-high", "woodblock-low", "cuica-mute", "cuica-open",
  // row 5
  "guiro-short", "guiro-long", "whistle-short", "whistle-long",
  "triangle-open", "bass-drum", "snare-drum", "cymbal",
  // row 6
  "suspended-cymbal", "tamtam", "gong", "temple-block",
  "castanets", "whip", "anvil", "brake-drum",
  // row 7 (空き)
  null, null, null, null, null, null, null, null,
];

export interface DrumPad {
  index: number;
  row: number;
  col: number;
  /** 楽器の本名。空きパッドは null。 */
  instrument: string | null;
  short: string;
  /** GMドラムマップ番号。対応なしは null。 */
  gm: number | null;
  disabled: boolean;
}

export function buildDrumGrid(): DrumPad[] {
  return DRUM_PAD_ORDER.map((instrument, index) => {
    const entry = instrument ? percussionEntry(instrument) : null;
    return {
      index,
      row: Math.floor(index / 8),
      col: index % 8,
      instrument,
      short: entry?.short ?? "",
      gm: entry?.gm ?? null,
      disabled: instrument === null,
    };
  });
}

/** 同時打ちの重複除去と譜面位置順の整列。 */
export function normalizePercussion(
  instruments: string[],
): PercussionHead[] {
  const seen = new Set<string>();
  const heads: PercussionHead[] = [];
  for (const instrument of instruments) {
    if (seen.has(instrument)) continue;
    seen.add(instrument);
    heads.push({ instrument });
  }
  return heads.sort(
    (a, b) =>
      (percussionEntry(a.instrument)?.position ?? 35) -
        (percussionEntry(b.instrument)?.position ?? 35) ||
      a.instrument.localeCompare(b.instrument),
  );
}

// ------------------------------------------------------------ 声部への追記

export interface VoiceRef {
  staffIndex: number;
  voiceIndex: number;
}

export function listVoices(
  score: Score,
): { ref: VoiceRef; label: string; voice: Voice }[] {
  const out: { ref: VoiceRef; label: string; voice: Voice }[] = [];
  score.staves.forEach((staff, si) => {
    staff.voices.forEach((voice, vi) => {
      const clef =
        staff.clef === "treble"
          ? "ト音"
          : staff.clef === "bass"
            ? "ヘ音"
            : staff.clef === "percussion"
              ? "打楽器"
              : "打楽器1線";
      out.push({
        ref: { staffIndex: si, voiceIndex: vi },
        label: `第${si + 1}段 (${clef}) 第${vi + 1}声部`,
        voice,
      });
    });
  });
  return out;
}

export function getVoice(score: Score, ref: VoiceRef): Voice | null {
  return score.staves[ref.staffIndex]?.voices[ref.voiceIndex] ?? null;
}

export interface NextPosition {
  bar: number;
  /** 小節内の拍位置 (0始まり)。表示は +1 する。 */
  beatInBar: number;
  startBeat: number;
}

/**
 * 声部の末尾位置。最後の音符の小節・拍から導くので、弱起や
 * 小節線で閉じた不完全小節の後でも次の小節から続く。
 */
export function nextPosition(score: Score, ref: VoiceRef): NextPosition {
  const barBeats = barBeatsOf(score);
  const voice = getVoice(score, ref);
  const notes = voice?.notes ?? [];
  const last = notes[notes.length - 1];
  if (!last) return { bar: 1, beatInBar: 0, startBeat: 0 };
  const endBeatInBar = last.beatInBar + last.beats;
  const startBeat = last.startBeat + last.beats;
  if (endBeatInBar >= barBeats - 1e-9) {
    const extraBars = Math.floor((endBeatInBar + 1e-9) / barBeats);
    return {
      bar: last.bar + extraBars,
      beatInBar: endBeatInBar - extraBars * barBeats,
      startBeat,
    };
  }
  return { bar: last.bar, beatInBar: endBeatInBar, startBeat };
}

export function cloneScore(score: Score): Score {
  return {
    ...score,
    tonic: { ...score.tonic },
    time: [score.time[0], score.time[1]],
    staves: score.staves.map((staff) => ({
      clef: staff.clef,
      voices: staff.voices.map((voice) => ({
        notes: voice.notes.map((n) => ({
          ...n,
          pitches: n.pitches.map((p) => ({ ...p })),
          ...(n.percussion
            ? { percussion: n.percussion.map((h) => ({ ...h })) }
            : {}),
          marks: [...n.marks],
        })),
      })),
    })),
  };
}

export interface AppendItem {
  /** 空なら休符 (percussion も空のとき)。 */
  pitches: Pitch[];
  /** 打楽器の本名の並び。同時打ちは複数。 */
  percussion?: string[];
  beats: number;
  marks?: string[];
  /** 直前の音符とタイでつなぐ (同じ音高のときだけ有効)。 */
  tieFromPrevious?: boolean;
}

function samePitch(a: Pitch, b: Pitch): boolean {
  return a.step === b.step && a.semi === b.semi && (a.comma ?? 0) === (b.comma ?? 0);
}

function samePitchSet(a: Pitch[], b: Pitch[]): boolean {
  if (a.length !== b.length) return false;
  const sorted = (ps: Pitch[]) =>
    [...ps].sort((x, y) => x.semi - y.semi || x.step - y.step);
  const sa = sorted(a);
  const sb = sorted(b);
  return sa.every((p, i) => {
    const q = sb[i];
    return q !== undefined && samePitch(p, q);
  });
}

/** 和音の重複除去と音高順整列 (設計5)。 */
export function normalizeChord(pitches: Pitch[]): Pitch[] {
  const seen = new Set<string>();
  const out: Pitch[] = [];
  for (const p of pitches) {
    const key = `${p.step}:${p.semi}:${p.comma ?? 0}`;
    if (seen.has(key)) continue;
    seen.add(key);
    out.push({ ...p });
  }
  return out.sort((a, b) => a.semi - b.semi || a.step - b.step);
}

/**
 * 声部の末尾へ1項目を追記した新しい Score を返す (入力は変更しない)。
 * 小節をまたぐ音価は小節ごとに分割し、タイでつなぐ (設計8)。
 * 休符の分割にはタイを付けない。
 */
export function appendToVoice(
  score: Score,
  ref: VoiceRef,
  item: AppendItem,
): Score {
  const next = cloneScore(score);
  const voice = getVoice(next, ref);
  if (!voice || item.beats <= 0) return next;
  const barBeats = barBeatsOf(next);
  const pitches = normalizeChord(item.pitches);
  const percussion = normalizePercussion(item.percussion ?? []);
  const rest = pitches.length === 0 && percussion.length === 0;
  let pos = nextPosition(next, ref);

  const previous = voice.notes[voice.notes.length - 1];
  const tieIn =
    !rest &&
    item.tieFromPrevious === true &&
    previous !== undefined &&
    previous.pitches.length > 0 &&
    samePitchSet(previous.pitches, pitches);
  if (tieIn && previous && !previous.marks.includes("tie-start"))
    previous.marks.push("tie-start");

  let remaining = item.beats;
  let first = true;
  while (remaining > 1e-9) {
    const room = barBeats - pos.beatInBar;
    const segment = Math.min(remaining, room > 1e-9 ? room : barBeats);
    const marks: string[] = [];
    if (first) {
      marks.push(...(item.marks ?? []));
      if (tieIn) marks.push("tie-end");
    } else if (!rest) {
      marks.push("tie-end");
    }
    const isLastSegment = remaining - segment <= 1e-9;
    if (!rest && !isLastSegment) marks.push("tie-start");
    const note: NoteEv = {
      pitches: pitches.map((p) => ({ ...p })),
      ...(percussion.length > 0
        ? { percussion: percussion.map((h) => ({ ...h })) }
        : {}),
      rest,
      spacer: false,
      beats: segment,
      durTok: beatsToDurTok(segment),
      marks,
      bar: pos.bar,
      beatInBar: pos.beatInBar,
      startBeat: pos.startBeat,
    };
    voice.notes.push(note);
    remaining -= segment;
    pos = {
      bar: pos.beatInBar + segment >= barBeats - 1e-9 ? pos.bar + 1 : pos.bar,
      beatInBar:
        pos.beatInBar + segment >= barBeats - 1e-9
          ? 0
          : pos.beatInBar + segment,
      startBeat: pos.startBeat + segment,
    };
    first = false;
  }
  return next;
}

export function appendSequence(
  score: Score,
  ref: VoiceRef,
  items: AppendItem[],
): Score {
  let current = score;
  for (const item of items) current = appendToVoice(current, ref, item);
  return current;
}

/**
 * 空の打楽器段 (5線または1線) を末尾へ足した新しい Score。
 * Push ドラム配置の入力先を作るためのもの。
 */
export function addPercussionStaff(
  score: Score,
  clef: "percussion" | "percussion-1",
): Score {
  const next = cloneScore(score);
  next.staves.push({ clef, voices: [{ notes: [] }] });
  return next;
}

/** 声部で最後に現れた強弱 mark。なければ null。 */
export function lastDynamic(score: Score, ref: VoiceRef): string | null {
  const voice = getVoice(score, ref);
  if (!voice) return null;
  for (let i = voice.notes.length - 1; i >= 0; i--) {
    const note = voice.notes[i];
    if (!note) continue;
    for (let j = note.marks.length - 1; j >= 0; j--) {
      const mark = note.marks[j];
      if (mark && (PUSH_DYNAMICS as readonly string[]).includes(mark))
        return mark;
      if (mark === "piano") return "p";
      if (mark === "forte") return "f";
    }
  }
  return null;
}

/**
 * 強弱は持続方式 (設計1): 現在の強弱が声部の直前の強弱と違うときだけ
 * mark を付ける。accent はその音だけに付ける。
 */
export function dynamicMarks(
  score: Score,
  ref: VoiceRef,
  dynamic: string,
  accent: boolean,
): string[] {
  const marks: string[] = [];
  if (lastDynamic(score, ref) !== dynamic) marks.push(dynamic);
  if (accent) marks.push("accent");
  return marks;
}

// ------------------------------------------------------------ クオンタイズ

export interface RecordedEvent {
  pitches: Pitch[];
  percussion?: string[];
  /** 録音開始 (カウントイン後) からの拍位置。 */
  beat: number;
  dynamic: string;
  accent: boolean;
}

/**
 * リアルタイム録音のクオンタイズ (設計3)。
 * 発音位置を格子へ丸め、同じ位置の音は和音に併合し、
 * 音価は次の発音までの間隔、空白は休符で埋める。
 * 最後の音は stopBeat まで伸ばす (最低1格子)。
 */
export function quantizeEvents(
  events: RecordedEvent[],
  gridBeats: number,
  stopBeat: number,
  initialDynamic: string | null = null,
): AppendItem[] {
  if (events.length === 0 || gridBeats <= 0) return [];
  const snapped = events
    .map((e) => ({
      ...e,
      at: Math.max(0, Math.round(e.beat / gridBeats) * gridBeats),
    }))
    .sort((a, b) => a.at - b.at);
  const groups: {
    at: number;
    pitches: Pitch[];
    percussion: string[];
    dynamic: string;
    accent: boolean;
  }[] = [];
  for (const e of snapped) {
    const last = groups[groups.length - 1];
    if (last && Math.abs(last.at - e.at) < 1e-9) {
      last.pitches = normalizeChord([...last.pitches, ...e.pitches]);
      last.percussion = [
        ...new Set([...last.percussion, ...(e.percussion ?? [])]),
      ];
      last.accent = last.accent || e.accent;
    } else {
      groups.push({
        at: e.at,
        pitches: normalizeChord(e.pitches),
        percussion: [...new Set(e.percussion ?? [])],
        dynamic: e.dynamic,
        accent: e.accent,
      });
    }
  }
  const endAt = Math.max(
    Math.round(stopBeat / gridBeats) * gridBeats,
    (groups[groups.length - 1]?.at ?? 0) + gridBeats,
  );
  const items: AppendItem[] = [];
  let cursor = 0;
  let prevDynamic: string | null = initialDynamic;
  groups.forEach((group, i) => {
    if (group.at > cursor + 1e-9)
      items.push({ pitches: [], beats: group.at - cursor });
    const nextAt = groups[i + 1]?.at ?? endAt;
    const marks: string[] = [];
    if (prevDynamic !== group.dynamic) marks.push(group.dynamic);
    if (group.accent) marks.push("accent");
    prevDynamic = group.dynamic;
    items.push({
      pitches: group.pitches,
      ...(group.percussion.length > 0
        ? { percussion: group.percussion }
        : {}),
      beats: Math.max(gridBeats, nextAt - group.at),
      marks,
    });
    cursor = group.at + Math.max(gridBeats, nextAt - group.at);
  });
  return items;
}

/** 音価選択 (基本音価 + 付点トグル) から拍数と表示名を作る。 */
export const PUSH_DURATIONS: { tok: "w" | "h" | "q" | "e" | "s"; label: string; beats: number }[] = [
  { tok: "w", label: "全", beats: 4 },
  { tok: "h", label: "二分", beats: 2 },
  { tok: "q", label: "四分", beats: 1 },
  { tok: "e", label: "八分", beats: 0.5 },
  { tok: "s", label: "十六分", beats: 0.25 },
];

export function durationBeats(tok: string, dotted: boolean): number {
  const base = PUSH_DURATIONS.find((d) => d.tok === tok)?.beats ?? 1;
  return dotted ? base * 1.5 : base;
}
