// Push 純粋ロジックと DSL 往復不変条件のテスト (bun test)。
// 設計 PUSH-TAB-DESIGN.md の確定15項目のうち、自動検証できるものを覆う。

import { describe, expect, test } from "bun:test";
import {
  parseDsl,
  parsePitchToken,
  pitchName,
  ratioFor,
  scoreToDsl,
  type Pitch,
  type Score,
} from "./music";
import { parseAbc, scoreToAbc } from "./abc";
import { scoreToEvents } from "./audio";
import {
  appendSequence,
  appendToVoice,
  buildPushGrid,
  dynamicMarks,
  getVoice,
  lastDynamic,
  nextPosition,
  normalizeChord,
  quantizeEvents,
  scaleDegreePitch,
  spellChromatic,
} from "./push";

const F4 = parsePitchToken("f4") as Pitch;
const C4 = parsePitchToken("c4") as Pitch;

function baseScore(): Score {
  const parsed = parseDsl(`f4 [ septimal-tuning [
[ a4 q pp , c5 h , barline , bes4 q , a4 q , g4 q , ] voice
1array treble-staff
[ f2 h. , barline , bes2 h. , ] voice
1array bass-staff
2array piano-staff 1array <score>
f4 >>tonic "major" >>mode "septimal" >>tuning-name
{ 3 4 } >>time
"テスト" score-title
] with-tuning ] with-tonic`);
  if (!parsed.score) throw new Error(parsed.errors.map((e) => e.message).join("; "));
  return parsed.score;
}

function padAt(
  layout: "scale" | "lattice" | "chromatic",
  row: number,
  col: number,
  opts: { tonic?: Pitch; mode?: string; tuning?: string; octaveShift?: number } = {},
) {
  const grid = buildPushGrid({
    layout,
    tonic: opts.tonic ?? F4,
    mode: opts.mode ?? "major",
    tuning: opts.tuning ?? "septimal",
    octaveShift: opts.octaveShift ?? 0,
  });
  const pad = grid[row * 8 + col];
  if (!pad) throw new Error("pad missing");
  return pad;
}

describe("スケール配置", () => {
  test("左下が原点=主音、右へ音階の次、上へ完全四度", () => {
    expect(pitchName(padAt("scale", 0, 0).pitch)).toBe("f4");
    expect(padAt("scale", 0, 0).isOrigin).toBe(true);
    expect(padAt("scale", 0, 0).isTonic).toBe(true);
    expect(pitchName(padAt("scale", 0, 1).pitch)).toBe("g4");
    expect(pitchName(padAt("scale", 0, 3).pitch)).toBe("bes4");
    expect(pitchName(padAt("scale", 1, 0).pitch)).toBe("bes4");
    expect(pitchName(padAt("scale", 2, 0).pitch)).toBe("e5");
    expect(padAt("scale", 0, 3).degreeLabel).toBe("4");
  });

  test("教会旋法: Dドリアンの第6音はロ自然音", () => {
    const d4 = parsePitchToken("d4") as Pitch;
    expect(pitchName(scaleDegreePitch(d4, "dorian", 5))).toBe("b4");
    expect(pitchName(scaleDegreePitch(d4, "minor", 5))).toBe("bes4");
    expect(pitchName(scaleDegreePitch(d4, "phrygian", 1))).toBe("ees4");
    expect(pitchName(scaleDegreePitch(d4, "lydian", 3))).toBe("gis4");
    expect(pitchName(scaleDegreePitch(d4, "mixolydian", 6))).toBe("c5");
    expect(pitchName(scaleDegreePitch(d4, "locrian", 4))).toBe("aes4");
  });

  test("範囲外パッドは無効化される", () => {
    const high = padAt("scale", 7, 7, { octaveShift: 3 });
    expect(high.disabled).toBe(true);
    const low = padAt("chromatic", 0, 0, { tonic: C4, octaveShift: -3 });
    expect(low.pitch.semi).toBe(24);
    expect(low.disabled).toBe(false);
  });
});

describe("半音階配置", () => {
  test("右へ半音、上へ四度。綴りは調号と調律表を優先", () => {
    expect(padAt("chromatic", 0, 1).pitch.semi).toBe(F4.semi + 1);
    expect(padAt("chromatic", 1, 0).pitch.semi).toBe(F4.semi + 5);
    // ヘ長調では B♭ の綴りになる
    expect(pitchName(padAt("chromatic", 0, 5).pitch)).toBe("bes4");
    expect(padAt("chromatic", 0, 5).inScale).toBe(true);
    expect(padAt("chromatic", 0, 1).inScale).toBe(false);
  });

  test("spellChromatic は音階内の綴りを選ぶ", () => {
    const p = spellChromatic(F4.semi + 4, F4, "major", "septimal");
    expect(pitchName(p)).toBe("a4");
  });
});

describe("純正律格子", () => {
  test("原点は (3,3)、右へ五度、上へ長三度、比は正確", () => {
    const origin = padAt("lattice", 3, 3);
    expect(origin.isOrigin).toBe(true);
    expect(pitchName(origin.pitch)).toBe("f4");
    expect(origin.ratio).toBeCloseTo(1, 12);
    const fifth = padAt("lattice", 3, 4);
    expect(pitchName(fifth.pitch)).toBe("c5");
    expect(fifth.ratio).toBeCloseTo(3 / 2, 12);
    const third = padAt("lattice", 4, 3);
    expect(pitchName(third.pitch)).toBe("a4");
    expect(third.ratio).toBeCloseTo(5 / 4, 12);
    // 長三和音が長方形: 原点・長三度・五度・その合成
    const corner = padAt("lattice", 4, 4);
    expect(corner.ratio).toBeCloseTo(15 / 8, 12);
  });

  test("コンマ違いは別の場所に見え、comma指数で保持される", () => {
    // ハ長調 septimal: D は調律表で 10/9。五度2回 (9/8) はコンマ1つ高い
    const dFromFifths = padAt("lattice", 3, 5, { tonic: C4 });
    expect(pitchName(dFromFifths.pitch)).toBe("d5");
    expect(dFromFifths.ratio).toBeCloseTo(9 / 4, 12);
    expect(dFromFifths.pitch.comma).toBe(1);
    expect(dFromFifths.warning).toBe(false);
    // 五度を2回下がって長三度上がる D (5/9) は調律表どおりでコンマなし
    const dJust = padAt("lattice", 4, 1, { tonic: C4 });
    expect(pitchName(dJust.pitch)).toBe("d3");
    expect(dJust.ratio).toBeCloseTo(5 / 9, 12);
    expect(dJust.pitch.comma ?? 0).toBe(0);
  });

  test("meantone では正確な五度がコンマで表せず警告になる", () => {
    const fifth = padAt("lattice", 3, 4, { tuning: "meantone" });
    expect(fifth.warning).toBe(true);
    expect(Math.abs(fifth.residualCents)).toBeGreaterThan(3);
  });
});

describe("声部末尾への追記", () => {
  test("次位置は声部の末尾 (小節・拍) を返す", () => {
    const score = baseScore();
    // 右手は2小節で終わるので次は第3小節1拍目
    expect(nextPosition(score, { staffIndex: 0, voiceIndex: 0 })).toEqual({
      bar: 3,
      beatInBar: 0,
      startBeat: 6,
    });
    expect(nextPosition(score, { staffIndex: 1, voiceIndex: 0 }).bar).toBe(3);
  });

  test("追記は入力 Score を変更せず、DSL往復で保たれる", () => {
    const score = baseScore();
    const before = scoreToDsl(score);
    const next = appendToVoice(
      score,
      { staffIndex: 0, voiceIndex: 0 },
      { pitches: [parsePitchToken("a4") as Pitch], beats: 1, marks: ["mf"] },
    );
    expect(scoreToDsl(score)).toBe(before);
    const reparsed = parseDsl(scoreToDsl(next));
    expect(reparsed.errors).toEqual([]);
    const voice = reparsed.score
      ? getVoice(reparsed.score, { staffIndex: 0, voiceIndex: 0 })
      : null;
    const last = voice?.notes[voice.notes.length - 1];
    expect(last?.bar).toBe(3);
    expect(last?.marks).toContain("mf");
    expect(last?.pitches.map(pitchName)).toEqual(["a4"]);
  });

  test("小節またぎはタイ分割される", () => {
    const score = baseScore();
    // 第3小節1拍目から4拍 (3/4) → 3拍 + 1拍のタイ
    const next = appendToVoice(
      score,
      { staffIndex: 0, voiceIndex: 0 },
      { pitches: [parsePitchToken("c5") as Pitch], beats: 4 },
    );
    const voice = getVoice(next, { staffIndex: 0, voiceIndex: 0 });
    const tail = voice?.notes.slice(-2) ?? [];
    expect(tail.map((n) => [n.bar, n.beats])).toEqual([
      [3, 3],
      [4, 1],
    ]);
    expect(tail[0]?.marks).toContain("tie-start");
    expect(tail[1]?.marks).toContain("tie-end");
    // 再生では再発音しない (タイ先は1イベントに伸びる)
    const events = scoreToEvents(next, "septimal").filter(
      (e) => Math.abs(e.freq - 523.25) < 30 && e.startBeat >= 6,
    );
    expect(events).toHaveLength(1);
    expect(events[0]?.beats).toBe(4);
  });

  test("休符の小節またぎ分割にはタイが付かない", () => {
    const next = appendToVoice(
      baseScore(),
      { staffIndex: 0, voiceIndex: 0 },
      { pitches: [], beats: 4 },
    );
    const voice = getVoice(next, { staffIndex: 0, voiceIndex: 0 });
    const tail = voice?.notes.slice(-2) ?? [];
    expect(tail.every((n) => n.rest)).toBe(true);
    expect(tail.flatMap((n) => n.marks)).not.toContain("tie-start");
  });

  test("タイで伸ばす: 直前と同じ音高だけ tie になる", () => {
    const score = baseScore();
    const tied = appendToVoice(
      score,
      { staffIndex: 0, voiceIndex: 0 },
      {
        pitches: [parsePitchToken("g4") as Pitch],
        beats: 1,
        tieFromPrevious: true,
      },
    );
    const voice = getVoice(tied, { staffIndex: 0, voiceIndex: 0 });
    expect(voice?.notes[voice.notes.length - 2]?.marks).toContain("tie-start");
    expect(voice?.notes[voice.notes.length - 1]?.marks).toContain("tie-end");

    const notTied = appendToVoice(
      score,
      { staffIndex: 0, voiceIndex: 0 },
      {
        pitches: [parsePitchToken("a4") as Pitch],
        beats: 1,
        tieFromPrevious: true,
      },
    );
    const voice2 = getVoice(notTied, { staffIndex: 0, voiceIndex: 0 });
    expect(voice2?.notes[voice2.notes.length - 1]?.marks).not.toContain(
      "tie-end",
    );
  });

  test("和音は重複除去と音高順整列", () => {
    const chord = normalizeChord([
      parsePitchToken("c5") as Pitch,
      parsePitchToken("a4") as Pitch,
      parsePitchToken("c5") as Pitch,
      parsePitchToken("f4") as Pitch,
    ]);
    expect(chord.map(pitchName)).toEqual(["f4", "a4", "c5"]);
  });

  test("強弱は持続方式: 変わったときだけ mark が付く", () => {
    const score = baseScore();
    const ref = { staffIndex: 0, voiceIndex: 0 };
    expect(lastDynamic(score, ref)).toBe("pp");
    expect(dynamicMarks(score, ref, "pp", false)).toEqual([]);
    expect(dynamicMarks(score, ref, "mf", true)).toEqual(["mf", "accent"]);
  });
});

describe("クオンタイズ", () => {
  test("八分格子へ丸め、空白は休符、音価は次の発音まで", () => {
    const items = quantizeEvents(
      [
        { pitches: [parsePitchToken("a4") as Pitch], beat: 0.1, dynamic: "mf", accent: false },
        { pitches: [parsePitchToken("c5") as Pitch], beat: 1.4, dynamic: "mf", accent: false },
      ],
      0.5,
      3,
      "mf",
    );
    expect(items.map((i) => [i.pitches.map(pitchName), i.beats])).toEqual([
      [["a4"], 1.5],
      [["c5"], 1.5],
    ]);
    expect(items[0]?.marks ?? []).toEqual([]);
  });

  test("同じ格子の音は和音に併合され、頭の空白は休符になる", () => {
    const items = quantizeEvents(
      [
        { pitches: [parsePitchToken("c5") as Pitch], beat: 1.05, dynamic: "f", accent: false },
        { pitches: [parsePitchToken("a4") as Pitch], beat: 0.95, dynamic: "f", accent: true },
        { pitches: [parsePitchToken("a4") as Pitch], beat: 1.0, dynamic: "f", accent: false },
      ],
      0.5,
      2,
      null,
    );
    expect(items).toHaveLength(2);
    expect(items[0]?.pitches).toEqual([]);
    expect(items[0]?.beats).toBe(1);
    expect(items[1]?.pitches.map(pitchName)).toEqual(["a4", "c5"]);
    expect(items[1]?.marks).toEqual(["f", "accent"]);
  });

  test("録音結果を追記してDSL往復できる", () => {
    const items = quantizeEvents(
      [
        { pitches: [{ ...(parsePitchToken("d5") as Pitch), comma: 1 }], beat: 0, dynamic: "mp", accent: false },
        { pitches: [parsePitchToken("c5") as Pitch], beat: 2, dynamic: "mp", accent: false },
      ],
      0.5,
      3,
      "pp",
    );
    const next = appendSequence(baseScore(), { staffIndex: 0, voiceIndex: 0 }, items);
    const dsl = scoreToDsl(next);
    expect(dsl).toContain("d5 comma-up");
    const reparsed = parseDsl(dsl);
    expect(reparsed.errors).toEqual([]);
    expect(scoreToDsl(reparsed.score as Score)).toBe(dsl);
  });
});

describe("コンマ指数のDSL/ABC往復", () => {
  test("comma-up / comma-down が読み書きで保たれる", () => {
    const parsed = parseDsl(`c4 [ septimal-tuning [
[ d4 comma-up q , e4 comma-down comma-down q , [ f4 comma-up , a4 , ] cmn-raw chord h , ] voice
1array treble-staff 1array <score>
c4 >>tonic "major" >>mode "septimal" >>tuning-name
{ 4 4 } >>time
] with-tuning ] with-tonic`);
    expect(parsed.errors).toEqual([]);
    const voice = parsed.score
      ? getVoice(parsed.score, { staffIndex: 0, voiceIndex: 0 })
      : null;
    expect(voice?.notes[0]?.pitches[0]?.comma).toBe(1);
    expect(voice?.notes[1]?.pitches[0]?.comma).toBe(-2);
    expect(voice?.notes[2]?.pitches[0]?.comma).toBe(1);
    const dsl = scoreToDsl(parsed.score as Score);
    expect(dsl).toContain("d4 comma-up");
    expect(dsl).toContain("e4 comma-down comma-down");
    const reparsed = parseDsl(dsl);
    expect(scoreToDsl(reparsed.score as Score)).toBe(dsl);
    // 比はコンマ分ずれる
    const d = parsePitchToken("d4") as Pitch;
    expect(ratioFor({ ...d, comma: 1 }, C4, "septimal")).toBeCloseTo(
      ratioFor(d, C4, "septimal") * (81 / 80),
      12,
    );
  });

  test("ABC往復でもコンマ指数が保たれる", () => {
    const score = appendToVoice(
      baseScore(),
      { staffIndex: 0, voiceIndex: 0 },
      { pitches: [{ ...(parsePitchToken("g4") as Pitch), comma: 1 }], beats: 1 },
    );
    const abc = scoreToAbc(score);
    expect(abc).toContain("!factor-comma:1!");
    const reparsed = parseAbc(abc);
    expect(reparsed.errors).toEqual([]);
    const voice = reparsed.score
      ? getVoice(reparsed.score, { staffIndex: 0, voiceIndex: 0 })
      : null;
    const last = voice?.notes[voice.notes.length - 1];
    expect(last?.pitches[0]?.comma).toBe(1);
  });

  test("既存DSL (コンマなし) の往復は不変", () => {
    const score = baseScore();
    const dsl = scoreToDsl(score);
    expect(dsl).not.toContain("comma-");
    const reparsed = parseDsl(dsl);
    expect(reparsed.errors).toEqual([]);
    expect(scoreToDsl(reparsed.score as Score)).toBe(dsl);
  });
});
