// ABC記譜法 (ABC notation 2.1 の部分集合) の読み書き。
// 正本は Factor DSL で、ABC は Score を介して相互変換するもう一つの表記。
// 対応: ヘッダ (X/T/M/L/Q/K/V)、調号と小節内の臨時記号の効力、和音、
// 休符、連符 (3 / (p:q:r、付点リズム > <、タイ、スラー、強弱・装飾
// (!pp! . ~ H T など)、反復記号と括弧 (保持のみ、再生では繰り返さない)、
// 複数声部 (V: と %%score)、インラインフィールド [K:] [M:] [L:] [Q:] [V:] [P:]。
// 調律は %%factor-tuning ディレクティブで保持する (他のABCツールでは無視される)。
// コンマ指数 (comma-up/down) は !factor-comma:1,-1! 装飾で保持する
// (音符の各音高に対応する指数の並び。他のABCツールでは無視される想定)。
// 打楽器も同様に !factor-percussion:kick+hihat-closed! 装飾 + x で保持し、
// ロール/フラム/ドラッグ/ティンパニは !factor-roll! 等で保持する。
// 本体ABC出力の "^kick"x (注釈+スペーサ) も打楽器として読み取る。
// 打楽器段は V:n clef=percussion (1線は clef=percussion1)。
// 和音記号 "F"・装飾音 {..}・歌詞は DSL に対応物がないため、警告を出して落とす。

import {
  beatsToDurTok,
  beatsToFraction,
  keySignatureAlters,
  naturalSemi,
  percussionInstrument,
  pitchAlter,
  pitchName,
  type DslError,
  type NoteEv,
  type PercussionHead,
  type Pitch,
  type Score,
  type Staff,
  type StaffClef,
} from "./music";

export interface AbcParseResult {
  score: Score | null;
  errors: DslError[];
  warnings: string[];
}

export const ABC_TEMPLATE = `X:1
T:新しい曲
M:3/4
L:1/4
Q:1/4=56
K:F
%%factor-tuning septimal
V:1 clef=treble
V:2 clef=bass
%%score {1 2}
[V:1] !pp! (A c2 | _B A G | A F A | c3) |]
[V:2] !ped! F,, [A,,C,]/2 [A,,C,]/2 !ped-end! [F,A,] | !ped! _B,, [D,F,]/2 [D,F,]/2 !ped-end! [F,_B,] | !ped! F,, [A,,C,]/2 [A,,C,]/2 !ped-end! [F,A,] | !ped! C, [E,G,]/2 [E,G,]/2 !ped-end! [C,E,] |]
`;

export const ABC_SNIPPETS: { name: string; text: string }[] = [
  { name: "スラー句", text: "!pp! (A c2 | _B A G) |\n" },
  { name: "バス+和音の刻み", text: "!ped! F,, [A,,C,]/2 [A,,C,]/2 !ped-end! [F,A,] |\n" },
  { name: "分散和音", text: "!ped! F,,/2 C,/2 A,/2 C/2 A,/2 !ped-end! F,/2 |\n" },
  { name: "保持和音", text: "!ped! [F,,C,]2 [F,A,] !ped-end! |\n" },
  { name: "半終止", text: "A F A | c3 |\n" },
  { name: "完全終止", text: "!diminuendo(! _B A G | !diminuendo)! !pp! F3 |\n" },
  { name: "装飾", text: "!prall! c2 |\n" },
  { name: "フェルマータ終止", text: "!fermata! F3 | x3 |\n" },
];

const LETTER_IDX: Record<string, number> = {
  c: 0, d: 1, e: 2, f: 3, g: 4, a: 5, b: 6,
};

const DECORATION_MARKS: Record<string, string> = {
  pp: "pp", ppp: "pp", p: "piano", mp: "mp", mf: "mf",
  f: "forte", ff: "ff", fff: "ff", sfz: "sfz",
  staccato: "staccato", accent: "accent", tenuto: "tenuto",
  fermata: "fermata", prall: "prall", turn: "turn",
  mordent: "mordent", lowermordent: "mordent", uppermordent: "prall",
  trill: "trill", arpeggio: "arpeggio", glissando: "glissando",
  ped: "pedal-start", pedal: "pedal-start", sustainon: "pedal-start",
  "ped-end": "pedal-end", sustainoff: "pedal-end",
  "crescendo(": "cresc-start", "<(": "cresc-start",
  "crescendo)": "cresc-end", "<)": "cresc-end",
  "diminuendo(": "dim-start", ">(": "dim-start",
  "diminuendo)": "dim-end", ">)": "dim-end",
  roll: "turn", slide: "glissando",
};

const MODE_ALIASES: Record<string, string> = {
  "": "major", maj: "major", major: "major", ion: "major", ionian: "major",
  m: "minor", min: "minor", minor: "minor", aeo: "minor", aeolian: "minor",
  dor: "dorian", dorian: "dorian",
  phr: "phrygian", phrygian: "phrygian",
  lyd: "lydian", lydian: "lydian",
  mix: "mixolydian", mixolydian: "mixolydian",
  loc: "locrian", locrian: "locrian",
};

interface VoiceState {
  id: string;
  clef: StaffClef;
  clefExplicit: boolean;
  notes: NoteEv[];
  bar: number;
  cursor: number;
  barStart: number;
  accidentalMemory: Map<number, number>; // step -> alter (小節内)
  pendingMarks: string[];
  pendingComma: number[] | null;
  pendingPercussion: PercussionHead[] | null;
  lastNote: NoteEv | null;
  tupletRemaining: number;
  tupletFactor: number;
  brokenNextFactor: number | null;
  tiePending: boolean;
}

function newVoice(id: string): VoiceState {
  return {
    id,
    clef: "treble",
    clefExplicit: false,
    notes: [],
    bar: 1,
    cursor: 0,
    barStart: 0,
    accidentalMemory: new Map(),
    pendingMarks: [],
    pendingComma: null,
    pendingPercussion: null,
    lastNote: null,
    tupletRemaining: 0,
    tupletFactor: 1,
    brokenNextFactor: null,
    tiePending: false,
  };
}

export function parseAbc(src: string): AbcParseResult {
  const errors: DslError[] = [];
  const warningSet = new Set<string>();
  const warn = (msg: string) => warningSet.add(msg);
  const err = (line: number, message: string) =>
    errors.push({ message: `${line}行目: ${message}`, token: "" });

  let title = "";
  let scoreTime: [number, number] = [4, 4];
  let currentTime: [number, number] = [4, 4];
  let timeSet = false;
  let unitBeats: number | null = null; // L: を四分音符単位で
  let tempo = 72;
  let tempoSet = false;
  let tonic: Pitch = { step: 28, semi: 60 };
  let mode = "major";
  let keySet = false;
  let keyAlters = new Map<number, number>();
  let tuning = "septimal";
  let scoreGroups: string[][] | null = null;
  let bodyStarted = false;
  let currentVoiceId = "1";
  const voices = new Map<string, VoiceState>();
  const voiceOrder: string[] = [];

  const ensureVoice = (id: string): VoiceState => {
    let v = voices.get(id);
    if (!v) {
      v = newVoice(id);
      voices.set(id, v);
      voiceOrder.push(id);
    }
    return v;
  };
  const cur = (): VoiceState => ensureVoice(currentVoiceId);
  const barBeats = () => currentTime[0] * (4 / currentTime[1]);
  const unit = () =>
    unitBeats ?? (barBeats() < 3 ? 0.25 : 0.5); // L: 省略時の既定 (ABC標準)

  const parseMeter = (value: string, line: number): [number, number] | null => {
    const v = value.trim();
    if (v === "C") return [4, 4];
    if (v === "C|") return [2, 2];
    if (v.toLowerCase() === "none") {
      warn("M:none (拍子なし) は 4/4 として扱います");
      return [4, 4];
    }
    const m = /^(\d+)\s*\/\s*(\d+)$/.exec(v);
    if (!m) {
      err(line, `拍子 M:${value} を解釈できません`);
      return null;
    }
    return [Number(m[1]), Number(m[2])];
  };

  const parseUnit = (value: string, line: number): number | null => {
    const m = /^(\d+)\s*\/\s*(\d+)$/.exec(value.trim());
    if (!m) {
      err(line, `単位音価 L:${value} を解釈できません`);
      return null;
    }
    return (Number(m[1]) / Number(m[2])) * 4;
  };

  const parseTempo = (value: string, line: number): number | null => {
    const v = value.replace(/"[^"]*"/g, "").trim();
    const m = /^(\d+)\s*\/\s*(\d+)\s*=\s*(\d+(?:\.\d+)?)$/.exec(v);
    if (m) {
      const beatQuarters = (Number(m[1]) / Number(m[2])) * 4;
      return Math.round(Number(m[3]) * beatQuarters);
    }
    const bare = /^(\d+(?:\.\d+)?)$/.exec(v);
    if (bare) return Math.round(Number(bare[1]) * unit());
    if (v === "") return null; // Q:"Allegro" のような文字だけの指定
    err(line, `テンポ Q:${value} を解釈できません`);
    return null;
  };

  const parseKey = (
    value: string,
    line: number,
  ): { tonic: Pitch; mode: string; alters: Map<number, number>; clef?: string } | null => {
    let v = value.trim();
    let clef: string | undefined;
    const clefMatch = /clef\s*=\s*(\w+)/.exec(v);
    if (clefMatch) {
      clef = clefMatch[1];
      v = v.replace(clefMatch[0], "").trim();
    }
    v = v.replace(/\b(transpose|stafflines|middle|octave)\s*=\s*\S+/g, "").trim();
    if (v.toLowerCase() === "none" || v === "") {
      return { tonic: { step: 28, semi: 60 }, mode: "major", alters: new Map(), clef };
    }
    const m = /^([A-G])(#|b)?\s*(.*)$/.exec(v);
    if (!m) {
      err(line, `調 K:${value} を解釈できません`);
      return null;
    }
    const letter = (m[1] ?? "C").toLowerCase();
    const idx = LETTER_IDX[letter] ?? 0;
    const alter = m[2] === "#" ? 1 : m[2] === "b" ? -1 : 0;
    const step = 28 + idx;
    const keyTonic: Pitch = { step, semi: naturalSemi(step) + alter };
    const rest = (m[3] ?? "").trim();
    const modeWord = (/^[A-Za-z]+/.exec(rest)?.[0] ?? "").toLowerCase();
    const keyMode = MODE_ALIASES[modeWord];
    if (keyMode === undefined) {
      err(line, `調 K:${value} の旋法「${modeWord}」が不明です`);
      return null;
    }
    const alters = keySignatureAlters(keyTonic, keyMode);
    // K:D ^f =c のような明示的な調号の上書き
    for (const tok of rest.split(/\s+/)) {
      const am = /^(\^|_|=)([a-g])$/i.exec(tok);
      if (am) {
        const aIdx = LETTER_IDX[(am[2] ?? "c").toLowerCase()] ?? 0;
        alters.set(aIdx, am[1] === "^" ? 1 : am[1] === "_" ? -1 : 0);
      }
    }
    return { tonic: keyTonic, mode: keyMode, alters, clef };
  };

  const applyClef = (voice: VoiceState, clefWord: string, line: number) => {
    const c = clefWord.toLowerCase();
    if (c.startsWith("treble") || c === "g" || c.startsWith("violin")) {
      voice.clef = "treble";
      voice.clefExplicit = true;
    } else if (c.startsWith("bass") || c === "f") {
      voice.clef = "bass";
      voice.clefExplicit = true;
    } else if (c === "percussion1" || c === "perc1") {
      voice.clef = "percussion-1";
      voice.clefExplicit = true;
    } else if (c.startsWith("perc")) {
      voice.clef = "percussion";
      voice.clefExplicit = true;
    } else if (c.startsWith("alto") || c.startsWith("tenor")) {
      warn(`${line}行目: 音部記号 ${clefWord} はト音記号として扱います`);
      voice.clef = "treble";
      voice.clefExplicit = true;
    }
  };

  const addPending = (voice: VoiceState, mark: string) => {
    if (!voice.pendingMarks.includes(mark)) voice.pendingMarks.push(mark);
  };

  // ---- 音符の生成 ------------------------------------------------------
  const pushNote = (
    voice: VoiceState,
    pitches: Pitch[],
    beats: number,
    opts: { rest?: boolean; spacer?: boolean } = {},
  ): NoteEv => {
    const marks = [...voice.pendingMarks];
    voice.pendingMarks = [];
    if (voice.pendingComma) {
      const commas = voice.pendingComma;
      pitches.forEach((pitch, idx) => {
        const comma = commas[idx] ?? commas[0] ?? 0;
        if (comma !== 0) pitch.comma = comma;
      });
      voice.pendingComma = null;
    }
    const percussion = voice.pendingPercussion ?? undefined;
    voice.pendingPercussion = null;
    if (
      voice.tiePending &&
      (pitches.length > 0 || (percussion?.length ?? 0) > 0) &&
      !marks.includes("tie-end")
    )
      marks.push("tie-end");
    voice.tiePending = false;
    const note: NoteEv = {
      pitches,
      ...(percussion && percussion.length > 0 ? { percussion } : {}),
      rest: opts.rest ?? (pitches.length === 0 && !percussion?.length),
      spacer: opts.spacer ?? false,
      beats,
      durTok: beatsToDurTok(beats),
      marks,
      bar: voice.bar,
      beatInBar: voice.cursor - voice.barStart,
      startBeat: voice.cursor,
    };
    voice.notes.push(note);
    voice.cursor += beats;
    voice.lastNote = note;
    return note;
  };

  const durationFactor = (voice: VoiceState): number => {
    let f = 1;
    if (voice.tupletRemaining > 0) {
      f *= voice.tupletFactor;
      voice.tupletRemaining--;
    }
    if (voice.brokenNextFactor !== null) {
      f *= voice.brokenNextFactor;
      voice.brokenNextFactor = null;
    }
    return f;
  };

  // 位置 i から音価の倍率 (2, /2, 3/2, // など) を読む
  const readDuration = (
    s: string,
    i: number,
  ): { ratio: number; next: number } => {
    const m = /^(\d*)(\/*)(\d*)/.exec(s.slice(i));
    if (!m || (m[1] === "" && m[2] === "" && m[3] === ""))
      return { ratio: 1, next: i };
    const num = m[1] ? Number(m[1]) : 1;
    let den = 1;
    if (m[2]) den = m[3] ? Number(m[3]) : Math.pow(2, m[2].length);
    else if (m[3]) den = Number(m[3]);
    return { ratio: num / den, next: i + m[0].length };
  };

  // 位置 i から1音 (臨時記号+音名+オクターブ) を読む。音でなければ null。
  const readPitch = (
    voice: VoiceState,
    s: string,
    i: number,
    line: number,
  ): { pitch: Pitch; next: number } | null => {
    let j = i;
    let explicit: number | null = null;
    if (s.startsWith("^^", j)) { explicit = 2; j += 2; }
    else if (s.startsWith("__", j)) { explicit = -2; j += 2; }
    else if (s[j] === "^") { explicit = 1; j++; }
    else if (s[j] === "_") { explicit = -1; j++; }
    else if (s[j] === "=") { explicit = 0; j++; }
    if (s[j] === "/" && explicit !== null) {
      err(line, "微分音の臨時記号には対応していません");
      return null;
    }
    const letter = s[j] ?? "";
    if (!/[A-Ga-g]/.test(letter)) return null;
    j++;
    const idx = LETTER_IDX[letter.toLowerCase()] ?? 0;
    let octave = letter === letter.toUpperCase() ? 4 : 5;
    while (s[j] === "'") { octave++; j++; }
    while (s[j] === ",") { octave--; j++; }
    const step = octave * 7 + idx;
    let alter: number;
    if (explicit !== null) {
      alter = explicit;
      voice.accidentalMemory.set(step, alter);
    } else if (voice.accidentalMemory.has(step)) {
      alter = voice.accidentalMemory.get(step) ?? 0;
    } else {
      alter = keyAlters.get(idx) ?? 0;
    }
    return { pitch: { step, semi: naturalSemi(step) + alter }, next: j };
  };

  const endBar = (voice: VoiceState, repeatStart: boolean, repeatEnd: boolean) => {
    if (repeatEnd && voice.lastNote && !voice.lastNote.marks.includes("repeat-end"))
      voice.lastNote.marks.push("repeat-end");
    const atVeryStart = voice.notes.length === 0 && voice.cursor === 0;
    if (!atVeryStart) {
      voice.bar++;
      voice.barStart = voice.cursor;
    }
    voice.accidentalMemory.clear();
    if (repeatStart) addPending(voice, "repeat-start");
  };

  // ---- 本文の字句解析 --------------------------------------------------
  const parseBody = (s: string, line: number) => {
    bodyStarted = true;
    let i = 0;
    while (i < s.length) {
      const c = s[i] ?? "";
      if (/\s/.test(c)) { i++; continue; }
      const voice = cur();

      if (c === "%") break; // 行コメント
      if (c === "\\") { i++; continue; } // 行継続

      // 小節線・反復記号
      const barMatch = /^(\[:|:\|:|::|:\||\|:|:\]|\|\]|\[\||\|\||\|)/.exec(s.slice(i));
      if (barMatch) {
        const tok = barMatch[1] ?? "|";
        i += tok.length;
        let volta: string | null = null;
        const digit = /^[0-9]/.exec(s.slice(i));
        if (digit && (tok === "|" || tok === ":|" || tok === "||")) {
          volta = digit[0];
          i++;
        }
        endBar(
          voice,
          tok === "|:" || tok === ":|:" || tok === "::",
          tok === ":|" || tok === ":|:" || tok === "::" || tok === ":]",
        );
        if (volta) addPending(voice, `volta:${volta}`);
        continue;
      }
      if (c === ":") { i++; continue; }

      // インラインフィールド / 括弧 / 和音
      if (c === "[") {
        const field = /^\[([A-Za-z]):([^\]]*)\]/.exec(s.slice(i));
        if (field) {
          handleField(field[1] ?? "", field[2] ?? "", line, true);
          i += field[0].length;
          continue;
        }
        const ending = /^\[(\d)/.exec(s.slice(i));
        if (ending) {
          addPending(voice, `volta:${ending[1]}`);
          i += ending[0].length;
          continue;
        }
        const close = s.indexOf("]", i);
        if (close < 0) {
          err(line, "和音 [ が閉じていません");
          break;
        }
        const inner = s.slice(i + 1, close);
        const pitches: Pitch[] = [];
        let j = 0;
        while (j < inner.length) {
          if (/\s/.test(inner[j] ?? "")) { j++; continue; }
          const p = readPitch(voice, inner, j, line);
          if (!p) { j++; continue; } // 和音内の音価・タイ等は読み飛ばす
          pitches.push(p.pitch);
          j = readDuration(inner, p.next).next;
          if (inner[j] === "-") j++;
        }
        i = close + 1;
        const dur = readDuration(s, i);
        i = dur.next;
        if (pitches.length === 0) {
          err(line, "空の和音 [] があります");
          continue;
        }
        pushNote(voice, pitches, unit() * dur.ratio * durationFactor(voice));
        continue;
      }
      if (c === "]") { i++; continue; }

      // 連符 / スラー開始
      if (c === "(") {
        const tup = /^\((\d+)(?::(\d*))?(?::(\d*))?/.exec(s.slice(i));
        if (tup) {
          const p = Number(tup[1]);
          const defaults: Record<number, number> = {
            2: 3, 3: 2, 4: 3, 5: 4, 6: 4, 7: 6, 8: 6, 9: 8,
          };
          const q = tup[2] ? Number(tup[2]) : (defaults[p] ?? p - 1);
          const r = tup[3] ? Number(tup[3]) : p;
          voice.tupletFactor = q / p;
          voice.tupletRemaining = r;
          i += tup[0].length;
        } else {
          addPending(voice, "slur-start");
          i++;
        }
        continue;
      }
      if (c === ")") {
        if (voice.lastNote && !voice.lastNote.marks.includes("slur-end"))
          voice.lastNote.marks.push("slur-end");
        i++;
        continue;
      }

      // 装飾音 {..} は保持できない
      if (c === "{") {
        const close = s.indexOf("}", i);
        if (close < 0) {
          err(line, "装飾音 { が閉じていません");
          break;
        }
        warn("装飾音 {..} はDSL変換で保持されません");
        i = close + 1;
        continue;
      }

      // 和音記号・注釈 ".."
      if (c === '"') {
        const close = s.indexOf('"', i + 1);
        if (close < 0) {
          err(line, '引用符 " が閉じていません');
          break;
        }
        const text = s.slice(i + 1, close);
        if (/^[~^_<>@]/.test(text)) {
          const body = text.slice(1).toLowerCase();
          const inst = percussionInstrument(body);
          if (inst) {
            voice.pendingPercussion = [
              ...(voice.pendingPercussion ?? []),
              { instrument: inst },
            ];
          } else if (body.includes("rit")) addPending(voice, "ritardando");
          else if (body.includes("a tempo")) addPending(voice, "ritardando-end");
          else if (body.includes("accel")) addPending(voice, "accel");
          else warn("注釈はDSL変換で保持されません (rit. / a tempo / accel. のみ保持)");
        } else {
          warn('和音記号 "F" などはDSL変換で保持されません');
        }
        i = close + 1;
        continue;
      }

      // 装飾 !..! / +..+
      if (c === "!" || c === "+") {
        const close = s.indexOf(c, i + 1);
        if (close < 0) {
          err(line, `装飾 ${c}..${c} が閉じていません`);
          break;
        }
        const name = s.slice(i + 1, close).toLowerCase();
        const commaMatch = /^factor-comma:(-?\d+(?:,-?\d+)*)$/.exec(name);
        const percMatch = /^factor-percussion:(.+)$/.exec(name);
        const mark = DECORATION_MARKS[name];
        if (commaMatch)
          voice.pendingComma = (commaMatch[1] ?? "0").split(",").map(Number);
        else if (percMatch) {
          const heads: PercussionHead[] = [];
          for (const part of (percMatch[1] ?? "").split("+")) {
            const [word, pos] = part.split("@");
            const inst = word ? percussionInstrument(word) : null;
            if (inst)
              heads.push({
                instrument: inst,
                ...(pos !== undefined && /^-?\d+$/.test(pos)
                  ? { position: Number(pos) }
                  : {}),
              });
            else warn(`装飾 !${name}! の楽器 ${part} が不明です`);
          }
          if (heads.length > 0) voice.pendingPercussion = heads;
        } else if (name === "factor-roll") addPending(voice, "roll");
        else if (name === "factor-flam") addPending(voice, "flam");
        else if (name === "factor-drag") addPending(voice, "drag");
        else if (name === "factor-timpani")
          addPending(voice, "instrument:timpani");
        else if (mark) addPending(voice, mark);
        else warn(`装飾 !${name}! には対応していないため落とします`);
        i = close + 1;
        continue;
      }

      // 一文字装飾
      if (c === ".") { addPending(voice, "staccato"); i++; continue; }
      if (c === "~") { addPending(voice, "turn"); i++; continue; }
      if (c === "H") { addPending(voice, "fermata"); i++; continue; }
      if (c === "T") { addPending(voice, "trill"); i++; continue; }
      if (c === "M") { addPending(voice, "mordent"); i++; continue; }
      if (c === "P") { addPending(voice, "prall"); i++; continue; }
      if (c === "L") { addPending(voice, "accent"); i++; continue; }
      if (c === "u" || c === "v" || c === "O" || c === "S") {
        warn(`装飾 ${c} (弓・セーニョ等) は落とします`);
        i++;
        continue;
      }

      // 付点リズム > <
      if (c === ">" || c === "<") {
        let n = 0;
        while (s[i] === c) { n++; i++; }
        const long = 2 - Math.pow(2, -n);
        const short = Math.pow(2, -n);
        const prevFactor = c === ">" ? long : short;
        const nextFactor = c === ">" ? short : long;
        if (voice.lastNote) {
          const delta = voice.lastNote.beats * (prevFactor - 1);
          voice.lastNote.beats *= prevFactor;
          voice.lastNote.durTok = beatsToDurTok(voice.lastNote.beats);
          voice.cursor += delta;
        }
        voice.brokenNextFactor = nextFactor;
        continue;
      }

      // タイ
      if (c === "-") {
        if (voice.lastNote && !voice.lastNote.marks.includes("tie-start"))
          voice.lastNote.marks.push("tie-start");
        voice.tiePending = true;
        i++;
        continue;
      }

      if (c === "&") {
        warn("声部の重ね書き & には対応していません");
        i++;
        continue;
      }
      if (c === "y" || c === "Y") { i++; continue; } // 組版用スペーサ

      // 休符
      if (c === "z" || c === "x") {
        const dur = readDuration(s, i + 1);
        i = dur.next;
        const hasPercussion = (voice.pendingPercussion?.length ?? 0) > 0;
        pushNote(voice, [], unit() * dur.ratio * durationFactor(voice), {
          rest: c === "z" && !hasPercussion,
          spacer: c === "x" && !hasPercussion,
        });
        continue;
      }
      if (c === "Z" || c === "X") {
        const dur = readDuration(s, i + 1);
        i = dur.next;
        const measures = Math.max(1, Math.round(dur.ratio));
        const bb = barBeats();
        for (let k = 0; k < measures; k++) {
          const note: NoteEv = {
            pitches: [],
            rest: c === "Z",
            spacer: c === "X",
            beats: bb,
            durTok: beatsToDurTok(bb),
            marks: k === 0 ? [...voice.pendingMarks] : [],
            bar: voice.bar + k,
            beatInBar: 0,
            startBeat: voice.cursor + k * bb,
          };
          voice.notes.push(note);
          voice.lastNote = note;
        }
        voice.pendingMarks = [];
        voice.cursor += measures * bb;
        voice.bar += measures - 1;
        voice.barStart = voice.cursor - bb;
        continue;
      }

      // 単音
      const p = readPitch(voice, s, i, line);
      if (p) {
        const dur = readDuration(s, p.next);
        i = dur.next;
        pushNote(voice, [p.pitch], unit() * dur.ratio * durationFactor(voice));
        continue;
      }

      err(line, `解釈できない文字「${c}」があります`);
      i++;
    }
  };

  // ---- フィールド ------------------------------------------------------
  function handleField(
    field: string,
    value: string,
    line: number,
    inline: boolean,
  ): void {
    const v = value.trim();
    switch (field) {
      case "T":
        if (!bodyStarted && !title) title = v;
        else if (!bodyStarted) title = `${title} ${v}`;
        break;
      case "M": {
        const m = parseMeter(v, line);
        if (m) {
          currentTime = m;
          if (!bodyStarted || !timeSet) {
            scoreTime = m;
            timeSet = true;
          } else {
            warn("途中の拍子変更は小節線の位置としてのみ反映されます");
          }
        }
        break;
      }
      case "L": {
        const u = parseUnit(v, line);
        if (u !== null) unitBeats = u;
        break;
      }
      case "Q": {
        const t = parseTempo(v, line);
        if (t !== null) {
          if (!bodyStarted || !tempoSet) {
            tempo = t;
            tempoSet = true;
          } else {
            addPending(cur(), `tempo:${t}`);
          }
        }
        break;
      }
      case "K": {
        const k = parseKey(v, line);
        if (k) {
          keyAlters = k.alters;
          for (const voice of voices.values()) voice.accidentalMemory.clear();
          if (!bodyStarted || !keySet) {
            tonic = k.tonic;
            mode = k.mode;
            keySet = true;
          }
          if (k.clef) applyClef(cur(), k.clef, line);
        }
        break;
      }
      case "V": {
        const idMatch = /^(\S+)\s*(.*)$/.exec(v);
        if (!idMatch) break;
        const id = idMatch[1] ?? "1";
        let rest = idMatch[2] ?? "";
        const voice = ensureVoice(id);
        const clefMatch = /clef\s*=\s*(\w+)/.exec(rest);
        if (clefMatch) applyClef(voice, clefMatch[1] ?? "", line);
        else {
          const bare = /\b(treble|bass|alto|tenor)\b/.exec(rest);
          if (bare) applyClef(voice, bare[1] ?? "", line);
        }
        if (/transpose\s*=/.test(rest))
          warn("V: の transpose (移調楽器) には対応していません");
        currentVoiceId = id;
        // key=value と引用文字列を取り除いて残りがあれば本文として読む
        rest = rest
          .replace(/\w+\s*=\s*"[^"]*"/g, "")
          .replace(/\w+\s*=\s*\S+/g, "")
          .replace(/"[^"]*"/g, "")
          .replace(/\b(treble|bass|alto|tenor)\b/g, "")
          .trim();
        if (rest && (bodyStarted || inline)) parseBody(rest, line);
        break;
      }
      case "P":
        if (bodyStarted || inline) addPending(cur(), `rehearsal:${v}`);
        break;
      case "w":
      case "W":
        warn("歌詞 (w:/W:) はDSL変換で保持されません");
        break;
      case "X":
      case "C":
      case "R":
      case "O":
      case "S":
      case "Z":
      case "N":
      case "H":
      case "B":
      case "D":
      case "F":
      case "G":
      case "I":
        break; // 書誌情報などは読み飛ばす
      default:
        warn(`フィールド ${field}: には対応していないため読み飛ばします`);
    }
  }

  const parseScoreDirective = (value: string) => {
    // %%score {1 2} / {(1 2) (3 4)} / 1 2 3: 括弧内は同一五線の複数声部
    const groups: string[][] = [];
    const tokens = value.match(/\(|\)|\{|\}|\[|\]|[^\s(){}[\]]+/g) ?? [];
    let current: string[] | null = null;
    for (const tok of tokens) {
      if (tok === "(") current = [];
      else if (tok === ")") {
        if (current && current.length > 0) groups.push(current);
        current = null;
      } else if (tok === "{" || tok === "}" || tok === "[" || tok === "]") {
        continue;
      } else if (current) current.push(tok);
      else groups.push([tok]);
    }
    if (current && current.length > 0) groups.push(current);
    if (groups.length > 0) scoreGroups = groups;
  };

  const lines = src.split(/\r?\n/);
  for (let li = 0; li < lines.length; li++) {
    const raw = lines[li] ?? "";
    const line = li + 1;
    const trimmed = raw.trim();
    if (trimmed === "") continue;
    if (trimmed.startsWith("%%")) {
      const directive = /^%%(\S+)\s*(.*)$/.exec(trimmed);
      const name = (directive?.[1] ?? "").replace(/:$/, "");
      const value = directive?.[2] ?? "";
      if (name === "score") parseScoreDirective(value);
      else if (name === "factor-tuning") tuning = value.trim() || tuning;
      continue;
    }
    if (trimmed.startsWith("%")) continue;
    const fieldMatch = /^([A-Za-z]):\s?(.*)$/.exec(raw);
    if (fieldMatch) {
      const field = fieldMatch[1] ?? "";
      if (field === "X" && bodyStarted) {
        warn("複数の曲 (X:) があるため、最初の1曲だけを読み込みます");
        break;
      }
      handleField(field, fieldMatch[2] ?? "", line, false);
      continue;
    }
    parseBody(raw, line);
  }

  // ---- Score へ組み立てる ----------------------------------------------
  const usedVoices = voiceOrder
    .map((id) => voices.get(id))
    .filter((v): v is VoiceState => !!v && v.notes.length > 0);
  if (usedVoices.length === 0 && errors.length === 0)
    errors.push({ message: "音符が見つかりません。K: の後に本文を書いてください", token: "" });
  if (errors.length > 0)
    return { score: null, errors, warnings: [...warningSet] };

  const byId = new Map(usedVoices.map((v) => [v.id, v]));
  const staves: Staff[] = [];
  const placed = new Set<string>();
  const pushStaff = (group: VoiceState[]) => {
    const first = group[0];
    if (!first) return;
    staves.push({
      clef: first.clef,
      voices: group.map((v) => ({ notes: v.notes })),
    });
    for (const v of group) placed.add(v.id);
  };
  const groups = scoreGroups as string[][] | null;
  if (groups) {
    for (const group of groups) {
      const members = group
        .map((id) => byId.get(id))
        .filter((v): v is VoiceState => !!v);
      if (members.length > 0) pushStaff(members);
    }
  }
  for (const v of usedVoices) if (!placed.has(v.id)) pushStaff([v]);

  const score: Score = {
    title,
    tonic,
    mode,
    tuning,
    time: scoreTime,
    tempo,
    staves,
  };
  return { score, errors, warnings: [...warningSet] };
}

// ------------------------------------------------------------------ 出力

function abcKeyName(score: Score): string {
  const name = pitchName(score.tonic).replace(/\d+$/, "");
  const m = /^([a-g])(isis|eses|is|es)?$/.exec(name);
  if (!m) return "C";
  const letter = (m[1] ?? "c").toUpperCase();
  const acc =
    m[2] === "is" ? "#" : m[2] === "es" ? "b" : m[2] === "isis" ? "##" : m[2] === "eses" ? "bb" : "";
  const suffix =
    score.mode === "major" ? ""
    : score.mode === "minor" ? "min"
    : score.mode === "dorian" ? "dor"
    : score.mode === "phrygian" ? "phr"
    : score.mode === "lydian" ? "lyd"
    : score.mode === "mixolydian" ? "mix"
    : score.mode === "locrian" ? "loc"
    : "";
  return `${letter}${acc}${suffix}`;
}

function abcDuration(beats: number): string {
  const [num, den] = beatsToFraction(beats);
  if (den === 1) return num === 1 ? "" : String(num);
  if (num === 1) return `/${den}`;
  return `${num}/${den}`;
}

function abcPitch(
  p: Pitch,
  keyAlters: Map<number, number>,
  memory: Map<number, number>,
): string {
  const idx = ((p.step % 7) + 7) % 7;
  const octave = Math.floor(p.step / 7);
  const alter = pitchAlter(p);
  const letter = "CDEFGAB"[idx] ?? "C";
  let acc = "";
  const effective = memory.get(p.step) ?? keyAlters.get(idx) ?? 0;
  if (alter !== effective) {
    acc = alter === 1 ? "^" : alter === 2 ? "^^" : alter === -1 ? "_" : alter === -2 ? "__" : "=";
    memory.set(p.step, alter);
  }
  if (octave <= 4) return `${acc}${letter}${",".repeat(4 - octave)}`;
  return `${acc}${letter.toLowerCase()}${"'".repeat(octave - 5)}`;
}

const MARK_TO_DECORATION: Record<string, string> = {
  pp: "!pp!", piano: "!p!", p: "!p!", mp: "!mp!", mf: "!mf!",
  forte: "!f!", f: "!f!", ff: "!ff!", sfz: "!sfz!",
  "pedal-start": "!ped!", "pedal-end": "!ped-end!",
  "cresc-start": "!crescendo(!", "cresc-end": "!crescendo)!",
  "dim-start": "!diminuendo(!", "dim-end": "!diminuendo)!",
  fermata: "!fermata!", prall: "!prall!", turn: "!turn!",
  mordent: "!mordent!", trill: "!trill!", staccato: "!staccato!",
  accent: "!accent!", tenuto: "!tenuto!", arpeggio: "!arpeggio!",
  glissando: "!glissando!",
  ritardando: '"^rit."', "ritardando-end": '"^a tempo"',
  accel: '"^accel."', "accel-end": '"^a tempo"',
};

function abcNote(
  n: NoteEv,
  _score: Score,
  keyAlters: Map<number, number>,
  memory: Map<number, number>,
): string {
  const before: string[] = [];
  let slurStart = false;
  let slurEnd = false;
  let tie = false;
  for (const mark of n.marks) {
    if (mark.startsWith("rehearsal:")) before.push(`[P:${mark.slice(10)}]`);
    else if (mark.startsWith("tempo:")) {
      const t = Number(mark.slice(6));
      if (t) before.push(`[Q:1/4=${t}]`);
    } else if (mark === "roll") before.push("!factor-roll!");
    else if (mark === "flam") before.push("!factor-flam!");
    else if (mark === "drag") before.push("!factor-drag!");
    else if (mark === "instrument:timpani") before.push("!factor-timpani!");
    else if (mark === "slur-start") slurStart = true;
    else if (mark === "slur-end") slurEnd = true;
    else if (mark === "tie-start") tie = true;
    else if (mark === "tie-end" || mark === "repeat-start" || mark === "repeat-end" || mark.startsWith("volta:")) {
      // 小節線・括弧として別に処理する
    } else if (MARK_TO_DECORATION[mark]) before.push(MARK_TO_DECORATION[mark]);
  }
  if (n.pitches.some((p) => (p.comma ?? 0) !== 0))
    before.push(
      `!factor-comma:${n.pitches.map((p) => p.comma ?? 0).join(",")}!`,
    );
  if ((n.percussion?.length ?? 0) > 0)
    before.push(
      `!factor-percussion:${(n.percussion ?? [])
        .map(
          (h) =>
            h.instrument +
            (h.position !== undefined ? `@${h.position}` : ""),
        )
        .join("+")}!`,
    );
  let body: string;
  if (n.spacer) body = `x${abcDuration(n.beats)}`;
  else if ((n.percussion?.length ?? 0) > 0 && n.pitches.length === 0)
    body = `x${abcDuration(n.beats)}`;
  else if (n.rest || n.pitches.length === 0) body = `z${abcDuration(n.beats)}`;
  else if (n.pitches.length === 1)
    body = `${abcPitch(n.pitches[0] as Pitch, keyAlters, memory)}${abcDuration(n.beats)}`;
  else
    body = `[${n.pitches.map((p) => abcPitch(p, keyAlters, memory)).join("")}]${abcDuration(n.beats)}`;
  return `${before.join(" ")}${before.length ? " " : ""}${slurStart ? "(" : ""}${body}${tie ? "-" : ""}${slurEnd ? ")" : ""}`;
}

export function scoreToAbc(score: Score): string {
  const keyAlters = keySignatureAlters(score.tonic, score.mode);
  const voiceIds: { id: number; clef: string; notes: NoteEv[] }[] = [];
  const staffGroups: string[] = [];
  let nextId = 1;
  for (const staff of score.staves) {
    const ids: number[] = [];
    for (const voice of staff.voices) {
      voiceIds.push({ id: nextId, clef: staff.clef, notes: voice.notes });
      ids.push(nextId);
      nextId++;
    }
    staffGroups.push(
      ids.length === 1 ? String(ids[0]) : `(${ids.join(" ")})`,
    );
  }

  const out: string[] = [
    "X:1",
    ...(score.title ? [`T:${score.title}`] : []),
    `M:${score.time[0]}/${score.time[1]}`,
    "L:1/4",
    `Q:1/4=${score.tempo}`,
    `K:${abcKeyName(score)}`,
    `%%factor-tuning ${score.tuning}`,
  ];
  for (const v of voiceIds)
    out.push(
      `V:${v.id} clef=${v.clef === "percussion-1" ? "percussion1" : v.clef}`,
    );
  if (voiceIds.length > 1) {
    out.push(
      score.staves.length === 2
        ? `%%score {${staffGroups.join(" ")}}`
        : `%%score ${staffGroups.join(" ")}`,
    );
  }

  for (const v of voiceIds) {
    const bars = new Map<number, NoteEv[]>();
    for (const n of v.notes) {
      const arr = bars.get(n.bar) ?? [];
      arr.push(n);
      bars.set(n.bar, arr);
    }
    const barNums = [...bars.keys()].sort((a, b) => a - b);
    const barTexts: string[] = [];
    barNums.forEach((bar, bi) => {
      const notes = bars.get(bar) ?? [];
      const memory = new Map<number, number>();
      const volta = notes[0]?.marks.find((m) => m.startsWith("volta:"));
      const prefix = volta ? `[${volta.slice(6)} ` : "";
      const text = notes.map((n) => abcNote(n, score, keyAlters, memory)).join(" ");
      const repeatStart = notes[0]?.marks.includes("repeat-start") ?? false;
      const repeatEnd =
        notes[notes.length - 1]?.marks.includes("repeat-end") ?? false;
      const nextNotes = bars.get(barNums[bi + 1] ?? -1) ?? [];
      const nextRepeatStart = nextNotes[0]?.marks.includes("repeat-start") ?? false;
      let separator: string;
      if (bi === barNums.length - 1) separator = repeatEnd ? ":|]" : "|]";
      else if (repeatEnd && nextRepeatStart) separator = ":|:";
      else if (repeatEnd) separator = ":|";
      else if (nextRepeatStart) separator = "|:";
      else separator = "|";
      const opening = bi === 0 && repeatStart ? "|: " : "";
      barTexts.push(`${opening}${prefix}${text} ${separator}`);
    });
    // 4小節ごとに改行
    const lines: string[] = [];
    for (let i = 0; i < barTexts.length; i += 4)
      lines.push(barTexts.slice(i, i + 4).join(" "));
    out.push(`[V:${v.id}] ${lines.join("\n")}`);
  }
  return `${out.join("\n")}\n`;
}
