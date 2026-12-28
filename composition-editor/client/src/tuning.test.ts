// 調律表のテスト (bun test)。12平均律表 equal は本体
// (factor-music-words) の tools/sync-space-data.py が生成する
// generated/musicData.ts が正本で、半音数 k に対して 2^(k/12) の
// 有理近似 (分母2000以下の最良近似、誤差は最大0.0006セント)。
// 異名同音は正確に一致し、値は dsemi mod 12 のみで決まる。

import { describe, expect, test } from "bun:test";
import { parseAbc, scoreToAbc } from "./abc";
import { scoreToEvents } from "./audio";
import { TUNING_TABLES } from "./generated/musicData";
import {
  TUNING_NAMES,
  centsOf,
  freqFor,
  parseDsl,
  parsePitchToken,
  ratioFor,
  scoreToDsl,
  tuningAnalysis,
  type Pitch,
  type Score,
} from "./music";
import { NIGHT_PIECE_DSL } from "./nightPiece";
import { ratioDistribution } from "./omt2Check";

function pitch(token: string): Pitch {
  const p = parsePitchToken(token);
  if (!p) throw new Error(`音高を解析できない: ${token}`);
  return p;
}

const EQUAL_DSL = `c4 [ equal-tuning [
[ [ c4 , e4 , g4 , ] cmn-raw chord h , bes4 h , barline , ] voice
1array treble-staff
1array <score>
c4 >>tonic "major" >>mode "equal" >>tuning-name
{ 4 4 } >>time
"平均律テスト" score-title
] with-tuning ] with-tonic`;

function equalScore(): Score {
  const parsed = parseDsl(EQUAL_DSL);
  if (!parsed.score)
    throw new Error(parsed.errors.map((e) => e.message).join("; "));
  return parsed.score;
}

describe("12平均律表 equal", () => {
  test("調律選択肢の表示順は septimal, triadic, fifth-chain, meantone, equal", () => {
    expect([...TUNING_NAMES]).toEqual([
      "septimal",
      "triadic",
      "fifth-chain",
      "meantone",
      "equal",
    ]);
  });

  test("生成データの equal 表は既存表と同じキー集合で、値は dsemi mod 12 のみで決まる", () => {
    const equal = TUNING_TABLES["equal"];
    const septimal = TUNING_TABLES["septimal"];
    if (!equal || !septimal) throw new Error("調律表が生成データにない");
    expect(Object.keys(equal).sort()).toEqual(Object.keys(septimal).sort());
    const bySemi = new Map<number, number>();
    for (const [key, value] of Object.entries(equal)) {
      const dsemi = Number(key.split(",")[1]);
      const prev = bySemi.get(dsemi);
      if (prev === undefined) bySemi.set(dsemi, value);
      else expect(value).toBe(prev);
      // 2^(k/12) との誤差は0.01セント未満 (有理近似の誤差は最大0.0006セント)
      expect(Math.abs(centsOf(value) - 100 * dsemi)).toBeLessThan(0.01);
    }
    expect(bySemi.size).toBe(12);
  });

  test("ratioFor: 半音ごとに100セント、異名同音は正確に一致する", () => {
    const c4 = pitch("c4");
    const tokens = [
      "c4", "cis4", "d4", "dis4", "e4", "f4",
      "fis4", "g4", "gis4", "a4", "ais4", "b4", "c5",
    ];
    tokens.forEach((token, k) => {
      const cents = centsOf(ratioFor(pitch(token), c4, "equal"));
      expect(Math.abs(cents - 100 * k)).toBeLessThan(0.01);
    });
    expect(ratioFor(pitch("fis4"), c4, "equal")).toBe(
      ratioFor(pitch("ges4"), c4, "equal"),
    );
    expect(ratioFor(pitch("ais4"), c4, "equal")).toBe(
      ratioFor(pitch("bes4"), c4, "equal"),
    );
    // 主音が変わっても半音数だけで決まる
    expect(ratioFor(pitch("a4"), pitch("f4"), "equal")).toBe(
      ratioFor(pitch("e4"), pitch("c4"), "equal"),
    );
  });

  test("freqFor: 主音 A4 は440Hz、五度上は平均律の周波数", () => {
    expect(freqFor(pitch("a4"), pitch("a4"), "equal")).toBeCloseTo(440, 9);
    expect(freqFor(pitch("e5"), pitch("a4"), "equal")).toBeCloseTo(
      440 * Math.pow(2, 7 / 12),
      3,
    );
  });

  test("DSL の equal-tuning トークンと往復", () => {
    const score = equalScore();
    expect(score.tuning).toBe("equal");
    const dsl = scoreToDsl(score);
    expect(dsl).toContain("equal-tuning");
    expect(dsl).toContain('"equal" >>tuning-name');
    const again = parseDsl(dsl);
    expect(again.errors).toEqual([]);
    expect(again.score?.tuning).toBe("equal");
  });

  test("ABC の %%factor-tuning equal (コロン付きも) と往復", () => {
    const abc = scoreToAbc(equalScore());
    expect(abc).toContain("%%factor-tuning equal");
    const back = parseAbc(abc);
    expect(back.errors).toEqual([]);
    expect(back.score?.tuning).toBe("equal");

    const colon = parseAbc(
      [
        "X:1",
        "T:平均律",
        "M:4/4",
        "L:1/4",
        "Q:1/4=72",
        "K:C",
        "%%factor-tuning: equal",
        "C E G B |",
      ].join("\n"),
    );
    expect(colon.errors).toEqual([]);
    expect(colon.score?.tuning).toBe("equal");
  });

  test("再生イベント・調律比較・比分布が equal で動く", () => {
    const score = equalScore();
    const events = scoreToEvents(score, "equal");
    expect(events.length).toBe(4);
    const freqs = events.map((e) => e.freq);
    // C4 E4 G4 Bb4 (主音 C4 錨)。平均律の周波数に一致する
    const c4Freq = 440 * Math.pow(2, (60 - 69) / 12);
    [0, 4, 7, 10].forEach((k, i) => {
      expect(freqs[i]).toBeCloseTo(c4Freq * Math.pow(2, k / 12), 3);
    });

    const analyses = tuningAnalysis(score);
    expect(analyses.map((a) => a.name)).toEqual([...TUNING_NAMES]);
    expect(analyses.find((a) => a.name === "equal")).toBeDefined();

    const summary = ratioDistribution(score, "equal");
    expect(summary.tuning).toBe("equal");
    expect(summary.totalWeight).toBeGreaterThan(0);
  });

  test("既存プロジェクト (夜の窓辺) は septimal のまま読める", () => {
    const parsed = parseDsl(NIGHT_PIECE_DSL);
    expect(parsed.errors).toEqual([]);
    expect(parsed.score?.tuning).toBe("septimal");
    if (!parsed.score) throw new Error("夜の窓辺を解析できない");
    // 調律比較に equal が増えても既存の4表の順序は保たれる
    expect(tuningAnalysis(parsed.score).map((a) => a.name)).toEqual([
      "septimal",
      "triadic",
      "fifth-chain",
      "meantone",
      "equal",
    ]);
    expect(scoreToEvents(parsed.score, "equal").length).toBeGreaterThan(0);
  });
});
