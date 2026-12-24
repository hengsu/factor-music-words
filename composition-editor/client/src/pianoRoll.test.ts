// ピアノロール純粋ロジックのテスト (bun test)。
// 自動音域 (余白・最低1オクターブ)・0始まり拍と1始まり小節番号・
// 声部色分け・打楽器レーン・スクラブ吸着・再生中の強調判定を覆う。

import { describe, expect, test } from "bun:test";
import {
  EXAMPLES,
  parseDsl,
  parsePitchToken,
  type Pitch,
  type Score,
} from "./music";
import { NIGHT_PIECE_DSL } from "./nightPiece";
import {
  activeIds,
  buildPianoRollLayout,
  formatPosition,
  positionAtBeat,
  scoreBarAtBeat,
  scoreBarStartBeat,
  snapScrubBeat,
} from "./pianoRoll";

function dslScore(staves: string, time = "{ 3 4 }"): Score {
  const parsed = parseDsl(`f4 [ septimal-tuning [
${staves}
f4 >>tonic "major" >>mode "septimal" >>tuning-name
${time} >>time
"テスト" score-title
] with-tuning ] with-tonic`);
  if (!parsed.score)
    throw new Error(parsed.errors.map((e) => e.message).join("; "));
  return parsed.score;
}

const TWO_VOICES = `[ a4 q , c5 h , barline , bes4 q , a4 q , g4 q , ] voice
1array treble-staff
[ f2 h. , barline , bes2 h. , ] voice
1array bass-staff
2array piano-staff 1array <score>`;

describe("buildPianoRollLayout", () => {
  test("夜の窓辺: 28小節・84拍・音域に余白2半音・2声部", () => {
    const parsed = parseDsl(NIGHT_PIECE_DSL);
    if (!parsed.score) throw new Error("夜の窓辺を解析できない");
    const layout = buildPianoRollLayout(parsed.score);
    expect(layout.totalBars).toBe(28);
    expect(layout.totalBeats).toBe(84);
    expect(layout.barBeats).toBe(3);
    expect(layout.beatUnit).toBe(1);
    // 実音域 c2(36)〜f5(77) に上下2半音の余白
    expect(layout.minSemi).toBe(34);
    expect(layout.maxSemi).toBe(79);
    expect(layout.rows).toBe(46);
    expect(layout.barStarts[0]).toEqual({ bar: 1, startBeat: 0 });
    expect(layout.barStarts[27]).toEqual({ bar: 28, startBeat: 81 });
    expect(layout.voices.map((v) => v.label)).toEqual(["声部1", "声部2"]);
    expect(layout.voices.map((v) => v.clefLabel)).toEqual(["ト音", "ヘ音"]);
    expect(layout.voices[0]?.color).not.toBe(layout.voices[1]?.color);
    expect(layout.lanes).toEqual([]);
    // 全ての有音高音符がブロックになる
    let pitched = 0;
    for (const staff of parsed.score.staves)
      for (const voice of staff.voices)
        for (const note of voice.notes) pitched += note.pitches.length;
    expect(layout.notes.length).toBe(pitched);
    for (const note of layout.notes) {
      expect(note.semi).toBeGreaterThanOrEqual(layout.minSemi);
      expect(note.semi).toBeLessThanOrEqual(layout.maxSemi);
      expect(note.startBeat).toBeGreaterThanOrEqual(0);
      expect(note.startBeat + note.beats).toBeLessThanOrEqual(
        layout.totalBeats,
      );
    }
  });

  test("狭い音域は最低1オクターブへ広げる", () => {
    const score = dslScore(
      `[ c4 q , e4 q , g4 q , barline , ] voice 1array treble-staff 1array <score>`,
    );
    const layout = buildPianoRollLayout(score);
    expect(layout.maxSemi - layout.minSemi).toBeGreaterThanOrEqual(12);
    expect(layout.minSemi).toBeLessThanOrEqual(60);
    expect(layout.maxSemi).toBeGreaterThanOrEqual(67);
  });

  test("空の譜面は中央Cから1オクターブ・1小節の既定範囲", () => {
    const score: Score = {
      title: "空",
      tonic: parsePitchToken("f4") as Pitch,
      mode: "major",
      tuning: "septimal",
      time: [3, 4],
      tempo: 56,
      staves: [{ clef: "treble", voices: [{ notes: [] }] }],
    };
    const layout = buildPianoRollLayout(score);
    expect(layout.minSemi).toBe(60);
    expect(layout.maxSemi).toBe(72);
    expect(layout.totalBars).toBe(1);
    expect(layout.totalBeats).toBe(3);
    expect(layout.notes).toEqual([]);
    expect(layout.lanes).toEqual([]);
    expect(layout.hasPitched).toBe(false);
  });

  test("最終小節が不完全でも横軸は小節の終わりまで丸める", () => {
    const score = dslScore(
      `[ a4 q , c5 q , e5 q , barline , a4 q , ] voice 1array treble-staff 1array <score>`,
    );
    const layout = buildPianoRollLayout(score);
    expect(layout.totalBars).toBe(2);
    expect(layout.totalBeats).toBe(6);
  });

  test("弱起: 小節線の実位置にグリッドが合う", () => {
    const score = dslScore(
      `[ a4 q , barline , c5 h. , barline , ] voice 1array treble-staff 1array <score>`,
    );
    const layout = buildPianoRollLayout(score);
    expect(layout.barStarts).toEqual([
      { bar: 1, startBeat: 0 },
      { bar: 2, startBeat: 1 },
    ]);
    expect(layout.totalBeats).toBe(4);
    expect(positionAtBeat(layout, 0.5)).toEqual({ bar: 1, beatInBar: 0.5 });
    expect(positionAtBeat(layout, 1)).toEqual({ bar: 2, beatInBar: 0 });
    expect(formatPosition(layout, 2.5)).toBe("第2小節2.5拍目");
    expect(scoreBarAtBeat(score, 0.5)).toBe(1);
    expect(scoreBarStartBeat(score, 2)).toBe(1);
  });

  test("6/8 の拍グリッドは八分音符間隔", () => {
    const score = dslScore(
      `[ a4 q , c5 q , e5 q , barline , ] voice 1array treble-staff 1array <score>`,
      "{ 6 8 }",
    );
    const layout = buildPianoRollLayout(score);
    expect(layout.barBeats).toBe(3);
    expect(layout.beatUnit).toBe(0.5);
  });

  test("タイの開始・終了フラグがブロックへ伝わる", () => {
    const score = dslScore(
      `[ a4 q tie-start , a4 q tie-end , f4 q , barline , ] voice 1array treble-staff 1array <score>`,
    );
    const layout = buildPianoRollLayout(score);
    expect(layout.notes[0]?.tieStart).toBe(true);
    expect(layout.notes[1]?.tieEnd).toBe(true);
    expect(layout.notes[2]?.tieStart).toBe(false);
  });

  test("ティンパニは音高側のブロックで、レーンには出ない", () => {
    const score = dslScore(
      `[ c2 q timpani , rest h , barline , ] voice 1array bass-staff 1array <score>`,
    );
    const layout = buildPianoRollLayout(score);
    expect(layout.notes.length).toBe(1);
    expect(layout.notes[0]?.timpani).toBe(true);
    expect(layout.lanes).toEqual([]);
  });

  test("打楽器デモ: 楽器ごとのレーンに分かれ楽器表順に並ぶ", () => {
    const example = EXAMPLES.find((e) => e.name.includes("打楽器"));
    if (!example) throw new Error("打楽器デモがない");
    const parsed = parseDsl(example.dsl);
    if (!parsed.score) throw new Error("打楽器デモを解析できない");
    const layout = buildPianoRollLayout(parsed.score);
    const instruments = layout.lanes.map((lane) => lane.instrument);
    expect(instruments).toContain("kick");
    expect(instruments).toContain("snare");
    expect(instruments).toContain("hihat-closed");
    // 楽器表 (GM番号順) で kick が先頭側
    expect(instruments[0]).toBe("kick");
    expect(instruments.indexOf("snare")).toBeLessThan(
      instruments.indexOf("hihat-closed"),
    );
    for (const lane of layout.lanes) {
      expect(lane.items.length).toBeGreaterThan(0);
      for (const item of lane.items)
        expect(item.instrument).toBe(lane.instrument);
    }
    // 有音高の声部も併存する
    expect(layout.hasPitched).toBe(true);
    expect(layout.voices.length).toBe(3);
  });
});

describe("activeIds / snapScrubBeat", () => {
  test("再生位置で鳴っている音だけが強調対象になる", () => {
    const layout = buildPianoRollLayout(dslScore(TWO_VOICES));
    const atStart = activeIds(layout, 0.5);
    // 声部1 a4 + 声部2 f2
    expect(atStart.size).toBe(2);
    const atSecond = activeIds(layout, 1.5);
    // 声部1 c5 + 声部2 f2 (a4 は終わっている)
    expect(atSecond.size).toBe(2);
    expect([...atSecond]).not.toEqual([...atStart]);
    // 曲末以降は何も鳴っていない
    expect(activeIds(layout, layout.totalBeats).size).toBe(0);
  });

  test("スクラブ位置は十六分音符へ吸着し範囲内に収まる", () => {
    expect(snapScrubBeat(1.13, 12)).toBe(1.25);
    expect(snapScrubBeat(1.1, 12)).toBe(1);
    expect(snapScrubBeat(-2, 12)).toBe(0);
    expect(snapScrubBeat(99, 12)).toBe(11.75);
    expect(snapScrubBeat(0, 0)).toBe(0);
  });
});
