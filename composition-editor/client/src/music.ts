// Factor 音楽体系 (factor-music-words) の cmn 記法部分集合エンジン。
// DSL テキストが正本で、ここでは解釈・検証・和声/調律チェック・
// 動機展開・フレーズ生成・LilyPond 出力を行う。調律表・純正音程・
// 展開の罰点係数・和声 finding の分類などの共有データは手写しせず、
// Factor 本体から生成した generated/musicData.ts を読む
// (tools/sync-space-data.py。再生成とドリフト検査はそちら)。
import {
  DEVELOP_PENALTY,
  DURATION_BEATS,
  EXACT_PATTERNS,
  HARMONY_FINDING_SEVERITIES,
  JUST_RATIOS,
  LETTER_NAMES,
  NATURAL_SEMI,
  PERCUSSION_INSTRUMENTS,
  SYNTONIC_COMMA,
  TUNING_TABLES,
  type PercussionInstrumentData,
} from "./generated/musicData";

export type { PercussionInstrumentData };

export interface Pitch {
  step: number; // diatonic index, C4 = 28
  semi: number; // chromatic, C4 = 60
  /**
   * 調律表の比に対するシントニックコンマ (81/80) の指数。
   * DSL の comma-up / comma-down に対応し、省略時は 0。
   * 綴り (step/semi) は変えず、鳴る比だけをコンマ分ずらす。
   */
  comma?: number;
}

/**
 * 無音高打楽器の頭部 (本体の percussion-head に対応)。
 * instrument は楽器表の本名 (kick 等)、position は譜面位置の
 * 上書き (五線の段、C4 = 28。省略時は楽器表の既定位置)。
 * ハイハットの開閉は別楽器 (hihat-closed / hihat-open /
 * hihat-pedal)。有音高打楽器 (ティンパニ) は通常の音高に
 * instrument:timpani mark を付けて表す。
 */
export interface PercussionHead {
  instrument: string;
  position?: number;
  marks?: string[];
}

export interface NoteEv {
  pitches: Pitch[];
  /** 打楽器の頭部。同時打ちは複数。音高との混在も可。 */
  percussion?: PercussionHead[];
  rest: boolean;
  spacer: boolean;
  beats: number;
  durTok: string;
  marks: string[];
  bar: number; // 1-based
  beatInBar: number;
  startBeat: number;
}

export interface Voice {
  notes: NoteEv[];
}

export type StaffClef = "treble" | "bass" | "percussion" | "percussion-1";

export interface Staff {
  clef: StaffClef;
  voices: Voice[];
}

export interface Score {
  title: string;
  tonic: Pitch;
  mode: string;
  tuning: string;
  time: [number, number];
  tempo: number;
  staves: Staff[];
}

export interface DslError {
  message: string;
  token: string;
}

const LETTERS = LETTER_NAMES;

export function naturalSemi(step: number): number {
  const oct = Math.floor(step / 7);
  const idx = ((step % 7) + 7) % 7;
  return oct * 12 + (NATURAL_SEMI[idx] ?? 0) + 12;
}

export function pitchAlter(p: Pitch): number {
  return p.semi - naturalSemi(p.step);
}

export function pitchName(p: Pitch): string {
  const idx = ((p.step % 7) + 7) % 7;
  const oct = Math.floor(p.step / 7);
  const alter = pitchAlter(p);
  const letter = LETTERS[idx] ?? "c";
  let suffix = "";
  if (alter === 1) suffix = "is";
  else if (alter === 2) suffix = "isis";
  else if (alter === -1) suffix = letter === "e" || letter === "a" ? "es" : "es";
  else if (alter === -2) suffix = "eses";
  else if (alter > 2) suffix = "is".repeat(alter);
  else if (alter < -2) suffix = "es".repeat(-alter);
  return `${letter}${suffix}${oct}`;
}

const PITCH_RE = /^([a-g])(isis|eses|is|es)?([0-8])$/;

export function parsePitchToken(tok: string): Pitch | null {
  const m = PITCH_RE.exec(tok);
  if (!m) return null;
  const letter = m[1] ?? "c";
  const acc = m[2] ?? "";
  const oct = Number(m[3] ?? "4");
  const step = oct * 7 + LETTERS.indexOf(letter);
  const alter =
    acc === "is" ? 1 : acc === "isis" ? 2 : acc === "es" ? -1 : acc === "eses" ? -2 : 0;
  return { step, semi: naturalSemi(step) + alter };
}

// ------------------------------------------------------------- percussion
// 楽器表は本体 (music.notation.model の percussion-instruments) が
// 正本で、generated/musicData.ts 経由で同期する。著述は本名
// (kick) と短縮語 (bd) の両方を受け付け、emit は本名で統一する。

export const PERCUSSION_TABLE: readonly PercussionInstrumentData[] =
  PERCUSSION_INSTRUMENTS;

const PERCUSSION_BY_NAME = new Map(
  PERCUSSION_INSTRUMENTS.map((e) => [e.name, e]),
);
const PERCUSSION_BY_SHORT = new Map(
  PERCUSSION_INSTRUMENTS.map((e) => [e.short, e.name]),
);

/** 楽器語 (本名・短縮語) を本名へ。楽器でなければ null。 */
export function percussionInstrument(word: string): string | null {
  if (PERCUSSION_BY_NAME.has(word)) return word;
  return PERCUSSION_BY_SHORT.get(word) ?? null;
}

export function percussionEntry(
  name: string,
): PercussionInstrumentData | null {
  return PERCUSSION_BY_NAME.get(name) ?? null;
}

/** 頭部の譜面位置: 上書きがあればそれ、なければ楽器表の既定。 */
export function percussionPosition(head: PercussionHead): number {
  return head.position ?? percussionEntry(head.instrument)?.position ?? 35;
}

export function percussionNotehead(head: PercussionHead): string {
  return percussionEntry(head.instrument)?.notehead ?? "normal";
}

/** 音符が打楽器を含むか。 */
export function noteHasPercussion(n: NoteEv): boolean {
  return (n.percussion?.length ?? 0) > 0;
}

export const DUR_BEATS: Record<string, number> = DURATION_BEATS;

export function durBeats(tok: string): number | null {
  // 基本音価 w/h/q/e/s + 付点。ABC記譜法の連符・分数音価を取り込むため
  // q*2/3 のような分数倍率も受け付ける (四分音符を基準に beats を表す)。
  const m = /^([whqes])(\.*)(?:\*(\d+)\/(\d+))?$/.exec(tok);
  if (!m) return null;
  const base = DUR_BEATS[m[1] ?? "q"] ?? 1;
  const dots = (m[2] ?? "").length;
  let v = base;
  let add = base / 2;
  for (let i = 0; i < dots; i++) {
    v += add;
    add /= 2;
  }
  if (m[3] !== undefined && m[4] !== undefined) {
    const den = Number(m[4]);
    if (den === 0) return null;
    v *= Number(m[3]) / den;
  }
  return v;
}

// beats を既約分数 [分子, 分母] にする (連符など分数音価の保存・出力用)。
export function beatsToFraction(beats: number): [number, number] {
  let bestNum = Math.round(beats);
  let bestDen = 1;
  let bestErr = Math.abs(beats - bestNum);
  for (let den = 1; den <= 96; den++) {
    const num = Math.round(beats * den);
    const err = Math.abs(beats - num / den);
    if (err < bestErr - 1e-12) {
      bestErr = err;
      bestNum = num;
      bestDen = den;
      if (err < 1e-9) break;
    }
  }
  const gcd = (a: number, b: number): number => (b === 0 ? a : gcd(b, a % b));
  const g = gcd(Math.abs(bestNum), bestDen) || 1;
  return [bestNum / g, bestDen / g];
}

export function beatsToDurTok(beats: number): string {
  const table: [number, string][] = [
    [6, "w."],
    [4, "w"],
    [3, "h."],
    [2, "h"],
    [1.5, "q."],
    [1, "q"],
    [0.75, "e."],
    [0.5, "e"],
    [0.375, "s."],
    [0.25, "s"],
  ];
  for (const [b, t] of table) if (Math.abs(beats - b) < 1e-9) return t;
  const [num, den] = beatsToFraction(beats);
  return den === 1 ? `q*${num}/1` : `q*${num}/${den}`;
}

// ---------------------------------------------------------------- tuning

type TuningTable = Map<string, number>;

// 表示順は Space 側の選択 (既定の septimal を先頭に)。表そのものは
// 生成データが正本で、新しい表が本体に増えたら末尾に付く。
const TUNING_DISPLAY_ORDER = ["septimal", "triadic", "fifth-chain", "meantone", "equal"];
export const TUNING_NAMES: readonly string[] = [
  ...TUNING_DISPLAY_ORDER.filter((name) => name in TUNING_TABLES),
  ...Object.keys(TUNING_TABLES).filter(
    (name) => !TUNING_DISPLAY_ORDER.includes(name),
  ),
];

const TUNINGS: Record<string, TuningTable> = Object.fromEntries(
  Object.entries(TUNING_TABLES).map(([name, table]) => [
    name,
    new Map(Object.entries(table)),
  ]),
);

export function ratioFor(p: Pitch, tonic: Pitch, tuning: string): number {
  const commaFactor = Math.pow(SYNTONIC_COMMA, p.comma ?? 0);
  const table = TUNINGS[tuning] ?? TUNINGS["septimal"];
  if (!table) return Math.pow(2, (p.semi - tonic.semi) / 12) * commaFactor;
  const dstep = (((p.step - tonic.step) % 7) + 7) % 7;
  const dsemi = p.semi - tonic.semi;
  const dsemiMod = ((dsemi % 12) + 12) % 12;
  const base = table.get(`${dstep},${dsemiMod}`);
  if (base === undefined) return Math.pow(2, dsemi / 12) * commaFactor;
  return base * Math.pow(2, (dsemi - dsemiMod) / 12) * commaFactor;
}

/** 調律表にその綴りの比があるか (格子配置の警告判定などに使う)。 */
export function tuningHasSpelling(p: Pitch, tonic: Pitch, tuning: string): boolean {
  const table = TUNINGS[tuning] ?? TUNINGS["septimal"];
  if (!table) return false;
  const dstep = (((p.step - tonic.step) % 7) + 7) % 7;
  const dsemiMod = (((p.semi - tonic.semi) % 12) + 12) % 12;
  return table.has(`${dstep},${dsemiMod}`);
}

export function freqFor(p: Pitch, tonic: Pitch, tuning: string): number {
  const tonicFreq = 440 * Math.pow(2, (tonic.semi - 69) / 12);
  return tonicFreq * ratioFor(p, tonic, tuning);
}

export function centsOf(ratio: number): number {
  return 1200 * Math.log2(ratio);
}

// ---------------------------------------------------------------- parser

type Node = string | { str: string } | Node[];

function tokenize(src: string): { nodes: Node[]; error: string | null } {
  const tokens: string[] = [];
  let i = 0;
  while (i < src.length) {
    const c = src[i] ?? "";
    if (c === "!") {
      // Factor line comment (only when ! starts a token)
      const prev = i === 0 ? " " : (src[i - 1] ?? " ");
      if (/\s/.test(prev)) {
        while (i < src.length && src[i] !== "\n") i++;
        continue;
      }
    }
    if (/\s/.test(c)) {
      i++;
      continue;
    }
    if (c === '"') {
      let j = i + 1;
      let s = "";
      while (j < src.length && src[j] !== '"') {
        s += src[j];
        j++;
      }
      if (j >= src.length) return { nodes: [], error: "文字列が閉じていません" };
      tokens.push(`"${s}"`);
      i = j + 1;
      continue;
    }
    if ("[]{}(),;".includes(c)) {
      tokens.push(c);
      i++;
      continue;
    }
    let j = i;
    while (j < src.length && !/[\s\[\]{}(),;"]/.test(src[j] ?? "")) j++;
    tokens.push(src.slice(i, j));
    i = j;
  }
  // build tree
  let pos = 0;
  function parseSeq(closers: string[]): { nodes: Node[]; closed: boolean } {
    const out: Node[] = [];
    while (pos < tokens.length) {
      const t = tokens[pos] ?? "";
      if (closers.includes(t)) {
        pos++;
        return { nodes: out, closed: true };
      }
      if (t === "[" || t === "{") {
        pos++;
        const inner = parseSeq([t === "[" ? "]" : "}"]);
        if (!inner.closed)
          return { nodes: out, closed: false };
        out.push(inner.nodes);
        continue;
      }
      if (t.startsWith('"')) out.push({ str: t.slice(1, -1) });
      else out.push(t);
      pos++;
    }
    return { nodes: out, closed: closers.length === 0 };
  }
  const { nodes, closed } = parseSeq([]);
  if (!closed) return { nodes: [], error: "括弧が閉じていません" };
  return { nodes, error: null };
}

interface Ctx {
  tonic: Pitch;
  tuning: string;
  errors: DslError[];
  defs: Map<string, Node[]>;
}

type Value =
  | { kind: "pitch"; pitch: Pitch }
  | { kind: "number"; value: number }
  | { kind: "string"; value: string }
  | { kind: "array"; items: Value[] }
  | { kind: "voice"; voice: Voice }
  | { kind: "staff"; staff: Staff }
  | { kind: "score"; score: Score }
  | { kind: "tuning"; name: string }
  | { kind: "candidates"; items: DevelopCandidate[] }
  | { kind: "candidate"; item: DevelopCandidate };

const MARKS = new Set([
  "pp", "p", "piano", "mp", "mf", "f", "forte", "ff", "sfz",
  "slur-start", "slur-end", "cresc-start", "cresc-end",
  "dim-start", "dim-end", "pedal-start", "pedal-end",
  "fermata", "prall", "turn", "mordent", "trill",
  "ritardando", "ritardando-end", "accel", "accel-end",
  "tie-start", "tie-end", "staccato", "accent", "tenuto",
  "arpeggio", "glissando", "repeat-start", "repeat-end",
  // 打楽器奏法 (DSL語は drum-roll / flam / drag、mark名は本体と同じ)
  "roll", "flam", "drag",
]);

function parseVoiceItems(items: Node[], ctx: Ctx): Voice {
  const notes: NoteEv[] = [];
  let bar = 1;
  let barStart = 0;
  let cursor = 0;
  let lastDur = "q";
  // split by commas at top level
  const groups: Node[][] = [[]];
  for (const n of items) {
    if (n === ",") groups.push([]);
    else groups[groups.length - 1]?.push(n);
  }
  for (const group of groups) {
    if (group.length === 0) continue;
    const pitches: Pitch[] = [];
    const percussion: PercussionHead[] = [];
    const marks: string[] = [];
    let durTok: string | null = null;
    let rest = false;
    let spacer = false;
    let isBarline = false;
    let i = 0;
    while (i < group.length) {
      const n = group[i];
      if (Array.isArray(n)) {
        // chord head list [ a2 , c3 comma-up , kick , snare 33 staff-position , ]
        for (let k = 0; k < n.length; k++) {
          const inner = n[k];
          if (typeof inner !== "string" || inner === ",") continue;
          if (inner === "comma-up" || inner === "comma-down") {
            const last = pitches[pitches.length - 1];
            if (last)
              last.comma = (last.comma ?? 0) + (inner === "comma-up" ? 1 : -1);
            else
              ctx.errors.push({
                message: `${inner} の前に音高が必要です`,
                token: inner,
              });
            continue;
          }
          if (
            /^-?\d+$/.test(inner) &&
            n[k + 1] === "staff-position"
          ) {
            const last = percussion[percussion.length - 1];
            if (last) last.position = Number(inner);
            else
              ctx.errors.push({
                message: "staff-position の前に打楽器が必要です",
                token: inner,
              });
            k++;
            continue;
          }
          const p = parsePitchToken(inner);
          if (p) {
            pitches.push(p);
            continue;
          }
          const inst = percussionInstrument(inner);
          if (inst) {
            percussion.push({ instrument: inst });
            continue;
          }
          ctx.errors.push({ message: `和音内の未知のトークン: ${inner}`, token: inner });
        }
        i++;
        continue;
      }
      if (typeof n === "object") {
        // string literal: expect rehearsal-mark next
        const next = group[i + 1];
        if (next === "rehearsal-mark") {
          marks.push(`rehearsal:${n.str}`);
          i += 2;
        } else {
          ctx.errors.push({ message: `文字列 "${n.str}" の使い方が不明です`, token: n.str });
          i++;
        }
        continue;
      }
      const tok = n as string;
      if (tok === "comma-up" || tok === "comma-down") {
        const last = pitches[pitches.length - 1];
        if (last) last.comma = (last.comma ?? 0) + (tok === "comma-up" ? 1 : -1);
        else ctx.errors.push({ message: `${tok} の前に音高が必要です`, token: tok });
        i++;
        continue;
      }
      const p = parsePitchToken(tok);
      if (p) {
        pitches.push(p);
        i++;
        continue;
      }
      const inst = percussionInstrument(tok);
      if (inst) {
        percussion.push({ instrument: inst });
        i++;
        continue;
      }
      if (tok === "drum-roll" || tok === "flam" || tok === "drag") {
        marks.push(tok === "drum-roll" ? "roll" : tok);
        i++;
        continue;
      }
      if (tok === "timpani") {
        marks.push("instrument:timpani");
        i++;
        continue;
      }
      if (durBeats(tok) !== null) {
        durTok = tok;
        i++;
        continue;
      }
      if (tok === "barline") {
        isBarline = true;
        i++;
        continue;
      }
      if (tok === "rest" || tok === "r") {
        rest = true;
        i++;
        continue;
      }
      if (tok === "spacer") {
        spacer = true;
        i++;
        continue;
      }
      if (tok === "cmn-raw" || tok === "chord") {
        i++;
        continue;
      }
      if (MARKS.has(tok) || /^volta:\d+$/.test(tok)) {
        marks.push(tok);
        i++;
        continue;
      }
      if (/^\d+\/\d+$/.test(tok) || /^-?\d+$/.test(tok)) {
        // staff-position: snare 33 staff-position (譜面位置の上書き)
        if (/^-?\d+$/.test(tok) && group[i + 1] === "staff-position") {
          const last = percussion[percussion.length - 1];
          if (last) last.position = Number(tok);
          else
            ctx.errors.push({
              message: "staff-position の前に打楽器が必要です",
              token: tok,
            });
          i += 2;
          continue;
        }
        // metronome: 1/4 56 metronome
        const n1 = group[i + 1];
        const n2 = group[i + 2];
        if (typeof n1 === "string" && /^\d+$/.test(n1) && n2 === "metronome") {
          marks.push(`tempo:${n1}`);
          i += 3;
          continue;
        }
        ctx.errors.push({ message: `数値 ${tok} の使い方が不明です`, token: tok });
        i++;
        continue;
      }
      ctx.errors.push({ message: `未知のトークン: ${tok}`, token: tok });
      i++;
    }
    if (
      isBarline &&
      pitches.length === 0 &&
      percussion.length === 0 &&
      !rest &&
      !spacer
    ) {
      bar++;
      barStart = cursor;
      continue;
    }
    if (pitches.length === 0 && percussion.length === 0 && !rest && !spacer) {
      if (marks.length > 0 && notes.length > 0) {
        const last = notes[notes.length - 1];
        if (last) last.marks.push(...marks);
      }
      continue;
    }
    const dt = durTok ?? lastDur;
    lastDur = dt;
    const beats = durBeats(dt) ?? 1;
    notes.push({
      pitches,
      ...(percussion.length > 0 ? { percussion } : {}),
      rest,
      spacer,
      beats,
      durTok: dt,
      marks,
      bar,
      beatInBar: cursor - barStart,
      startBeat: cursor,
    });
    cursor += beats;
    if (isBarline) {
      bar++;
      barStart = cursor;
    }
  }
  return { notes };
}

function emptyScore(ctx: Ctx): Score {
  return {
    title: "",
    tonic: ctx.tonic,
    mode: "major",
    tuning: ctx.tuning,
    time: [3, 4],
    tempo: 72,
    staves: [],
  };
}

const INTERVAL_WORDS: Record<string, [number, number]> = {
  "second-interval": [1, 2],
  "third-interval": [2, 4],
  "fourth-interval": [3, 5],
  "fifth-interval": [4, 7],
  "sixth-interval": [5, 9],
  "octave-interval": [7, 12],
};

function evalSeq(nodes: Node[], ctx: Ctx, stack: Value[]): void {
  let i = 0;
  const pop = (): Value | undefined => stack.pop();
  while (i < nodes.length) {
    const n = nodes[i];
    if (Array.isArray(n)) {
      // quotation: push as array of raw nodes wrapped lazily via voice/array words.
      // We push a marker array value holding evaluated items only when needed;
      // store raw nodes in a side channel through a special array of strings.
      stack.push({ kind: "array", items: [{ kind: "string", value: "\u0000quot" }, ...n.map(nodeToValue)] });
      i++;
      continue;
    }
    if (typeof n === "object") {
      stack.push({ kind: "string", value: n.str });
      i++;
      continue;
    }
    const tok = n as string;
    i++;
    if (tok === "," || tok === "(" || tok === ")") continue;
    if (tok === ":" || tok === "::") {
      // definition: name ( ... ) body ;
      const name = nodes[i];
      i++;
      // skip stack effect ( ... )
      if (nodes[i] === "(") {
        while (i < nodes.length && nodes[i] !== ")") i++;
        i++;
      }
      const body: Node[] = [];
      while (i < nodes.length && nodes[i] !== ";") {
        const b = nodes[i];
        if (b !== undefined) body.push(b);
        i++;
      }
      i++; // skip ;
      if (typeof name === "string") ctx.defs.set(name, body);
      continue;
    }
    if (tok === "<<") {
      ctx.errors.push({
        message: "外部ファイル読み込み << ... >> はこのエディタでは未対応です。DSL本文を貼り付けてください",
        token: "<<",
      });
      while (i < nodes.length && nodes[i] !== ">>") i++;
      i++;
      continue;
    }
    const pitch = parsePitchToken(tok);
    if (pitch) {
      stack.push({ kind: "pitch", pitch });
      continue;
    }
    if (tok === "comma-up" || tok === "comma-down") {
      const v = pop();
      if (v?.kind === "pitch") {
        stack.push({
          kind: "pitch",
          pitch: {
            ...v.pitch,
            comma: (v.pitch.comma ?? 0) + (tok === "comma-up" ? 1 : -1),
          },
        });
      } else {
        ctx.errors.push({ message: `${tok} の前に音高が必要です`, token: tok });
        if (v) stack.push(v);
      }
      continue;
    }
    if (/^-?\d+$/.test(tok)) {
      stack.push({ kind: "number", value: Number(tok) });
      continue;
    }
    if (/^\d+\/\d+$/.test(tok)) {
      const [a, b] = tok.split("/").map(Number);
      stack.push({ kind: "number", value: (a ?? 1) / (b ?? 1) });
      continue;
    }
    if (ctx.defs.has(tok)) {
      evalSeq(ctx.defs.get(tok) ?? [], ctx, stack);
      continue;
    }
    const arrayMatch = /^([1-9]\d*)array$/.exec(tok);
    if (arrayMatch) {
      const count = Number(arrayMatch[1]);
      const items = stack.splice(Math.max(0, stack.length - count), count);
      stack.push({ kind: "array", items });
      continue;
    }
    switch (tok) {
      case "voice": {
        const v = pop();
        const raw = quotNodes(v);
        if (raw) stack.push({ kind: "voice", voice: parseVoiceItems(raw, ctx) });
        else ctx.errors.push({ message: "voice の前に [ ... ] が必要です", token: tok });
        break;
      }
      case "1array": {
        const v = pop();
        if (v) stack.push({ kind: "array", items: [v] });
        break;
      }
      case "2array": {
        const b = pop();
        const a = pop();
        if (a && b) stack.push({ kind: "array", items: [a, b] });
        break;
      }
      case "treble-staff":
      case "bass-staff":
      case "percussion-staff":
      case "percussion-1-staff": {
        const v = pop();
        const voices: Voice[] = [];
        if (v && v.kind === "array")
          for (const it of v.items) if (it.kind === "voice") voices.push(it.voice);
        if (v && v.kind === "voice") voices.push(v.voice);
        const clef: StaffClef =
          tok === "treble-staff"
            ? "treble"
            : tok === "bass-staff"
              ? "bass"
              : tok === "percussion-staff"
                ? "percussion"
                : "percussion-1";
        stack.push({ kind: "staff", staff: { clef, voices } });
        break;
      }
      case "piano-staff": {
        // array of staves stays as array (group)
        break;
      }
      case "<score>": {
        const v = pop();
        const score = emptyScore(ctx);
        const collect = (val: Value | undefined) => {
          if (!val) return;
          if (val.kind === "staff") score.staves.push(val.staff);
          else if (val.kind === "array") val.items.forEach(collect);
          else if (val.kind === "voice")
            score.staves.push({ clef: "treble", voices: [val.voice] });
        };
        collect(v);
        stack.push({ kind: "score", score });
        break;
      }
      case ">>tonic": {
        const p = pop();
        const s = pop();
        if (s?.kind === "score" && p?.kind === "pitch") {
          s.score.tonic = p.pitch;
          stack.push(s);
        }
        break;
      }
      case ">>mode": {
        const m = pop();
        const s = pop();
        if (s?.kind === "score" && m?.kind === "string") {
          s.score.mode = m.value;
          stack.push(s);
        }
        break;
      }
      case ">>tuning-name": {
        const m = pop();
        const s = pop();
        if (s?.kind === "score" && m?.kind === "string") {
          s.score.tuning = m.value;
          stack.push(s);
        }
        break;
      }
      case ">>time": {
        const t = pop();
        const s = pop();
        if (s?.kind === "score") {
          const raw = quotNodes(t);
          if (raw && raw.length >= 2) {
            const num = Number(raw[0]);
            const den = Number(raw[1]);
            if (num > 0 && den > 0) s.score.time = [num, den];
          }
          stack.push(s);
        }
        break;
      }
      case "score-title": {
        const t = pop();
        const s = pop();
        if (s?.kind === "score" && t?.kind === "string") {
          s.score.title = t.value;
          stack.push(s);
        }
        break;
      }
      case "septimal-tuning":
      case "triadic-tuning":
      case "fifth-chain-tuning":
      case "meantone-tuning":
      case "equal-tuning":
        stack.push({ kind: "tuning", name: tok.replace("-tuning", "") });
        break;
      case "with-tonic": {
        const q = pop();
        const p = pop();
        const raw = quotNodes(q);
        if (raw && p?.kind === "pitch") {
          const prev = ctx.tonic;
          ctx.tonic = p.pitch;
          evalSeq(raw, ctx, stack);
          ctx.tonic = prev;
        } else ctx.errors.push({ message: "with-tonic の形式が不正です", token: tok });
        break;
      }
      case "with-tuning": {
        const q = pop();
        const t = pop();
        const raw = quotNodes(q);
        if (raw && t?.kind === "tuning") {
          const prev = ctx.tuning;
          ctx.tuning = t.name;
          evalSeq(raw, ctx, stack);
          ctx.tuning = prev;
        } else ctx.errors.push({ message: "with-tuning の形式が不正です", token: tok });
        break;
      }
      case "voice-append": {
        const b = pop();
        const a = pop();
        if (a?.kind === "voice" && b?.kind === "voice")
          stack.push({ kind: "voice", voice: appendVoices(a.voice, b.voice) });
        break;
      }
      case "diatonic-transpose-voice": {
        const steps = pop();
        const v = pop();
        if (v?.kind === "voice" && steps?.kind === "number")
          stack.push({ kind: "voice", voice: mapVoice(v.voice, (p) => diatonicShift(p, steps.value)) });
        break;
      }
      case "transpose-voice": {
        const iv = pop();
        const v = pop();
        if (v?.kind === "voice" && iv?.kind === "number") {
          const [ds, dSemi] = intervalOf(iv.value);
          stack.push({
            kind: "voice",
            voice: mapVoice(v.voice, (p) => ({ step: p.step + ds, semi: p.semi + dSemi, comma: p.comma })),
          });
        }
        break;
      }
      case "diatonic-invert-voice": {
        const axis = pop();
        const v = pop();
        if (v?.kind === "voice" && axis?.kind === "number") {
          const axisStep = axis.value;
          stack.push({
            kind: "voice",
            voice: mapVoice(v.voice, (p) => {
              const step = 2 * axisStep - p.step;
              return { step, semi: naturalSemi(step) + pitchAlter(p), comma: p.comma };
            }),
          });
        }
        break;
      }
      case "invert-voice": {
        const v = pop();
        if (v?.kind === "voice") stack.push({ kind: "voice", voice: invertVoice(v.voice, false) });
        break;
      }
      case "augment-voice": {
        const f = pop();
        const v = pop();
        if (v?.kind === "voice" && f?.kind === "number")
          stack.push({ kind: "voice", voice: scaleVoice(v.voice, f.value) });
        break;
      }
      case "motive-candidates": {
        const v = pop();
        if (v?.kind === "voice") {
          const base = emptyScore(ctx);
          stack.push({
            kind: "candidates",
            items: developCandidates(v.voice, base),
          });
        }
        break;
      }
      case "first": {
        const v = pop();
        if (v?.kind === "candidates" && v.items[0])
          stack.push({ kind: "candidate", item: v.items[0] });
        else if (v?.kind === "array" && v.items[0]) stack.push(v.items[0]);
        break;
      }
      case "score>>": {
        const v = pop();
        if (v?.kind === "candidate")
          stack.push({ kind: "score", score: v.item.score });
        break;
      }
      default: {
        const iv = INTERVAL_WORDS[tok];
        if (iv) {
          stack.push({ kind: "number", value: iv[0] * 100 + iv[1] });
          break;
        }
        ctx.errors.push({ message: `未知の語: ${tok}`, token: tok });
      }
    }
  }
}

function intervalOf(code: number): [number, number] {
  return [Math.floor(code / 100), code % 100];
}

// Raw quotation nodes are carried inside an array value: first item is a
// sentinel string, the rest are nodeToValue encodings.
function nodeToValue(n: Node): Value {
  if (Array.isArray(n))
    return {
      kind: "array",
      items: [{ kind: "string", value: "\u0000quot" }, ...n.map(nodeToValue)],
    };
  if (typeof n === "object") return { kind: "string", value: `\u0000str:${n.str}` };
  return { kind: "string", value: `\u0000tok:${n}` };
}

function valueToNode(v: Value): Node | null {
  if (v.kind === "array") {
    const first = v.items[0];
    if (first?.kind === "string" && first.value === "\u0000quot") {
      const out: Node[] = [];
      for (const it of v.items.slice(1)) {
        const nd = valueToNode(it);
        if (nd !== null) out.push(nd);
      }
      return out;
    }
    return null;
  }
  if (v.kind === "string") {
    if (v.value.startsWith("\u0000tok:")) return v.value.slice(5);
    if (v.value.startsWith("\u0000str:")) return { str: v.value.slice(5) };
  }
  return null;
}

function quotNodes(v: Value | undefined): Node[] | null {
  if (!v) return null;
  const nd = valueToNode(v);
  return Array.isArray(nd) ? nd : null;
}

export interface ParseResult {
  score: Score | null;
  errors: DslError[];
}

export function parseDsl(src: string): ParseResult {
  const { nodes, error } = tokenize(src);
  if (error) return { score: null, errors: [{ message: error, token: "" }] };
  const ctx: Ctx = {
    tonic: { step: 28, semi: 60 },
    tuning: "septimal",
    errors: [],
    defs: new Map(),
  };
  const stack: Value[] = [];
  evalSeq(nodes, ctx, stack);
  let score: Score | null = null;
  for (const v of stack) {
    if (v.kind === "score") score = v.score;
    else if (v.kind === "voice") {
      const s = emptyScore(ctx);
      const hasPercussion = v.voice.notes.some(noteHasPercussion);
      const hasPitch = v.voice.notes.some((n) => n.pitches.length > 0);
      s.staves = [
        {
          clef: hasPercussion && !hasPitch ? "percussion" : "treble",
          voices: [v.voice],
        },
      ];
      score = s;
    }
  }
  if (!score && ctx.errors.length === 0)
    ctx.errors.push({
      message: "スコアが見つかりません。[ ... ] voice ... <score> の形で書いてください",
      token: "",
    });
  if (score) {
    // tempo from metronome mark if present
    for (const staff of score.staves)
      for (const voice of staff.voices)
        for (const note of voice.notes) {
          const t = note.marks.find((m) => m.startsWith("tempo:"));
          if (t) score.tempo = Number(t.slice(6)) || score.tempo;
        }
    if (score.staves.length === 0)
      ctx.errors.push({ message: "五線が空です", token: "" });
  }
  return { score, errors: ctx.errors };
}

// ------------------------------------------------------------- voice ops

export function cloneVoice(v: Voice): Voice {
  return {
    notes: v.notes.map((n) => ({
      ...n,
      pitches: n.pitches.map((p) => ({ ...p })),
      ...(n.percussion
        ? {
            percussion: n.percussion.map((h) => ({
              ...h,
              ...(h.marks ? { marks: [...h.marks] } : {}),
            })),
          }
        : {}),
      marks: [...n.marks],
    })),
  };
}

function rebar(voice: Voice, barBeats: number): Voice {
  let bar = 1;
  let barStart = 0;
  let cursor = 0;
  for (const n of voice.notes) {
    if (cursor - barStart >= barBeats - 1e-9 && cursor > barStart) {
      bar++;
      barStart = cursor;
    }
    n.bar = bar;
    n.beatInBar = cursor - barStart;
    n.startBeat = cursor;
    cursor += n.beats;
  }
  return voice;
}

export function appendVoices(a: Voice, b: Voice): Voice {
  const va = cloneVoice(a);
  const vb = cloneVoice(b);
  const offset = va.notes.reduce((s, n) => s + n.beats, 0);
  const barOffset = va.notes.length
    ? Math.max(...va.notes.map((n) => n.bar))
    : 0;
  for (const n of vb.notes) {
    n.startBeat += offset;
    n.bar += barOffset;
  }
  return { notes: [...va.notes, ...vb.notes] };
}

export function mapVoice(v: Voice, f: (p: Pitch) => Pitch): Voice {
  const out = cloneVoice(v);
  for (const n of out.notes) n.pitches = n.pitches.map(f);
  return out;
}

export function diatonicShift(p: Pitch, steps: number): Pitch {
  const step = p.step + steps;
  return { step, semi: naturalSemi(step) + pitchAlter(p), comma: p.comma };
}

export function invertVoice(v: Voice, diatonic: boolean): Voice {
  const first = v.notes.find((n) => n.pitches.length > 0)?.pitches[0];
  if (!first) return cloneVoice(v);
  return mapVoice(v, (p) => {
    const step = 2 * first.step - p.step;
    if (diatonic) return { step, semi: naturalSemi(step) + pitchAlter(p), comma: p.comma };
    return { step, semi: 2 * first.semi - p.semi, comma: p.comma };
  });
}

export function scaleVoice(v: Voice, factor: number): Voice {
  const out = cloneVoice(v);
  for (const n of out.notes) {
    n.beats *= factor;
    n.durTok = beatsToDurTok(n.beats);
  }
  return rebar(out, 3);
}

export function voiceBeats(v: Voice): number {
  return v.notes.reduce((s, n) => s + n.beats, 0);
}

export function barCount(score: Score): number {
  let max = 0;
  for (const staff of score.staves)
    for (const voice of staff.voices)
      for (const n of voice.notes) max = Math.max(max, n.bar);
  return max;
}

export function barBeatsOf(score: Score): number {
  return score.time[0] * (4 / score.time[1]);
}

// ------------------------------------------------------------ validation

export interface Finding {
  kind: string;
  severity: "error" | "warning" | "info";
  bar: number;
  beat: number;
  message: string;
}

export function validateScore(score: Score): Finding[] {
  const findings: Finding[] = [];
  const barBeats = barBeatsOf(score);
  score.staves.forEach((staff, si) => {
    staff.voices.forEach((voice, vi) => {
      const sums = new Map<number, number>();
      for (const n of voice.notes)
        sums.set(n.bar, (sums.get(n.bar) ?? 0) + n.beats);
      const bars = [...sums.keys()].sort((a, b) => a - b);
      const lastBar = bars[bars.length - 1] ?? 0;
      const firstBar = bars[0] ?? 0;
      for (const bar of bars) {
        const sum = sums.get(bar) ?? 0;
        if (Math.abs(sum - barBeats) > 1e-9) {
          findings.push({
            kind: "bar-duration",
            // 弱起の初小節と最終小節の不足は注意に留める
            severity:
              (bar === lastBar || bar === firstBar) && sum < barBeats
                ? "warning"
                : "error",
            bar,
            beat: 0,
            message: `${si + 1}段目${vi + 1}声部 第${bar}小節: ${sum}拍 (拍子は${barBeats}拍)`,
          });
        }
      }
      for (const n of voice.notes) {
        for (const head of n.percussion ?? []) {
          const entry = percussionEntry(head.instrument);
          if (!entry)
            findings.push({
              kind: "unknown-percussion-instrument",
              severity: "error",
              bar: n.bar,
              beat: n.beatInBar,
              message: `第${n.bar}小節: 未知の打楽器 ${head.instrument}`,
            });
          else if (entry.gm === null)
            findings.push({
              kind: "percussion-no-gm-sound",
              severity: "warning",
              bar: n.bar,
              beat: n.beatInBar,
              message: `第${n.bar}小節: ${head.instrument} はGMドラムマップに対応がありません (MIDIでは無音、エディタの合成音では鳴ります)`,
            });
          if (
            head.position !== undefined &&
            !Number.isInteger(head.position)
          )
            findings.push({
              kind: "invalid-percussion-position",
              severity: "error",
              bar: n.bar,
              beat: n.beatInBar,
              message: `第${n.bar}小節: ${head.instrument} の譜面位置が整数ではありません`,
            });
        }
        for (const p of n.pitches)
          if (Math.abs(pitchAlter(p)) > 2)
            findings.push({
              kind: "spelling",
              severity: "warning",
              bar: n.bar,
              beat: n.beatInBar,
              message: `第${n.bar}小節: ${pitchName(p)} は変化記号が多すぎます`,
            });
      }
    });
  });
  return findings;
}

// --------------------------------------------------------------- harmony

interface Sonority {
  bar: number;
  beat: number;
  startBeat: number;
  pitches: Pitch[];
  duration: number;
}

function sonorities(score: Score): Sonority[] {
  // slice the timeline at every onset/offset; pitches sustain through
  const all: NoteEv[] = [];
  for (const staff of score.staves)
    for (const voice of staff.voices) all.push(...voice.notes);
  const pitched = all.filter((n) => n.pitches.length > 0);
  const cuts = new Set<number>();
  for (const n of pitched) {
    cuts.add(Math.round(n.startBeat * 1000));
    cuts.add(Math.round((n.startBeat + n.beats) * 1000));
  }
  const times = [...cuts].sort((a, b) => a - b).map((t) => t / 1000);
  const out: Sonority[] = [];
  const barBeats = barBeatsOf(score);
  for (let i = 0; i < times.length - 1; i++) {
    const t = times[i] ?? 0;
    const next = times[i + 1] ?? t;
    const active = pitched.filter(
      (n) => n.startBeat <= t + 1e-9 && n.startBeat + n.beats > t + 1e-9,
    );
    if (active.length === 0) continue;
    const pitches = active.flatMap((n) => n.pitches);
    const bar = Math.floor(t / barBeats) + 1;
    out.push({
      bar,
      beat: t - (bar - 1) * barBeats,
      startBeat: t,
      pitches,
      duration: next - t,
    });
  }
  return out;
}

// deviation in cents from the nearest just ratio (pitch-class interval)
function justDeviation(ratio: number): number {
  let pc = ratio;
  while (pc >= 2) pc /= 2;
  while (pc < 1) pc *= 2;
  let best = Infinity;
  for (const j of JUST_RATIOS) {
    const d = Math.abs(centsOf(pc / j));
    best = Math.min(best, d, Math.abs(1200 - d));
  }
  return best;
}

// 本体の exact-patterns (長・短三和音、セプティマル七和音) が正本。
// 短七・減・増は Space 側の拡張で、本体にはない。
const TEMPLATES: { name: string; ratios: readonly number[] }[] = [
  { name: "長三和音", ratios: EXACT_PATTERNS["major-triad"] ?? [] },
  { name: "短三和音", ratios: EXACT_PATTERNS["minor-triad"] ?? [] },
  { name: "セプティマル七和音", ratios: EXACT_PATTERNS["septimal-seventh"] ?? [] },
  { name: "短七和音", ratios: [1, 6 / 5, 3 / 2, 7 / 4] },
  { name: "減三和音", ratios: [1, 6 / 5, 7 / 5] },
  { name: "増三和音", ratios: [1, 5 / 4, 25 / 16] },
];

function pitchClasses(ratios: number[]): number[] {
  const pcs = ratios.map((r) => {
    let x = r;
    while (x >= 2) x /= 2;
    while (x < 1) x *= 2;
    return x;
  });
  // dedupe within 1 cent
  const out: number[] = [];
  for (const pc of pcs)
    if (!out.some((o) => Math.abs(centsOf(pc / o)) < 1)) out.push(pc);
  return out.sort((a, b) => a - b);
}

// mean deviation (cents) of pitch classes from the best template fit
function templateDeviation(pcs: number[]): { mean: number; exact: boolean } {
  if (pcs.length < 3) return { mean: 0, exact: false };
  let best = Infinity;
  for (const tpl of TEMPLATES) {
    if (tpl.ratios.length !== pcs.length) continue;
    for (let root = 0; root < pcs.length; root++) {
      const rootPc = pcs[root] ?? 1;
      const normalized = pitchClasses(pcs.map((pc) => pc / rootPc));
      if (normalized.length !== pcs.length) continue;
      let sum = 0;
      for (let i = 0; i < pcs.length; i++)
        sum += Math.abs(centsOf((normalized[i] ?? 1) / (tpl.ratios[i] ?? 1)));
      best = Math.min(best, sum / pcs.length);
    }
  }
  if (!isFinite(best)) return { mean: 0, exact: false };
  return { mean: best, exact: best < 0.6 };
}

export interface TuningAnalysis {
  name: string;
  sonorities: number;
  exactTriads: number;
  triads: number;
  meanDeviation: number;
  maxDeviation: number;
}

export function tuningAnalysis(score: Score): TuningAnalysis[] {
  const sons = sonorities(score);
  return TUNING_NAMES.map((name) => {
    let weighted = 0;
    let weight = 0;
    let max = 0;
    let exact = 0;
    let triads = 0;
    let counted = 0;
    for (const s of sons) {
      const ratios = s.pitches.map((p) => ratioFor(p, score.tonic, name));
      const pcs = pitchClasses(ratios);
      if (pcs.length < 2) continue;
      counted++;
      const bassPitch = [...s.pitches].sort((a, b) => a.semi - b.semi)[0];
      const bassPc = bassPitch
        ? (pitchClasses([ratioFor(bassPitch, score.tonic, name)])[0] ?? 1)
        : 1;
      const devs = pcs
        .filter((pc) => Math.abs(centsOf(pc / bassPc)) > 1)
        .map((pc) => justDeviation(pc / bassPc));
      if (devs.length > 0) {
        const mean = devs.reduce((a, b) => a + b, 0) / devs.length;
        weighted += mean * s.duration;
        weight += s.duration;
        max = Math.max(max, mean);
      }
      if (pcs.length === 3) {
        triads++;
        if (templateDeviation(pcs).exact) exact++;
      }
    }
    return {
      name,
      sonorities: counted,
      exactTriads: exact,
      triads,
      meanDeviation: weight > 0 ? weighted / weight : 0,
      maxDeviation: max,
    };
  });
}

function representative(voice: Voice, low: boolean): { note: NoteEv; pitch: Pitch }[] {
  const out: { note: NoteEv; pitch: Pitch }[] = [];
  for (const n of voice.notes) {
    if (n.pitches.length === 0) continue;
    const sorted = [...n.pitches].sort((a, b) => a.semi - b.semi);
    const pitch = low ? sorted[0] : sorted[sorted.length - 1];
    if (pitch) out.push({ note: n, pitch });
  }
  return out;
}

function severityOf(kind: string): Finding["severity"] {
  return HARMONY_FINDING_SEVERITIES[kind] ?? "warning";
}

export function harmonyCheck(score: Score): Finding[] {
  const findings: Finding[] = [];
  const voices: Voice[] = [];
  for (const staff of score.staves) voices.push(...staff.voices);
  const reps = voices.map((v, i) => representative(v, i === voices.length - 1 && voices.length > 1));

  // parallels / direct perfects between voice pairs
  for (let a = 0; a < reps.length; a++) {
    for (let b = a + 1; b < reps.length; b++) {
      const ra = reps[a] ?? [];
      const rb = reps[b] ?? [];
      // align by startBeat
      const mapB = new Map(rb.map((x) => [Math.round(x.note.startBeat * 1000), x]));
      const aligned = ra
        .map((x) => ({ x, y: mapB.get(Math.round(x.note.startBeat * 1000)) }))
        .filter((p): p is { x: (typeof ra)[number]; y: (typeof rb)[number] } => !!p.y);
      for (let i = 1; i < aligned.length; i++) {
        const prev = aligned[i - 1];
        const cur = aligned[i];
        if (!prev || !cur) continue;
        const spacingPrev = Math.abs(prev.x.pitch.semi - prev.y.pitch.semi);
        const spacingCur = Math.abs(cur.x.pitch.semi - cur.y.pitch.semi);
        const intPrev = spacingPrev % 12;
        const intCur = spacingCur % 12;
        const moveA = cur.x.pitch.semi - prev.x.pitch.semi;
        const moveB = cur.y.pitch.semi - prev.y.pitch.semi;
        const similar = moveA !== 0 && moveB !== 0 && Math.sign(moveA) === Math.sign(moveB);
        if (!similar) continue;
        if (intPrev === 7 && intCur === 7 && spacingCur <= 19)
          findings.push({
            kind: "parallel-fifth", severity: severityOf("parallel-fifth"),
            bar: cur.x.note.bar, beat: cur.x.note.beatInBar,
            message: `平行五度: ${pitchName(prev.x.pitch)}/${pitchName(prev.y.pitch)} → ${pitchName(cur.x.pitch)}/${pitchName(cur.y.pitch)}`,
          });
        else if (intPrev === 0 && intCur === 0 && spacingCur <= 12)
          findings.push({
            kind: "parallel-octave", severity: severityOf("parallel-octave"),
            bar: cur.x.note.bar, beat: cur.x.note.beatInBar,
            message: `平行八度: ${pitchName(prev.x.pitch)}/${pitchName(prev.y.pitch)} → ${pitchName(cur.x.pitch)}/${pitchName(cur.y.pitch)}`,
          });
        else if (a === 0 && b === reps.length - 1 && (intCur === 7 || intCur === 0) && Math.abs(moveA) > 2)
          findings.push({
            kind: intCur === 7 ? "direct-fifth" : "direct-octave",
            severity: severityOf(intCur === 7 ? "direct-fifth" : "direct-octave"),
            bar: cur.x.note.bar, beat: cur.x.note.beatInBar,
            message: `直行${intCur === 7 ? "五度" : "八度"} (外声): ${pitchName(cur.x.pitch)}/${pitchName(cur.y.pitch)}`,
          });
      }
    }
  }

  // unresolved seventh above bass + augmented melodic intervals
  const bass = reps[reps.length - 1] ?? [];
  reps.forEach((rep, vi) => {
    for (let i = 0; i < rep.length; i++) {
      const cur = rep[i];
      const next = rep[i + 1];
      if (!cur) continue;
      if (next) {
        const dSemi = next.pitch.semi - cur.pitch.semi;
        const dStep = next.pitch.step - cur.pitch.step;
        if (
          (Math.abs(dSemi) === 6 && Math.abs(dStep) === 3) ||
          (Math.abs(dSemi) === 3 && Math.abs(dStep) === 1)
        )
          findings.push({
            kind: "augmented-melodic", severity: severityOf("augmented-melodic"),
            bar: next.note.bar, beat: next.note.beatInBar,
            message: `増音程の旋律進行: ${pitchName(cur.pitch)} → ${pitchName(next.pitch)}`,
          });
      }
      if (vi < reps.length - 1 && next) {
        const bassAt = [...bass].reverse().find(
          (x) => x.note.startBeat <= cur.note.startBeat + 1e-9,
        );
        if (bassAt) {
          const interval = (cur.pitch.semi - bassAt.pitch.semi) % 12;
          if (interval === 10 || interval === 11) {
            const resolve = next.pitch.semi - cur.pitch.semi;
            if (!(resolve === -1 || resolve === -2))
              findings.push({
                kind: "unresolved-seventh", severity: severityOf("unresolved-seventh"),
                bar: cur.note.bar, beat: cur.note.beatInBar,
                message: `七度 ${pitchName(cur.pitch)} (バス ${pitchName(bassAt.pitch)} に対して) が下行二度で解決しません`,
              });
          }
        }
      }
    }
  });

  // comma placement: sonority not exact but closes after one syntonic comma
  for (const s of sonorities(score)) {
    const ratios = s.pitches.map((p) => ratioFor(p, score.tonic, score.tuning));
    const pcs = pitchClasses(ratios);
    if (pcs.length < 3 || pcs.length > 4) continue;
    if (templateDeviation(pcs).exact) continue;
    let remedy: string | null = null;
    for (let i = 0; i < ratios.length && !remedy; i++) {
      for (const dir of [SYNTONIC_COMMA, 1 / SYNTONIC_COMMA]) {
        const adjusted = ratios.map((r, j) => (j === i ? r * dir : r));
        if (templateDeviation(pitchClasses(adjusted)).exact) {
          const p = s.pitches[i];
          remedy = `${p ? pitchName(p) : "?"} をコンマ${dir > 1 ? "上げ" : "下げ"}ると和音が閉じます`;
          break;
        }
      }
    }
    if (remedy)
      findings.push({
        kind: "comma-placement", severity: severityOf("comma-placement"),
        bar: s.bar, beat: s.beat,
        message: `コンマ配置: ${remedy}`,
      });
  }

  return findings.sort(
    (x, y) => x.bar - y.bar || x.beat - y.beat || x.kind.localeCompare(y.kind),
  );
}

export function harmonyVerdict(findings: Finding[]): string {
  const e = findings.filter((f) => f.severity === "error").length;
  const w = findings.filter((f) => f.severity === "warning").length;
  const i = findings.filter((f) => f.severity === "info").length;
  if (e + w + i === 0) return "和声チェック: 指摘なし";
  return `和声チェック: 誤り${e}件、注意${w}件、情報${i}件`;
}

// --------------------------------------------------------------- develop

export interface DevelopMetrics {
  penalty: number;
  jiMeanCents: number;
  exactFraction: number;
  rangeSemitones: number;
  meanLeap: number;
  contour: number;
  beats: number;
}

export interface DevelopCandidate {
  label: string;
  kind: string;
  voice: Voice;
  score: Score;
  metrics: DevelopMetrics;
}

function melodyPitches(v: Voice): Pitch[] {
  const out: Pitch[] = [];
  for (const n of v.notes) {
    if (n.pitches.length === 0) continue;
    const sorted = [...n.pitches].sort((a, b) => b.semi - a.semi);
    const top = sorted[0];
    if (top) out.push(top);
  }
  return out;
}

function candidateScore(base: Score, voices: Voice[]): Score {
  return {
    ...base,
    title: base.title,
    staves:
      voices.length > 1
        ? [
            { clef: "treble", voices: [voices[0] as Voice] },
            { clef: "bass", voices: [voices[1] as Voice] },
          ]
        : [{ clef: "treble", voices }],
  };
}

function metricsFor(
  candidate: Voice,
  original: Voice,
  base: Score,
): DevelopMetrics {
  const origPitches = melodyPitches(original);
  const candPitches = melodyPitches(candidate);
  const triadPcs = EXACT_PATTERNS["major-triad"] ?? [1];
  let weightedDev = 0;
  let totalBeats = 0;
  let exactBeats = 0;
  for (const n of candidate.notes) {
    if (n.pitches.length === 0) continue;
    const sorted = [...n.pitches].sort((a, b) => b.semi - a.semi);
    const top = sorted[0];
    if (!top) continue;
    const pc = pitchClasses([ratioFor(top, base.tonic, base.tuning)])[0] ?? 1;
    let best = Infinity;
    for (const t of triadPcs) best = Math.min(best, justDeviation(pc / t));
    weightedDev += best * n.beats;
    totalBeats += n.beats;
    if (best < 2) exactBeats += n.beats;
  }
  const jiMean = totalBeats > 0 ? weightedDev / totalBeats : 0;
  const exactFraction = totalBeats > 0 ? exactBeats / totalBeats : 0;
  const range = (ps: Pitch[]) =>
    ps.length ? Math.max(...ps.map((p) => p.semi)) - Math.min(...ps.map((p) => p.semi)) : 0;
  const candRange = range(candPitches);
  const rangeExcess = Math.max(0, candRange - range(origPitches));
  const leaps: number[] = [];
  for (let i = 1; i < candPitches.length; i++)
    leaps.push(Math.abs((candPitches[i]?.semi ?? 0) - (candPitches[i - 1]?.semi ?? 0)));
  const meanLeap = leaps.length ? leaps.reduce((a, b) => a + b, 0) / leaps.length : 0;
  const signs = (ps: Pitch[]) =>
    ps.slice(1).map((p, i) => Math.sign(p.semi - (ps[i]?.semi ?? 0)));
  const so = signs(origPitches);
  const sc = signs(candPitches);
  const n = Math.min(so.length, sc.length);
  const contour =
    n > 0 ? so.slice(0, n).filter((s, i) => s === sc[i]).length / n : 1;
  const beats = voiceBeats(candidate);
  const origBeats = voiceBeats(original) || 1;
  const penalty =
    jiMean +
    DEVELOP_PENALTY.rangeExcess * rangeExcess +
    meanLeap +
    DEVELOP_PENALTY.contour * (1 - contour) +
    DEVELOP_PENALTY.length * Math.abs(beats / origBeats - 1) +
    DEVELOP_PENALTY.exactFraction * exactFraction;
  return {
    penalty,
    jiMeanCents: jiMean,
    exactFraction,
    rangeSemitones: candRange,
    meanLeap,
    contour,
    beats,
  };
}

export function developCandidates(motive: Voice, base: Score): DevelopCandidate[] {
  const barBeats = barBeatsOf(base);
  const out: DevelopCandidate[] = [];
  const add = (label: string, kind: string, voice: Voice, extra?: Voice) => {
    const v = rebar(cloneVoice(voice), barBeats);
    const pitches = melodyPitches(v);
    if (pitches.some((p) => Math.abs(pitchAlter(p)) > 2)) return;
    const voices = extra ? [cloneVoice(motive), v] : [v];
    out.push({
      label,
      kind,
      voice: v,
      score: candidateScore(base, voices),
      metrics: metricsFor(v, motive, base),
    });
  };

  add("原型", "original", motive);
  for (const steps of [-3, -2, -1, 1, 2, 3, 4])
    add(
      `音階移調 ${steps > 0 ? "+" : ""}${steps}度`,
      "transposition",
      mapVoice(motive, (p) => diatonicShift(p, steps)),
    );
  add("厳密移調 完全四度上", "transposition",
    mapVoice(motive, (p) => ({ step: p.step + 3, semi: p.semi + 5, comma: p.comma })));
  add("厳密移調 完全五度上", "transposition",
    mapVoice(motive, (p) => ({ step: p.step + 4, semi: p.semi + 7, comma: p.comma })));
  add("厳密反転", "inversion", invertVoice(motive, false));
  add("音階反転", "inversion", invertVoice(motive, true));

  const retro = cloneVoice(motive);
  retro.notes = [...retro.notes].reverse();
  add("逆行", "retrograde", retro);
  const retroInv = invertVoice(retro, false);
  add("逆行反転", "retrograde", retroInv);
  const retroInvD = invertVoice(retro, true);
  add("音階逆行反転", "retrograde", retroInvD);

  add("拡大 ×2", "augmentation", scaleVoice(motive, 2));
  add("縮小 ÷2", "augmentation", scaleVoice(motive, 0.5));

  const dotted = (reverse: boolean): Voice => {
    const v = cloneVoice(motive);
    let idx = 0;
    for (const n of v.notes) {
      if (n.pitches.length === 0) continue;
      const long = idx % 2 === 0;
      n.beats *= long !== reverse ? 1.5 : 0.5;
      n.durTok = beatsToDurTok(n.beats);
      idx++;
    }
    return v;
  };
  add("付点リズム", "rhythm", dotted(false));
  add("逆付点リズム", "rhythm", dotted(true));

  for (const dir of [1, -1]) {
    const seq = appendVoices(
      appendVoices(motive, mapVoice(motive, (p) => diatonicShift(p, dir))),
      mapVoice(motive, (p) => diatonicShift(p, dir * 2)),
    );
    add(dir > 0 ? "反復進行 上行" : "反復進行 下行", "sequence", seq);
  }

  for (const [label, ds, dSemi] of [
    ["模倣 完全五度・1小節遅れ", 4, 7],
    ["模倣 オクターブ・1小節遅れ", 7, 12],
  ] as [string, number, number][]) {
    const answer = mapVoice(motive, (p) => ({
      step: p.step + ds - 7,
      semi: p.semi + dSemi - 12,
    }));
    const rest: NoteEv = {
      pitches: [], rest: false, spacer: true, beats: barBeats,
      durTok: beatsToDurTok(barBeats), marks: [], bar: 1, beatInBar: 0, startBeat: 0,
    };
    answer.notes = [rest, ...answer.notes];
    add(label, "imitation", answer, motive);
  }

  const pitched = motive.notes.filter((n) => n.pitches.length > 0);
  const half = Math.max(1, Math.floor(pitched.length / 2));
  const head = cloneVoice(motive);
  head.notes = head.notes.slice(0, head.notes.findIndex((n, i) => i > 0 && pitched.indexOf(n) >= half) || half);
  add("頭部断片", "fragment", head);
  const tail = cloneVoice(motive);
  tail.notes = tail.notes.slice(Math.max(0, tail.notes.length - half));
  add("尾部断片", "fragment", tail);

  const orn = cloneVoice(motive);
  const firstNote = orn.notes.find((n) => n.pitches.length > 0);
  if (firstNote && !firstNote.marks.includes("prall")) firstNote.marks.push("prall");
  add("装飾 (プラル)", "ornament", orn);

  return out.sort(
    (a, b) => a.metrics.penalty - b.metrics.penalty || a.label.localeCompare(b.label),
  );
}

// ------------------------------------------------------------ serializer

/** 音高のDSL表記。コンマ指数は comma-up / comma-down の繰り返しで保持する。 */
export function pitchToDsl(p: Pitch): string {
  const comma = p.comma ?? 0;
  const suffix =
    comma > 0
      ? " comma-up".repeat(comma)
      : comma < 0
        ? " comma-down".repeat(-comma)
        : "";
  return `${pitchName(p)}${suffix}`;
}

/** 打楽器頭部のDSL表記。emitは本名で統一し、位置上書きを添える。 */
export function percussionToDsl(head: PercussionHead): string {
  return head.position !== undefined
    ? `${head.instrument} ${head.position} staff-position`
    : head.instrument;
}

function noteToDsl(n: NoteEv): string {
  const parts: string[] = [];
  const heads = [
    ...n.pitches.map((p) => pitchToDsl(p)),
    ...(n.percussion ?? []).map((h) => percussionToDsl(h)),
  ];
  if (n.spacer) parts.push("spacer");
  else if (n.rest || heads.length === 0) parts.push("rest");
  else if (heads.length === 1) parts.push(heads[0] as string);
  else
    parts.push(
      `[ ${heads.map((h) => `${h} ,`).join(" ")} ] cmn-raw chord`,
    );
  parts.push(n.durTok);
  for (const m of n.marks) {
    if (m.startsWith("rehearsal:")) parts.push(`"${m.slice(10)}" rehearsal-mark`);
    else if (m.startsWith("tempo:")) parts.push(`1/4 ${m.slice(6)} metronome`);
    else if (m === "roll") parts.push("drum-roll");
    else if (m === "instrument:timpani") parts.push("timpani");
    else parts.push(m);
  }
  return parts.join(" ");
}

export function voiceToDsl(v: Voice, firstNoteExtraMarks: string[] = []): string {
  const bars = new Map<number, NoteEv[]>();
  for (const n of v.notes) {
    const arr = bars.get(n.bar) ?? [];
    arr.push(n);
    bars.set(n.bar, arr);
  }
  const barNums = [...bars.keys()].sort((a, b) => a - b);
  const lines: string[] = [];
  let first = true;
  barNums.forEach((bar, idx) => {
    const notes = bars.get(bar) ?? [];
    const text = notes
      .map((n) => {
        if (first && firstNoteExtraMarks.length > 0) {
          first = false;
          return `${noteToDsl({ ...n, marks: [...n.marks, ...firstNoteExtraMarks] })} ,`;
        }
        first = false;
        return `${noteToDsl(n)} ,`;
      })
      .join(" ");
    lines.push(`  ${text}${idx < barNums.length - 1 ? " barline ," : ""}`);
  });
  return `[ ${lines.join("\n")} ] voice`;
}

export function scoreToDsl(score: Score): string {
  // テンポ記号がどこにもなければ先頭音に埋め込み、DSL単体でもテンポを保つ
  const hasTempoMark = score.staves.some((staff) =>
    staff.voices.some((voice) =>
      voice.notes.some((n) => n.marks.some((m) => m.startsWith("tempo:"))),
    ),
  );
  let tempoInjected = hasTempoMark;
  const staffTexts = score.staves.map((staff) => {
    const voiceText = (voice: Voice) => {
      if (!tempoInjected && voice.notes.length > 0) {
        tempoInjected = true;
        return voiceToDsl(voice, [`tempo:${score.tempo}`]);
      }
      return voiceToDsl(voice);
    };
    if (staff.voices.length === 1)
      return `${voiceText(staff.voices[0] as Voice)}\n1array ${staff.clef}-staff`;
    const vs = staff.voices.map(voiceText).join("\n");
    return `${vs}\n${staff.voices.length}array ${staff.clef}-staff`;
  });
  const isPiano =
    score.staves.length === 2 &&
    score.staves[0]?.clef === "treble" &&
    score.staves[1]?.clef === "bass";
  const body = isPiano
    ? `${staffTexts.join("\n")}\n2array piano-staff 1array <score>`
    : `${staffTexts.join("\n")}\n${Math.max(1, score.staves.length)}array <score>`;
  const title = score.title ? `\n"${score.title}" score-title` : "";
  return `${pitchName(score.tonic)} [ ${score.tuning}-tuning [\n${body}\n${pitchName(score.tonic)} >>tonic "${score.mode}" >>mode "${score.tuning}" >>tuning-name\n{ ${score.time[0]} ${score.time[1]} } >>time${title}\n] with-tuning ] with-tonic`;
}

// -------------------------------------------------------------- lilypond

const KEY_SIG: Record<string, string> = {
  "c major": "c \\major", "g major": "g \\major", "d major": "d \\major",
  "a major": "a \\major", "e major": "e \\major", "f major": "f \\major",
  "bes major": "bf \\major", "ees major": "ef \\major", "aes major": "af \\major",
  "a minor": "a \\minor", "e minor": "e \\minor", "b minor": "b \\minor",
  "d minor": "d \\minor", "g minor": "g \\minor", "c minor": "c \\minor",
  "fis minor": "fs \\minor", "cis minor": "cs \\minor",
};

export function keySignatureAlters(tonic: Pitch, mode: string): Map<number, number> {
  // letter index -> alter
  const fifthsOrder = [3, 0, 4, 1, 5, 2, 6]; // F C G D A E B
  const flatOrder = [6, 2, 5, 1, 4, 0, 3]; // B E A D G C F
  // circle position: major tonic semi -> sharps count
  const majorSharps: Record<number, number> = {
    0: 0, 7: 1, 2: 2, 9: 3, 4: 4, 11: 5, 6: 6, 5: -1, 10: -2, 3: -3, 8: -4, 1: -5,
  };
  let tonicSemi = ((tonic.semi % 12) + 12) % 12;
  // 平行長調の主音への移行量 (ABC記譜法の教会旋法 K:Ddor 等に対応)
  const modeOffset: Record<string, number> = {
    major: 0, ionian: 0, dorian: -2, phrygian: -4, lydian: -5,
    mixolydian: 5, minor: 3, aeolian: 3, locrian: 1,
  };
  tonicSemi = (((tonicSemi + (modeOffset[mode] ?? 0)) % 12) + 12) % 12;
  const count = majorSharps[tonicSemi] ?? 0;
  const map = new Map<number, number>();
  if (count > 0) for (let i = 0; i < count; i++) map.set(fifthsOrder[i] ?? 0, 1);
  if (count < 0) for (let i = 0; i < -count; i++) map.set(flatOrder[i] ?? 0, -1);
  return map;
}

function lilyPitch(p: Pitch): string {
  const idx = ((p.step % 7) + 7) % 7;
  const oct = Math.floor(p.step / 7);
  const alter = pitchAlter(p);
  const letter = LETTERS[idx] ?? "c";
  const acc = alter > 0 ? "s".repeat(alter) : alter < 0 ? "f".repeat(-alter) : "";
  const marks = oct > 3 ? "'".repeat(oct - 3) : oct < 3 ? ",".repeat(3 - oct) : "";
  return `${letter}${acc}${marks}`;
}

function lilyDur(beats: number): string {
  const table: [number, string][] = [
    [6, "2."], [4, "1"], [3, "2."], [2, "2"], [1.5, "4."], [1, "4"],
    [0.75, "8."], [0.5, "8"], [0.375, "16."], [0.25, "16"],
  ];
  for (const [b, t] of table) if (Math.abs(beats - b) < 1e-9) return t;
  const [num, den] = beatsToFraction(beats);
  return `4*${num}/${den}`;
}

const LILY_MARKS: Record<string, string> = {
  pp: "\\pp", p: "\\p", piano: "\\p", mp: "\\mp", mf: "\\mf",
  f: "\\f", forte: "\\f", ff: "\\ff", sfz: "\\sfz",
  "slur-start": "(", "slur-end": ")",
  "cresc-start": "\\<", "cresc-end": "\\!",
  "dim-start": "\\>", "dim-end": "\\!",
  "pedal-start": "\\sustainOn", "pedal-end": "\\sustainOff",
  fermata: "\\fermata", prall: "\\prall", turn: "\\turn",
  mordent: "\\mordent", trill: "\\trill", staccato: "-.",
  accent: "->", tenuto: "--", arpeggio: "\\arpeggio",
};

function lilyPercussionHead(head: PercussionHead): string {
  const entry = percussionEntry(head.instrument);
  let word = entry?.lilypond ?? "sn";
  if (!entry?.lilypond) word += `^\\markup { "${head.instrument}" }`;
  if (head.position !== undefined)
    word =
      `\\tweak NoteHead.staff-position #${percussionPosition(head) - 34} ` +
      word;
  return word;
}

export function scoreToLilypond(score: Score): string {
  const tonicName = pitchName(score.tonic).replace(/\d+$/, "");
  const alters = [...keySignatureAlters(score.tonic, score.mode).values()];
  const sharpCount = alters.filter((a) => a > 0).length;
  const flatCount = alters.filter((a) => a < 0).length;
  const sigKey =
    flatCount > 0
      ? `${["c", "f", "bf", "ef", "af", "df", "gf", "cf"][flatCount] ?? "c"} \\major`
      : `${["c", "g", "d", "a", "e", "b", "fs", "cs"][sharpCount] ?? "c"} \\major`;
  const key = KEY_SIG[`${tonicName} ${score.mode}`] ?? sigKey;
  const staffBlocks = score.staves.map((staff, si) => {
    const isPercussion =
      staff.clef === "percussion" ||
      staff.clef === "percussion-1" ||
      staff.voices.some((voice) => voice.notes.some(noteHasPercussion));
    const voiceBlocks = staff.voices.map((voice) => {
      const bars = new Map<number, NoteEv[]>();
      for (const n of voice.notes) {
        const arr = bars.get(n.bar) ?? [];
        arr.push(n);
        bars.set(n.bar, arr);
      }
      const lines: string[] = [];
      for (const bar of [...bars.keys()].sort((a, b) => a - b)) {
        const parts: string[] = [];
        for (const n of bars.get(bar) ?? []) {
          let s: string;
          const headWords = [
            ...n.pitches.map(lilyPitch),
            ...(n.percussion ?? []).map(lilyPercussionHead),
          ];
          if (n.spacer) s = `s${lilyDur(n.beats)}`;
          else if (n.rest || headWords.length === 0) s = `r${lilyDur(n.beats)}`;
          else if (headWords.length === 1)
            s = `${headWords[0]}${lilyDur(n.beats)}`;
          else s = `<${headWords.join(" ")}>${lilyDur(n.beats)}`;
          if (n.marks.includes("roll") && headWords.length > 0) s += ":32";
          // flam / drag は装飾音の打撃として主音の前に置く
          const graceHeads = (n.percussion ?? []).map(lilyPercussionHead);
          if (graceHeads.length > 0 && n.marks.includes("flam"))
            s = `\\grace { ${graceHeads[0]}16 } ${s}`;
          else if (graceHeads.length > 0 && n.marks.includes("drag"))
            s = `\\grace { ${graceHeads[0]}32 ${graceHeads[0]}32 } ${s}`;
          for (const m of n.marks) {
            if (m.startsWith("rehearsal:")) parts.push(`\\mark "${m.slice(10)}"`);
            else if (m === "ritardando") s += "^\\markup { \\italic rit. }";
            else if (m === "tie-start") s += "~";
            else if (LILY_MARKS[m]) s += LILY_MARKS[m];
          }
          const commaPitches = n.pitches.filter((p) => (p.comma ?? 0) !== 0);
          if (commaPitches.length > 0) {
            const label = commaPitches
              .map((p) => `${pitchName(p)}${(p.comma ?? 0) > 0 ? "+" : ""}${p.comma}c`)
              .join(" ");
            s += `^\\markup { \\tiny "${label}" }`;
          }
          parts.push(s);
        }
        lines.push(`    ${parts.join(" ")} |`);
      }
      return lines.join("\n");
    });
    const inner =
      voiceBlocks.length === 1
        ? voiceBlocks[0]
        : voiceBlocks.map((v) => `  \\\\\n${v}`).join("\n");
    if (isPercussion) {
      const lineCount =
        staff.clef === "percussion-1"
          ? " \\with { \\override StaffSymbol.line-count = #1 }"
          : "";
      return `  \\new DrumStaff = "staff${si}"${lineCount} {\n    \\clef percussion\n    \\time ${score.time[0]}/${score.time[1]}\n    \\tempo 4 = ${score.tempo}\n    \\drummode {\n${inner}\n    }\n  }`;
    }
    const clef = staff.clef === "treble" ? "treble" : "bass";
    return `  \\new Staff = "staff${si}" {\n    \\clef ${clef}\n    \\key ${key}\n    \\time ${score.time[0]}/${score.time[1]}\n    \\tempo 4 = ${score.tempo}\n${inner}\n  }`;
  });
  const isPiano =
    score.staves.length === 2 &&
    score.staves[0]?.clef === "treble" &&
    score.staves[1]?.clef === "bass";
  const body = isPiano
    ? `  \\new PianoStaff <<\n${staffBlocks.join("\n")}\n  >>`
    : staffBlocks.join("\n");
  const title = score.title.replace(/"/g, "");
  return [
    `\\version "2.24.0"`,
    `\\language "english"`,
    ``,
    `\\header {`,
    `  title = "${title}"`,
    `  tagline = "Factor DSL / ${score.tuning} tuning (${score.tuning === "equal" ? "12-tone equal temperament" : "just intonation"})"`,
    `}`,
    ``,
    `\\score {`,
    `  <<`,
    body,
    `  >>`,
    `  \\layout { }`,
    `  \\midi { }`,
    `}`,
    ``,
  ].join("\n");
}

// --------------------------------------------------------- phrase phrases

export interface PhraseParams {
  ensemble: string;
  mood: string;
  tonicName: string;
  mode: string;
  time: [number, number];
  bars: number;
  tempo: number;
  seed: number;
}

export interface PhraseCandidate {
  label: string;
  note: string;
  dsl: string;
  score: Score;
}

function hashSeed(s: string): number {
  let h = 2166136261;
  for (let i = 0; i < s.length; i++) {
    h ^= s.charCodeAt(i);
    h = Math.imul(h, 16777619);
  }
  return h >>> 0;
}

function rng(seed: number): () => number {
  let a = seed >>> 0;
  return () => {
    a |= 0;
    a = (a + 0x6d2b79f5) | 0;
    let t = Math.imul(a ^ (a >>> 15), 1 | a);
    t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}

const MAJOR_SCALE = [0, 2, 4, 5, 7, 9, 11];
const MINOR_SCALE = [0, 2, 3, 5, 7, 8, 10];

interface MoodSpec {
  label: string;
  dynamic: string;
  stepBias: number; // probability of stepwise move
  leap: number;
  rhythm: number[][]; // per-bar beat patterns (fractions of bar)
  contour: number[]; // target degree offsets per bar (relative)
  progressionMajor: number[]; // scale degrees of chord roots
  progressionMinor: number[];
  accompaniment: "held" | "bass-chord" | "arpeggio";
}

const MOODS: Record<string, MoodSpec> = {
  "静かな夜": {
    label: "静かな夜", dynamic: "pp", stepBias: 0.85, leap: 2,
    rhythm: [[1, 2], [1, 1, 1], [2, 1], [1.5, 0.5, 1]],
    contour: [2, 1, 2, 4, 3, 2, 1, 0],
    progressionMajor: [0, 3, 0, 4, 0, 3, 4, 0],
    progressionMinor: [0, 5, 0, 4, 0, 3, 4, 0],
    accompaniment: "bass-chord",
  },
  "明るい朝": {
    label: "明るい朝", dynamic: "mf", stepBias: 0.55, leap: 4,
    rhythm: [[1, 1, 1], [0.5, 0.5, 1, 1], [1, 0.5, 0.5, 1], [2, 1]],
    contour: [0, 2, 4, 4, 5, 4, 2, 0],
    progressionMajor: [0, 4, 5, 3, 0, 3, 4, 0],
    progressionMinor: [0, 2, 5, 3, 0, 3, 4, 0],
    accompaniment: "arpeggio",
  },
  "不安な影": {
    label: "不安な影", dynamic: "p", stepBias: 0.7, leap: 3,
    rhythm: [[1.5, 0.5, 1], [1, 2], [0.5, 0.5, 2], [1, 1, 1]],
    contour: [4, 3, 2, 1, 2, 1, 0, 0],
    progressionMajor: [0, 5, 3, 4, 5, 3, 4, 0],
    progressionMinor: [0, 5, 2, 4, 0, 5, 4, 0],
    accompaniment: "held",
  },
  "荘厳": {
    label: "荘厳", dynamic: "f", stepBias: 0.4, leap: 5,
    rhythm: [[2, 1], [1, 2], [3], [1, 1, 1]],
    contour: [0, 4, 5, 4, 2, 4, 1, 0],
    progressionMajor: [0, 3, 4, 0, 5, 3, 4, 0],
    progressionMinor: [0, 3, 5, 4, 0, 2, 4, 0],
    accompaniment: "held",
  },
  "軽やか": {
    label: "軽やか", dynamic: "mp", stepBias: 0.65, leap: 3,
    rhythm: [[0.5, 0.5, 0.5, 0.5, 1], [1, 0.5, 0.5, 1], [0.5, 0.5, 1, 1], [1, 1, 1]],
    contour: [2, 4, 3, 5, 4, 3, 2, 0],
    progressionMajor: [0, 3, 4, 4, 0, 5, 4, 0],
    progressionMinor: [0, 3, 4, 4, 0, 5, 4, 0],
    accompaniment: "arpeggio",
  },
};

export const MOOD_NAMES = Object.keys(MOODS);
export const ENSEMBLES = ["ピアノ独奏", "旋律のみ", "二重奏", "弦楽四重奏風"];
export const TONIC_CHOICES: { name: string; mode: string; label: string }[] = [
  { name: "f4", mode: "major", label: "ヘ長調 (F)" },
  { name: "c4", mode: "major", label: "ハ長調 (C)" },
  { name: "g4", mode: "major", label: "ト長調 (G)" },
  { name: "d4", mode: "major", label: "ニ長調 (D)" },
  { name: "bes4", mode: "major", label: "変ロ長調 (B♭)" },
  { name: "ees4", mode: "major", label: "変ホ長調 (E♭)" },
  { name: "d4", mode: "minor", label: "ニ短調 (D minor)" },
  { name: "a4", mode: "minor", label: "イ短調 (A minor)" },
  { name: "e4", mode: "minor", label: "ホ短調 (E minor)" },
  { name: "g4", mode: "minor", label: "ト短調 (G minor)" },
  { name: "c4", mode: "minor", label: "ハ短調 (C minor)" },
];

function degreePitch(tonic: Pitch, mode: string, degree: number): Pitch {
  const scale = mode === "minor" ? MINOR_SCALE : MAJOR_SCALE;
  const oct = Math.floor(degree / 7);
  const idx = ((degree % 7) + 7) % 7;
  const step = tonic.step + degree;
  // leading tone in minor: raise degree 6
  let semi = tonic.semi + (scale[idx] ?? 0) + oct * 12;
  if (mode === "minor" && idx === 6) semi += 1;
  return { step, semi };
}

function makeNote(
  pitches: Pitch[],
  beats: number,
  bar: number,
  beatInBar: number,
  startBeat: number,
  marks: string[] = [],
): NoteEv {
  return {
    pitches,
    rest: pitches.length === 0,
    spacer: false,
    beats,
    durTok: beatsToDurTok(beats),
    marks,
    bar,
    beatInBar,
    startBeat,
  };
}

function generateOne(params: PhraseParams, variantIdx: number): PhraseCandidate {
  const tonic = parsePitchToken(params.tonicName) ?? { step: 31, semi: 65 };
  const mood = MOODS[params.mood] ?? (MOODS["静かな夜"] as MoodSpec);
  const rand = rng(
    hashSeed(
      `${params.ensemble}|${params.mood}|${params.tonicName}|${params.mode}|${params.bars}|${params.seed}|${variantIdx}`,
    ),
  );
  const barBeats = params.time[0] * (4 / params.time[1]);
  const progression =
    params.mode === "minor" ? mood.progressionMinor : mood.progressionMajor;
  const contourShift = [0, 2, -1][variantIdx] ?? 0;
  const contourName = ["弧を描く形", "高く始まる形", "低く沈む形"][variantIdx] ?? "";

  // melody
  const melody: NoteEv[] = [];
  let degree = (mood.contour[0] ?? 2) + contourShift;
  let cursor = 0;
  for (let bar = 1; bar <= params.bars; bar++) {
    const target =
      (mood.contour[(bar - 1) % mood.contour.length] ?? 0) + contourShift;
    const isLast = bar === params.bars;
    const isHalf = bar === Math.ceil(params.bars / 2);
    let pattern = mood.rhythm[Math.floor(rand() * mood.rhythm.length)] ?? [1, 1, 1];
    // scale pattern to bar beats
    const sum = pattern.reduce((a, b) => a + b, 0);
    pattern = pattern.map((b) => (b / sum) * barBeats);
    if (isLast) pattern = [barBeats];
    let beatInBar = 0;
    pattern.forEach((beats, ni) => {
      const isBarLast = ni === pattern.length - 1;
      if (isLast) degree = 0;
      else if (isHalf && isBarLast) degree = 4;
      else {
        const pull = Math.sign(target - degree);
        const r = rand();
        if (r < mood.stepBias) degree += pull !== 0 && rand() < 0.7 ? pull : rand() < 0.5 ? 1 : -1;
        else degree += (rand() < 0.5 ? -1 : 1) * (2 + Math.floor(rand() * mood.leap));
        degree = Math.max(-2, Math.min(9, degree));
      }
      const pitch = degreePitch(tonic, params.mode, degree + 7);
      const marks: string[] = [];
      if (bar === 1 && ni === 0) marks.push(mood.dynamic, "slur-start");
      if (isLast) marks.push("slur-end");
      melody.push(makeNote([pitch], beats, bar, beatInBar, cursor, marks));
      beatInBar += beats;
      cursor += beats;
    });
  }

  const chordDegrees = (rootDeg: number) => [rootDeg, rootDeg + 2, rootDeg + 4];
  const accompaniment = (octaveShift: number): NoteEv[] => {
    const notes: NoteEv[] = [];
    let cur = 0;
    for (let bar = 1; bar <= params.bars; bar++) {
      const root = progression[(bar - 1) % progression.length] ?? 0;
      const degs = chordDegrees(root);
      const bassPitch = degreePitch(tonic, params.mode, root - 14 + octaveShift);
      const chordPitches = degs.map((d) =>
        degreePitch(tonic, params.mode, d - 7 + octaveShift),
      );
      if (mood.accompaniment === "held") {
        notes.push(makeNote([bassPitch, ...chordPitches.slice(1)], barBeats, bar, 0, cur,
          bar === 1 ? ["pedal-start"] : []));
        cur += barBeats;
      } else if (mood.accompaniment === "bass-chord") {
        const first = Math.min(1, barBeats / 3);
        const restBeats = barBeats - first;
        notes.push(makeNote([bassPitch], first, bar, 0, cur, ["pedal-start"]));
        cur += first;
        const chunks = Math.max(1, Math.round(restBeats / 0.5));
        for (let k = 0; k < chunks; k++) {
          const b = restBeats / chunks;
          const marks = k === chunks - 1 ? ["pedal-end"] : [];
          notes.push(makeNote(chordPitches.slice(0, 2), b, bar, first + k * b, cur, marks));
          cur += b;
        }
      } else {
        const seq = [bassPitch, ...chordPitches, chordPitches[1] as Pitch, chordPitches[0] as Pitch];
        const chunks = Math.max(2, Math.round(barBeats / 0.5));
        for (let k = 0; k < chunks; k++) {
          const b = barBeats / chunks;
          const p = seq[k % seq.length] as Pitch;
          const marks = k === 0 ? ["pedal-start"] : k === chunks - 1 ? ["pedal-end"] : [];
          notes.push(makeNote([p], b, bar, k * b, cur, marks));
          cur += b;
        }
      }
    }
    return notes;
  };

  const counterline = (): NoteEv[] => {
    const notes: NoteEv[] = [];
    let cur = 0;
    for (let bar = 1; bar <= params.bars; bar++) {
      const root = progression[(bar - 1) % progression.length] ?? 0;
      const degs = [root, root + 4, root + 2];
      const chunks = Math.max(1, Math.round(barBeats));
      for (let k = 0; k < chunks; k++) {
        const b = barBeats / chunks;
        const p = degreePitch(tonic, params.mode, (degs[k % degs.length] ?? 0) - 7);
        notes.push(makeNote([p], b, bar, k * b, cur));
        cur += b;
      }
    }
    return notes;
  };

  let staves: Staff[];
  if (params.ensemble === "旋律のみ") {
    staves = [{ clef: "treble", voices: [{ notes: melody }] }];
  } else if (params.ensemble === "二重奏") {
    staves = [
      { clef: "treble", voices: [{ notes: melody }] },
      { clef: "bass", voices: [{ notes: counterline() }] },
    ];
  } else if (params.ensemble === "弦楽四重奏風") {
    const inner = (shift: number): NoteEv[] => {
      const notes: NoteEv[] = [];
      let cur = 0;
      for (let bar = 1; bar <= params.bars; bar++) {
        const root = progression[(bar - 1) % progression.length] ?? 0;
        const p = degreePitch(tonic, params.mode, root + shift);
        notes.push(makeNote([p], barBeats, bar, 0, cur));
        cur += barBeats;
      }
      return notes;
    };
    staves = [
      { clef: "treble", voices: [{ notes: melody }] },
      { clef: "treble", voices: [{ notes: inner(2) }] },
      { clef: "bass", voices: [{ notes: inner(4 - 7) }] },
      { clef: "bass", voices: [{ notes: accompaniment(0).filter((n) => n.beatInBar === 0).map((n) => ({ ...n, beats: barBeats, durTok: beatsToDurTok(barBeats), pitches: n.pitches.slice(0, 1) })) }] },
    ];
  } else {
    staves = [
      { clef: "treble", voices: [{ notes: melody }] },
      { clef: "bass", voices: [{ notes: accompaniment(0) }] },
    ];
  }

  const score: Score = {
    title: `${params.mood}のフレーズ案${"ABC"[variantIdx] ?? ""}`,
    tonic,
    mode: params.mode,
    tuning: "septimal",
    time: params.time,
    tempo: params.tempo,
    staves,
  };
  const note = `${params.ensemble} / ${params.mood} / ${contourName}。${params.bars}小節、伴奏は${mood.accompaniment === "held" ? "保持和音" : mood.accompaniment === "bass-chord" ? "バスと和音の刻み" : "分散和音"}。種=${params.seed} で決定的に生成。`;
  return {
    label: `案${"ABC"[variantIdx] ?? variantIdx + 1}: ${contourName}`,
    note,
    dsl: scoreToDsl(score),
    score,
  };
}

export function generatePhrases(params: PhraseParams): PhraseCandidate[] {
  return [0, 1, 2].map((i) => generateOne(params, i));
}

// ---------------------------------------------------------------- examples

export const EXAMPLES: { name: string; note: string; dsl: string }[] = [
  {
    name: "動機案A ヘ長調",
    note: "「夜の窓辺」で選ばれた動機。明るさの残る夜。",
    dsl: `f4 [
[ a4 q pp slur-start , c5 h , barline ,
  bes4 q , a4 q , g4 q , barline ,
  a4 q , f4 q , a4 q , barline ,
  c5 h. slur-end , ] voice
1array treble-staff
[ [ f2 , c3 , ] cmn-raw chord h pedal-start ,
  [ f3 , a3 , ] cmn-raw chord q , barline ,
  [ bes2 , f3 , ] cmn-raw chord h ,
  [ bes2 , f3 , ] cmn-raw chord q , barline ,
  [ f2 , c3 , ] cmn-raw chord h ,
  [ f3 , a3 , ] cmn-raw chord q , barline ,
  [ c3 , g3 , ] cmn-raw chord h. pedal-end , ] voice
1array bass-staff
2array piano-staff 1array <score>
f4 >>tonic "major" >>mode { 3 4 } >>time
"動機案A" score-title
] with-tonic`,
  },
  {
    name: "動機案B ニ短調",
    note: "問いかけの強い、少し不安な夜。",
    dsl: `d4 [
[ d5 q. pp slur-start , c5 e , bes4 q , barline ,
  a4 h. , barline ,
  f4 q , a4 q , d5 q , barline ,
  cis5 h. slur-end , ] voice
1array treble-staff
[ [ d3 , a3 , ] cmn-raw chord h pedal-start ,
  [ d3 , f3 , ] cmn-raw chord q , barline ,
  [ bes2 , f3 , ] cmn-raw chord h. , barline ,
  [ d3 , a3 , ] cmn-raw chord h ,
  [ d3 , f3 , ] cmn-raw chord q , barline ,
  [ a2 , e3 , ] cmn-raw chord h. pedal-end , ] voice
1array bass-staff
2array piano-staff 1array <score>
d4 >>tonic "minor" >>mode { 3 4 } >>time
"動機案B" score-title
] with-tonic`,
  },
  {
    name: "動機案C イ短調・セプティマル",
    note: "7-limit の翳り。倍音七度が主音ペダルの上に残る。",
    dsl: `a4 [ septimal-tuning [
[ e5 h. pp slur-start , barline ,
  ees5 q , d5 q , c5 q , barline ,
  b4 h , a4 q , barline ,
  g4 h. slur-end , ] voice
1array treble-staff
[ [ a2 , e3 , ] cmn-raw chord h pedal-start ,
  [ a2 , c3 , ] cmn-raw chord q , barline ,
  [ a2 , e3 , ] cmn-raw chord h. , barline ,
  [ e2 , b2 , ] cmn-raw chord h ,
  [ a2 , e3 , ] cmn-raw chord q , barline ,
  [ a2 , e3 , ] cmn-raw chord h. pedal-end , ] voice
1array bass-staff
2array piano-staff 1array <score>
a4 >>tonic "minor" >>mode "septimal" >>tuning-name
{ 3 4 } >>time "動機案C" score-title
] with-tuning ] with-tonic`,
  },
  {
    name: "中間部案1 ニ短調 (展開の実例)",
    note: "動機を音階的に2度下げ、音階反転で答える。:: 定義と展開語の実例。",
    dsl: `f4 [
:: motive ( -- voice )
    [ a4 q pp slur-start , c5 h , barline ,
      b4 q , a4 q , g4 q , barline ,
      a4 q , f4 q , a4 q , barline ,
      c5 h. slur-end , ] voice ;
motive -2 diatonic-transpose-voice
motive 33 diatonic-invert-voice voice-append
1array treble-staff
[ d2 q pedal-start , [ f3 , a3 , ] cmn-raw chord e ,
  [ f3 , a3 , ] cmn-raw chord e , [ d3 , f3 , ] cmn-raw chord q pedal-end , barline ,
  g2 q pedal-start , [ bes2 , d3 , ] cmn-raw chord e ,
  [ bes2 , d3 , ] cmn-raw chord e , [ d3 , g3 , ] cmn-raw chord q pedal-end , barline ,
  d2 q pedal-start , [ f3 , a3 , ] cmn-raw chord e ,
  [ f3 , a3 , ] cmn-raw chord e , [ d3 , f3 , ] cmn-raw chord q pedal-end , barline ,
  a2 q pedal-start , [ cis3 , e3 , ] cmn-raw chord e ,
  [ cis3 , e3 , ] cmn-raw chord e , [ e3 , a3 , ] cmn-raw chord q pedal-end , barline ,
  d2 q pedal-start , [ f3 , a3 , ] cmn-raw chord e ,
  [ f3 , a3 , ] cmn-raw chord e , [ d3 , f3 , ] cmn-raw chord q pedal-end , barline ,
  g2 q pedal-start , [ b2 , d3 , ] cmn-raw chord e ,
  [ b2 , d3 , ] cmn-raw chord e , [ d3 , g3 , ] cmn-raw chord q pedal-end , barline ,
  f2 q pedal-start , [ a2 , c3 , ] cmn-raw chord e ,
  [ a2 , c3 , ] cmn-raw chord e , [ f3 , a3 , ] cmn-raw chord q pedal-end , barline ,
  d2 q pedal-start , [ f3 , a3 , ] cmn-raw chord h pedal-end , ] voice
1array bass-staff
2array piano-staff 1array <score>
f4 >>tonic "major" >>mode { 3 4 } >>time
"中間部案1" score-title
] with-tonic`,
  },
];

EXAMPLES.push({
  name: "打楽器デモ (キット+管弦楽)",
  note: "ドラムキットのグルーヴと管弦楽打楽器、ティンパニ。本名 kick と短縮語 bd の両著述、フラムとロール、1線譜の例。",
  dsl: `c4 [
[ [ kick , hihat-closed , ] cmn-raw chord e mf ,
  hihat-closed e , snare e , hihat-closed e ,
  [ kick , hihat-open , ] cmn-raw chord e ,
  hihat-closed e , snare e flam , hihat-closed e , barline ,
  bd q , sd q drum-roll , crash h , barline ,
  [ kick , crash , ] cmn-raw chord q , r q , snare q drag , r q , ] voice
1array percussion-staff
[ triangle q , r q , tamtam h , barline ,
  triangle q , r q , cymbal h , barline ,
  triangle q , r q , tamtam h , barline ,
  triangle q , r q , cymbal h , ] voice
1array percussion-1-staff
[ r w , barline ,
  c2 q timpani , g2 q timpani , c3 h timpani , barline ,
  r w , barline ,
  c2 q timpani , g2 q timpani , c3 h timpani , ] voice
1array bass-staff
3array <score>
c4 >>tonic "major" >>mode { 4 4 } >>time
"打楽器デモ" score-title
] with-tonic`,
});

export const SNIPPETS: { name: string; text: string }[] = [
  { name: "スラー句", text: "a4 q pp slur-start , c5 h , barline ,\n  bes4 q , a4 q , g4 q slur-end , barline ," },
  { name: "バス+和音の刻み", text: "f2 q pedal-start , [ a2 , c3 , ] cmn-raw chord e ,\n  [ a2 , c3 , ] cmn-raw chord e , [ f3 , a3 , ] cmn-raw chord q pedal-end , barline ," },
  { name: "分散和音", text: "f2 e pedal-start , c3 , a3 , c4 , a3 , f3 e pedal-end , barline ," },
  { name: "保持和音", text: "[ f2 , c3 , ] cmn-raw chord h pedal-start ,\n  [ f3 , a3 , ] cmn-raw chord q pedal-end , barline ," },
  { name: "半終止", text: "a4 q , f4 q , a4 q , barline ,\n  c5 h. , barline ," },
  { name: "完全終止", text: "bes4 q dim-start , a4 q , g4 q , barline ,\n  f4 h. dim-end pp , barline ," },
  { name: "装飾", text: "c5 h prall , barline ," },
  { name: "フェルマータ終止", text: "f4 h. fermata , barline ,\n  spacer h. , barline ," },
  { name: "ドラムグルーヴ", text: "[ kick , hihat-closed , ] cmn-raw chord e mf , hihat-closed e , snare e , hihat-closed e ,\n  [ kick , hihat-open , ] cmn-raw chord e , hihat-closed e , snare e flam , hihat-closed e , barline ," },
  { name: "管弦楽打楽器", text: "triangle q , r q , tamtam h , barline ," },
];
