// 打楽器記譜のテスト (bun test)。
// 設計 PERCUSSION-DESIGN.md: 楽器表56件 (本体と同期)、本名/短縮語の
// 両著述・emitは本名、既定位置・符頭と上書き、ロール/フラム/ドラッグ、
// ハイハット開閉は別楽器、5線/1線の打楽器段、DSL往復、ABC保持、
// LilyPond \drummode、再生イベント展開、演奏パッドのドラム配置と追記。

import { describe, expect, test } from "bun:test";
import {
  EXAMPLES,
  PERCUSSION_TABLE,
  harmonyCheck,
  parseDsl,
  percussionEntry,
  percussionInstrument,
  percussionNotehead,
  percussionPosition,
  scoreToDsl,
  scoreToLilypond,
  tuningAnalysis,
  validateScore,
  type Score,
} from "./music";
import { parseAbc, scoreToAbc } from "./abc";
import { drumSynthParams, scoreToEvents } from "./audio";
import { layoutScore, layoutToSvg } from "./notation";
import {
  DRUM_PAD_ORDER,
  addPercussionStaff,
  appendToVoice,
  buildDrumGrid,
  normalizePercussion,
  quantizeEvents,
} from "./push";

const DEMO_DSL = `c4 [
[ [ kick , hihat-closed , ] cmn-raw chord e mf ,
  hihat-closed e , snare e flam , hihat-closed e ,
  [ kick , hihat-open , ] cmn-raw chord e ,
  hihat-closed e , snare e , hihat-closed e , barline ,
  bd q , sd q drum-roll , crash h , barline ,
  snare 33 staff-position q drag , r q , [ kick , crash , ] cmn-raw chord h , ] voice
1array percussion-staff
[ triangle q , r q , tamtam h , barline ,
  triangle q , r q , cymbal h , ] voice
1array percussion-1-staff
[ r w , barline , c2 q timpani , g2 q timpani , c3 h timpani , ] voice
1array bass-staff
3array <score>
c4 >>tonic "major" >>mode { 4 4 } >>time
"打楽器テスト" score-title
] with-tonic`;

function demoScore(): Score {
  const parsed = parseDsl(DEMO_DSL);
  if (!parsed.score)
    throw new Error(parsed.errors.map((e) => e.message).join("; "));
  expect(parsed.errors).toEqual([]);
  return parsed.score;
}

/** 往復比較用に音符列を正規化する (tempo mark の注入を除く)。 */
function normalized(score: Score) {
  return score.staves.map((staff) => ({
    clef: staff.clef,
    voices: staff.voices.map((voice) =>
      voice.notes.map((n) => ({
        pitches: n.pitches.map((p) => [p.step, p.semi, p.comma ?? 0]),
        percussion: (n.percussion ?? []).map((h) => [
          h.instrument,
          h.position ?? null,
        ]),
        rest: n.rest,
        spacer: n.spacer,
        beats: n.beats,
        bar: n.bar,
        marks: n.marks.filter((m) => !m.startsWith("tempo:")),
      })),
    ),
  }));
}

describe("楽器表 (本体と同期)", () => {
  test("56件、本名と短縮語が一意、GM番号は36..81またはnull", () => {
    expect(PERCUSSION_TABLE.length).toBe(56);
    expect(new Set(PERCUSSION_TABLE.map((e) => e.name)).size).toBe(56);
    expect(new Set(PERCUSSION_TABLE.map((e) => e.short)).size).toBe(56);
    for (const e of PERCUSSION_TABLE) {
      if (e.gm !== null) {
        expect(e.gm).toBeGreaterThanOrEqual(36);
        expect(e.gm).toBeLessThanOrEqual(81);
      }
      expect(["normal", "x", "diamond", "harmonic"]).toContain(e.notehead);
      expect(Number.isInteger(e.position)).toBe(true);
    }
  });

  test("既定位置・符頭・GM (本体の表どおり)", () => {
    expect(percussionEntry("kick")).toMatchObject({
      short: "bd", position: 31, notehead: "normal", gm: 36, lilypond: "bd",
    });
    expect(percussionEntry("snare")).toMatchObject({
      short: "sd", position: 35, gm: 38, lilypond: "sn",
    });
    expect(percussionEntry("hihat-closed")).toMatchObject({
      short: "hh", position: 39, notehead: "x", gm: 42,
    });
    expect(percussionEntry("hihat-open")?.gm).toBe(46);
    expect(percussionEntry("hihat-pedal")?.gm).toBe(44);
    expect(percussionEntry("ride-bell")?.notehead).toBe("diamond");
    expect(percussionEntry("tamtam")).toMatchObject({ gm: 52, lilypond: null });
    expect(percussionEntry("whip")?.gm).toBeNull();
    expect(percussionEntry("anvil")?.gm).toBeNull();
    expect(percussionEntry("brake-drum")?.gm).toBeNull();
  });

  test("本名と短縮語の両方を引ける", () => {
    expect(percussionInstrument("kick")).toBe("kick");
    expect(percussionInstrument("bd")).toBe("kick");
    expect(percussionInstrument("sd")).toBe("snare");
    expect(percussionInstrument("hh")).toBe("hihat-closed");
    expect(percussionInstrument("hho")).toBe("hihat-open");
    expect(percussionInstrument("tt")).toBe("tamtam");
    expect(percussionInstrument("bassdrum")).toBe("bass-drum");
    expect(percussionInstrument("nosuchdrum")).toBeNull();
  });

  test("全56楽器に合成パラメータがある (GMなしも含む)", () => {
    for (const e of PERCUSSION_TABLE) {
      const params = drumSynthParams(e.name);
      expect(params.seconds).toBeGreaterThan(0);
      const sounds =
        params.membraneGain > 0 ||
        params.noiseGain > 0 ||
        params.partials.length > 0;
      expect(sounds).toBe(true);
    }
    expect(drumSynthParams("kick").membraneEndFreq).toBeLessThan(
      drumSynthParams("kick").membraneFreq,
    );
    expect(drumSynthParams("hihat-open").seconds).toBeGreaterThan(
      drumSynthParams("hihat-closed").seconds,
    );
  });
});

describe("DSLパーサと往復", () => {
  test("同時打ち・短縮語・奏法・位置上書き・段の種類を読む", () => {
    const score = demoScore();
    expect(score.staves.map((s) => s.clef)).toEqual([
      "percussion",
      "percussion-1",
      "bass",
    ]);
    const kit = score.staves[0]?.voices[0]?.notes ?? [];
    expect(kit[0]?.percussion?.map((h) => h.instrument)).toEqual([
      "kick",
      "hihat-closed",
    ]);
    expect(kit[2]?.marks).toContain("flam");
    // bd / sd は本名へ正規化される
    expect(kit[8]?.percussion?.[0]?.instrument).toBe("kick");
    expect(kit[9]?.percussion?.[0]?.instrument).toBe("snare");
    expect(kit[9]?.marks).toContain("roll");
    const override = kit.find((n) => n.bar === 3);
    expect(override?.percussion?.[0]).toEqual({
      instrument: "snare",
      position: 33,
    });
    expect(override?.marks).toContain("drag");
    const timpani = score.staves[2]?.voices[0]?.notes[1];
    expect(timpani?.pitches.length).toBe(1);
    expect(timpani?.marks).toContain("instrument:timpani");
  });

  test("DSL → Score → DSL → Score が不変 (emitは本名)", () => {
    const score = demoScore();
    const dsl = scoreToDsl(score);
    expect(dsl).toContain("kick");
    expect(dsl).not.toMatch(/\bbd\b/);
    expect(dsl).not.toMatch(/\bsd\b/);
    expect(dsl).toContain("percussion-staff");
    expect(dsl).toContain("percussion-1-staff");
    expect(dsl).toContain("snare 33 staff-position");
    expect(dsl).toContain("drum-roll");
    expect(dsl).toContain("timpani");
    const again = parseDsl(dsl);
    expect(again.errors).toEqual([]);
    expect(normalized(again.score as Score)).toEqual(normalized(score));
  });

  test("例の打楽器デモが往復する", () => {
    const ex = EXAMPLES.find((e) => e.name.includes("打楽器"));
    expect(ex).toBeDefined();
    const parsed = parseDsl(ex?.dsl ?? "");
    expect(parsed.errors).toEqual([]);
    const again = parseDsl(scoreToDsl(parsed.score as Score));
    expect(again.errors).toEqual([]);
    expect(normalized(again.score as Score)).toEqual(
      normalized(parsed.score as Score),
    );
  });

  test("未知の楽器語はエラー、staff-position単独もエラー", () => {
    const bad = parseDsl(`[ nosuchdrum q , ] voice 1array percussion-staff 1array <score>`);
    expect(bad.errors.length).toBeGreaterThan(0);
    const bad2 = parseDsl(`[ 33 staff-position q , ] voice 1array percussion-staff 1array <score>`);
    expect(bad2.errors.length).toBeGreaterThan(0);
  });

  test("声部だけの打楽器は打楽器段になる", () => {
    const parsed = parseDsl(`[ kick q , snare q , ] voice`);
    expect(parsed.score?.staves[0]?.clef).toBe("percussion");
  });

  test("検証: GMなし楽器は警告、通常のキットは指摘なし", () => {
    expect(validateScore(demoScore())).toEqual([]);
    const whip = parseDsl(
      `[ whip q , r q , r h , ] voice 1array percussion-staff 1array <score>`,
    );
    const findings = validateScore(whip.score as Score);
    expect(
      findings.some(
        (f) => f.kind === "percussion-no-gm-sound" && f.severity === "warning",
      ),
    ).toBe(true);
  });

  test("和声・調律チェックは打楽器を素通りする", () => {
    const score = demoScore();
    expect(() => harmonyCheck(score)).not.toThrow();
    expect(() => tuningAnalysis(score)).not.toThrow();
  });
});

describe("譜面描画", () => {
  test("5線と1線、x符頭と打楽器記号が描かれる", () => {
    const layout = layoutScore(demoScore());
    const svg = layoutToSvg(layout);
    expect(svg).toContain("<svg");
    // 打楽器記号の縦棒 (rect) と x 符頭の線が存在する
    const rects = layout.ops.filter((op) => op.t === "rect" && op.bar === undefined);
    expect(rects.length).toBeGreaterThanOrEqual(4);
    expect(layout.ops.some((op) => op.t === "text" && op.s === "o")).toBe(true);
  });

  test("既定位置と符頭の解決", () => {
    expect(percussionPosition({ instrument: "kick" })).toBe(31);
    expect(percussionPosition({ instrument: "kick", position: 33 })).toBe(33);
    expect(percussionNotehead({ instrument: "hihat-closed" })).toBe("x");
    expect(percussionNotehead({ instrument: "ride-bell" })).toBe("diamond");
  });
});

describe("LilyPond出力", () => {
  test("DrumStaff + drummode、ロール・フラム・1線・注釈", () => {
    const ly = scoreToLilypond(demoScore());
    expect(ly).toContain("\\new DrumStaff");
    expect(ly).toContain("\\drummode");
    expect(ly).toContain("<bd hh>8");
    expect(ly).toContain("\\grace { sn16 }");
    expect(ly).toContain("sn4:32");
    expect(ly).toContain("line-count = #1");
    expect(ly).toContain('\\markup { "tamtam" }');
    expect(ly).toContain("\\tweak NoteHead.staff-position #-1");
  });
});

describe("ABC保持", () => {
  test("Score → ABC → Score で打楽器・奏法・段が保たれる", () => {
    const score = demoScore();
    const abc = scoreToAbc(score);
    expect(abc).toContain("clef=percussion");
    expect(abc).toContain("clef=percussion1");
    expect(abc).toContain("!factor-percussion:kick+hihat-closed!");
    expect(abc).toContain("!factor-percussion:snare@33!");
    const back = parseAbc(abc);
    expect(back.errors).toEqual([]);
    expect(normalized(back.score as Score)).toEqual(normalized(score));
  });

  test('本体ABCの "^kick"x も打楽器として読める', () => {
    const abc = `X:1\nM:4/4\nL:1/4\nK:C\nV:1 clef=percussion\n[V:1] "^kick"x "^snare"x z2 |]\n`;
    const parsed = parseAbc(abc);
    expect(parsed.errors).toEqual([]);
    const notes = parsed.score?.staves[0]?.voices[0]?.notes ?? [];
    expect(notes[0]?.percussion?.[0]?.instrument).toBe("kick");
    expect(notes[1]?.percussion?.[0]?.instrument).toBe("snare");
    expect(parsed.score?.staves[0]?.clef).toBe("percussion");
  });
});

describe("再生イベント", () => {
  test("フラム・ドラッグ・ロールの展開 (本体MIDI実現と同じ)", () => {
    const events = scoreToEvents(demoScore(), "septimal");
    const drums = events.filter((e) => e.instrument);
    // flam: 装飾1 + 主音 (遅延1/8)
    const flamBar = drums.filter(
      (e) => e.instrument === "snare" && e.bar === 1 && e.startBeat < 2,
    );
    expect(flamBar.length).toBe(2);
    expect(flamBar[0]?.startBeat).toBeCloseTo(1, 9);
    expect(flamBar[1]?.startBeat).toBeCloseTo(1.125, 9);
    expect(flamBar[0]?.velocity).toBeLessThan(flamBar[1]?.velocity ?? 0);
    // roll: 四分音符に32分刻みで8打
    const roll = drums.filter(
      (e) => e.instrument === "snare" && e.startBeat >= 5 && e.startBeat < 6,
    );
    expect(roll.length).toBe(8);
    // drag: 装飾2 + 主音 (遅延1/4)
    const drag = drums.filter(
      (e) => e.instrument === "snare" && e.bar === 3 && e.startBeat < 9,
    );
    expect(drag.length).toBe(3);
    expect(drag[2]?.startBeat).toBeCloseTo(8.25, 9);
    // ティンパニは音高付きで instrument を持つ
    const timpani = events.filter((e) => e.instrument === "timpani");
    expect(timpani.length).toBe(3);
    expect(timpani.every((e) => e.freq > 0)).toBe(true);
  });
});

describe("演奏パッドのドラム配置", () => {
  test("56楽器すべてが8×8に1回ずつ、最上段は空き", () => {
    const grid = buildDrumGrid();
    expect(grid.length).toBe(64);
    const placed = grid
      .map((pad) => pad.instrument)
      .filter((name): name is string => name !== null);
    expect(placed.length).toBe(56);
    expect(new Set(placed).size).toBe(56);
    expect(new Set(placed)).toEqual(
      new Set(PERCUSSION_TABLE.map((e) => e.name)),
    );
    expect(grid.filter((pad) => pad.row === 7).every((pad) => pad.disabled)).toBe(
      true,
    );
    // キットの中心は下段
    expect(DRUM_PAD_ORDER[0]).toBe("kick");
    expect(DRUM_PAD_ORDER[1]).toBe("snare");
    expect(DRUM_PAD_ORDER[4]).toBe("hihat-closed");
    expect(DRUM_PAD_ORDER[6]).toBe("hihat-open");
  });

  test("同時打ちの正規化は重複除去と位置順", () => {
    expect(
      normalizePercussion(["crash", "kick", "kick", "hihat-closed"]).map(
        (h) => h.instrument,
      ),
    ).toEqual(["kick", "hihat-closed", "crash"]);
  });

  test("打楽器段を追加して追記し、DSL往復する", () => {
    const base = parseDsl(
      `[ a4 q , c5 h. , ] voice 1array treble-staff 1array <score>`,
    ).score as Score;
    const withStaff = addPercussionStaff(base, "percussion");
    expect(withStaff.staves[1]?.clef).toBe("percussion");
    const appended = appendToVoice(
      withStaff,
      { staffIndex: 1, voiceIndex: 0 },
      { pitches: [], percussion: ["kick", "hihat-closed"], beats: 0.5, marks: ["mf"] },
    );
    const appended2 = appendToVoice(
      appended,
      { staffIndex: 1, voiceIndex: 0 },
      { pitches: [], percussion: ["snare"], beats: 0.5 },
    );
    const dsl = scoreToDsl(appended2);
    const back = parseDsl(dsl);
    expect(back.errors).toEqual([]);
    expect(normalized(back.score as Score)).toEqual(normalized(appended2));
  });

  test("小節またぎはタイ分割され、再生では再発音しない", () => {
    const base = parseDsl(
      `c4 [ [ kick q , snare q , kick q , ] voice 1array percussion-staff 1array <score> { 4 4 } >>time ] with-tonic`,
    ).score as Score;
    const appended = appendToVoice(
      base,
      { staffIndex: 0, voiceIndex: 0 },
      { pitches: [], percussion: ["crash"], beats: 2 },
    );
    const notes = appended.staves[0]?.voices[0]?.notes ?? [];
    const crashNotes = notes.filter((n) =>
      n.percussion?.some((h) => h.instrument === "crash"),
    );
    expect(crashNotes.length).toBe(2);
    expect(crashNotes[0]?.marks).toContain("tie-start");
    expect(crashNotes[1]?.marks).toContain("tie-end");
    const events = scoreToEvents(appended, "septimal").filter(
      (e) => e.instrument === "crash",
    );
    expect(events.length).toBe(1);
    const back = parseDsl(scoreToDsl(appended));
    expect(back.errors).toEqual([]);
    expect(normalized(back.score as Score)).toEqual(normalized(appended));
  });

  test("リアルタイム録音のクオンタイズで同時打ちが併合される", () => {
    const items = quantizeEvents(
      [
        { pitches: [], percussion: ["kick"], beat: 0.02, dynamic: "mf", accent: false },
        { pitches: [], percussion: ["hihat-closed"], beat: 0.05, dynamic: "mf", accent: false },
        { pitches: [], percussion: ["snare"], beat: 1.01, dynamic: "mf", accent: true },
      ],
      0.5,
      2,
      "mf",
    );
    expect(items[0]?.percussion?.sort()).toEqual(["hihat-closed", "kick"]);
    expect(items[0]?.beats).toBe(1);
    expect(items[1]?.percussion).toEqual(["snare"]);
    expect(items[1]?.marks).toContain("accent");
  });
});
