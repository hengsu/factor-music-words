// OMT2拡張チェック (非和声音・拍節的不協和・比分布) のテスト (bun test)。
// 運動分類と層推定は本体 (music.notation.nonchord / metrical /
// ratio-distribution) の判定を写し、和音推定はエディタ側の近似として
// 代表的な形 (経過音・掛留音・倚音など) で確かめる。

import { describe, expect, test } from "bun:test";
import { parseDsl, parsePitchToken, type Pitch, type Score } from "./music";
import { NIGHT_PIECE_DSL } from "./nightPiece";
import {
  accentedBeat,
  classifyNonchord,
  formatFraction,
  makeFraction,
  metricalDissonances,
  metricalLayers,
  nonchordTones,
  ratioDistribution,
  ratioToFraction,
  realignPeriod,
} from "./omt2Check";

function pitch(token: string): Pitch {
  const p = parsePitchToken(token);
  if (!p) throw new Error(`音高を解析できない: ${token}`);
  return p;
}

function dslScore(
  staves: string,
  opts: { tonic?: string; mode?: string; time?: string; tuning?: string } = {},
): Score {
  const tonic = opts.tonic ?? "c4";
  const mode = opts.mode ?? "major";
  const time = opts.time ?? "{ 4 4 }";
  const tuning = opts.tuning ?? "triadic";
  const parsed = parseDsl(`${tonic} [ ${tuning}-tuning [
${staves}
${tonic} >>tonic "${mode}" >>mode "${tuning}" >>tuning-name
${time} >>time
"テスト" score-title
] with-tuning ] with-tonic`);
  if (!parsed.score)
    throw new Error(parsed.errors.map((e) => e.message).join("; "));
  return parsed.score;
}

/** 旋律1声部 + 和音のバス声部 (C長調 4/4)。 */
function melodyOverChord(melody: string, bass: string): Score {
  return dslScore(`[ ${melody} ] voice
1array treble-staff
[ ${bass} ] voice
1array bass-staff
2array piano-staff 1array <score>`);
}

const C_CHORD_W = "[ c3 , e3 , g3 , ] cmn-raw chord w , barline ,";

describe("classifyNonchord (本体 classify-nonchord)", () => {
  test("順次-順次 同方向は経過音、戻れば刺繍音", () => {
    expect(classifyNonchord(pitch("e4"), pitch("d4"), pitch("c4"), false)).toBe("PT");
    expect(classifyNonchord(pitch("c4"), pitch("d4"), pitch("e4"), true)).toBe("PT");
    expect(classifyNonchord(pitch("c5"), pitch("d5"), pitch("c5"), false)).toBe("NT");
  });

  test("跳躍-順次は倚音、順次-逆向き跳躍は逸音", () => {
    expect(classifyNonchord(pitch("g4"), pitch("d5"), pitch("c5"), true)).toBe("APP");
    expect(classifyNonchord(pitch("c5"), pitch("d5"), pitch("g4"), false)).toBe("ESC");
    // 順次で入って同方向へ跳躍で出るものは分類なし
    expect(classifyNonchord(pitch("c5"), pitch("d5"), pitch("g5"), false)).toBeNull();
  });

  test("静止-順次下行は掛留音、上行は遅延音、静止-静止は保続音", () => {
    expect(classifyNonchord(pitch("f4"), pitch("f4"), pitch("e4"), true)).toBe("SUS");
    expect(classifyNonchord(pitch("c5"), pitch("c5"), pitch("d5"), true)).toBe("RET");
    expect(classifyNonchord(pitch("c3"), pitch("c3"), pitch("c3"), true)).toBe("PED");
  });

  test("到達して静止は先行音", () => {
    expect(classifyNonchord(pitch("e5"), pitch("b4"), pitch("b4"), false)).toBe("ANT");
  });

  test("未解決: 静止接近で離脱なしは強拍で掛留音、弱拍で保続音の断片", () => {
    expect(classifyNonchord(pitch("f4"), pitch("f4"), null, true)).toBe("SUS");
    expect(classifyNonchord(pitch("f4"), pitch("f4"), null, false)).toBe("PED");
    expect(classifyNonchord(pitch("f4"), pitch("f4"), pitch("c4"), true)).toBe("SUS");
  });

  test("未解決の倚音は強拍のときだけ、跳躍-跳躍と接近なしは分類なし", () => {
    expect(classifyNonchord(pitch("g4"), pitch("d5"), null, true)).toBe("APP");
    expect(classifyNonchord(pitch("g4"), pitch("d5"), null, false)).toBeNull();
    expect(classifyNonchord(pitch("c4"), pitch("g4"), pitch("c5"), true)).toBeNull();
    expect(classifyNonchord(null, pitch("d4"), pitch("c4"), true)).toBeNull();
  });

  test("半音の動きは順次、増二度は跳躍", () => {
    expect(classifyNonchord(pitch("e4"), pitch("f4"), pitch("fis4"), false)).toBe("PT");
    // F -> G# は増二度で跳躍、順次で離れれば倚音
    expect(classifyNonchord(pitch("f4"), pitch("gis4"), pitch("a4"), true)).toBe("APP");
  });
});

describe("accentedBeat (本体 accented-beat?)", () => {
  test("3/4 では2拍目も強拍、細分は弱拍", () => {
    expect(accentedBeat(0, [3, 4])).toBe(true);
    expect(accentedBeat(1, [3, 4])).toBe(true);
    expect(accentedBeat(2, [3, 4])).toBe(true);
    expect(accentedBeat(0.5, [3, 4])).toBe(false);
  });

  test("6/8 では八分が拍単位", () => {
    expect(accentedBeat(0.5, [6, 8])).toBe(true);
    expect(accentedBeat(0.25, [6, 8])).toBe(false);
  });
});

describe("nonchordTones (和音推定は近似)", () => {
  test("経過音: C和音の上で E-D-C の D", () => {
    const score = melodyOverChord(
      "e4 e , d4 e , c4 h , r q , barline ,",
      C_CHORD_W,
    );
    const tones = nonchordTones(score, "triadic");
    expect(tones).toHaveLength(1);
    const tone = tones[0];
    expect(tone?.kind).toBe("PT");
    expect(tone?.bar).toBe(1);
    expect(tone?.beat).toBe(0.5);
    expect(tone?.accented).toBe(false);
    expect(tone?.voice).toBe(0);
    // triadic では D は 10/9 なので D -> C の解決比は 9/10
    expect(tone?.resolutionRatio && formatFraction(tone.resolutionRatio)).toBe("9/10");
  });

  test("刺繍音と逸音", () => {
    const neighbour = melodyOverChord(
      "c5 e , d5 e , c5 h , r q , barline ,",
      C_CHORD_W,
    );
    expect(nonchordTones(neighbour, "triadic").map((t) => t.kind)).toEqual(["NT"]);
    const escape = melodyOverChord(
      "c5 e , d5 e , g4 h , r q , barline ,",
      C_CHORD_W,
    );
    expect(nonchordTones(escape, "triadic").map((t) => t.kind)).toEqual(["ESC"]);
  });

  test("倚音: 跳躍して D に着き C へ解決", () => {
    const score = melodyOverChord(
      "g4 q , d5 q , c5 h , barline ,",
      C_CHORD_W,
    );
    const tones = nonchordTones(score, "triadic");
    expect(tones.map((t) => t.kind)).toEqual(["APP"]);
    expect(tones[0]?.accented).toBe(true);
    expect(tones[0]?.beat).toBe(1);
  });

  test("掛留音: タイで持ち越した F が C和音の上で E へ解決し、位置は和声の変わる拍", () => {
    const score = melodyOverChord(
      "f4 q tie-start , f4 q tie-end , e4 h , barline ,",
      "[ f2 , a2 , c3 , ] cmn-raw chord q , [ c3 , e3 , g3 , ] cmn-raw chord q , [ c3 , e3 , g3 , ] cmn-raw chord h , barline ,",
    );
    const tones = nonchordTones(score, "triadic");
    expect(tones.map((t) => t.kind)).toEqual(["SUS"]);
    expect(tones[0]?.bar).toBe(1);
    expect(tones[0]?.beat).toBe(1);
    // F (4/3) -> E (5/4) は 15/16
    expect(
      tones[0]?.resolutionRatio && formatFraction(tones[0].resolutionRatio),
    ).toBe("15/16");
  });

  test("遅延音: 持ち越した C が G和音の上で D へ上がる", () => {
    const score = melodyOverChord(
      "c5 q tie-start , c5 q tie-end , d5 h , barline ,",
      "[ c3 , e3 , g3 , ] cmn-raw chord q , [ g2 , b2 , d3 , ] cmn-raw chord q , [ g2 , b2 , d3 , ] cmn-raw chord h , barline ,",
    );
    expect(nonchordTones(score, "triadic").map((t) => t.kind)).toEqual(["RET"]);
  });

  test("先行音: 次の和音の音が半拍早く来てそのまま残る", () => {
    const score = melodyOverChord(
      "e5 q. , b4 e , b4 h , barline ,",
      "[ c3 , e3 , g3 , ] cmn-raw chord h , [ g2 , b2 , d3 , ] cmn-raw chord h , barline ,",
    );
    const tones = nonchordTones(score, "triadic");
    expect(tones.map((t) => t.kind)).toEqual(["ANT"]);
    expect(tones[0]?.beat).toBe(1.5);
  });

  test("保続音: 主音ペダルの上で和音が離れて戻る", () => {
    const score = dslScore(`[ [ e4 , g4 , ] cmn-raw chord w , barline ,
  [ g3 , b3 , d4 , ] cmn-raw chord w , barline ,
  [ e4 , g4 , ] cmn-raw chord w , barline ,
  [ e4 , g4 , ] cmn-raw chord w , barline , ] voice
1array treble-staff
[ c3 w tie-start , barline , c3 w tie-end tie-start , barline ,
  c3 w tie-end , barline , c3 w , barline , ] voice
1array bass-staff
2array piano-staff 1array <score>`);
    const tones = nonchordTones(score, "triadic");
    expect(tones.map((t) => t.kind)).toEqual(["PED"]);
    expect(tones[0]?.bar).toBe(2);
    expect(tones[0]?.voice).toBe(1);
  });

  test("和音だけの曲では非和声音なし", () => {
    const score = melodyOverChord("e4 q , g4 q , c5 h , barline ,", C_CHORD_W);
    expect(nonchordTones(score, "triadic")).toEqual([]);
  });

  test("夜の窓辺: 分類は有効な種別のみ、位置は28小節以内", () => {
    const parsed = parseDsl(NIGHT_PIECE_DSL);
    if (!parsed.score) throw new Error("夜の窓辺を解析できない");
    const tones = nonchordTones(parsed.score, "septimal");
    expect(tones.length).toBeGreaterThan(0);
    for (const tone of tones) {
      expect(["PT", "NT", "APP", "ESC", "SUS", "RET", "ANT", "PED"]).toContain(
        tone.kind,
      );
      expect(tone.bar).toBeGreaterThanOrEqual(1);
      expect(tone.bar).toBeLessThanOrEqual(28);
    }
  });
});

describe("拍節的不協和 (本体 metrical)", () => {
  test("realignPeriod: 1 と 3/2 は3拍、3 と 4 は12拍", () => {
    expect(formatFraction(realignPeriod(makeFraction(1, 1), makeFraction(3, 2)))).toBe("3");
    expect(formatFraction(realignPeriod(makeFraction(3, 1), makeFraction(4, 1)))).toBe("12");
  });

  test("3対2のグルーピング", () => {
    const score = dslScore(
      `[ c5 q , c5 q , c5 q , barline ,
  c5 q , c5 q , c5 q , barline , ] voice
1array treble-staff
[ c3 q. , c3 q. , barline ,
  c3 q. , c3 q. , barline , ] voice
1array bass-staff
2array piano-staff 1array <score>`,
      { time: "{ 3 4 }" },
    );
    const { layers, findings } = metricalDissonances(score);
    expect(layers).toHaveLength(2);
    expect(findings).toHaveLength(1);
    expect(findings[0]?.kind).toBe("grouping");
    expect(findings[0] && formatFraction(findings[0].realign)).toBe("3");
  });

  test("半拍ずれた同周期は転位型", () => {
    const score = dslScore(`[ c5 q , c5 q , c5 q , c5 q , barline , ] voice
1array treble-staff
[ r e , c3 q , c3 q , c3 q , c3 e , barline , ] voice
1array bass-staff
2array piano-staff 1array <score>`);
    const { findings } = metricalDissonances(score);
    expect(findings).toHaveLength(1);
    expect(findings[0]?.kind).toBe("displacement");
    expect(
      findings[0] && formatFraction(findings[0].layers[1].phase),
    ).toBe("1/2");
  });

  test("整数比の細分 (2分音符対4分音符) は協和で無報告", () => {
    const score = dslScore(`[ c5 q , c5 q , c5 q , c5 q , barline ,
  c5 q , c5 q , c5 q , c5 q , barline , ] voice
1array treble-staff
[ c3 h , c3 h , barline , c3 h , c3 h , barline , ] voice
1array bass-staff
2array piano-staff 1array <score>`);
    const { layers, findings } = metricalDissonances(score);
    expect(layers).toHaveLength(2);
    expect(findings).toEqual([]);
  });

  test("等間隔3音では層にならない (4音以上が条件)", () => {
    const score = dslScore(`[ c5 q , c5 q , c5 q , r q , barline , ] voice
1array treble-staff
1array <score>`);
    expect(metricalLayers(score)).toEqual([]);
  });

  test("変化に富むリズムは層にならず無報告", () => {
    const score = dslScore(`[ c5 e , c5 q , c5 e , c5 q. , c5 e , barline ,
  c5 q , c5 e , c5 h , c5 e , barline , ] voice
1array treble-staff
[ c3 h. , c3 q , barline , c3 e , c3 q. , c3 h , barline , ] voice
1array bass-staff
2array piano-staff 1array <score>`);
    const { layers, findings } = metricalDissonances(score);
    expect(layers).toEqual([]);
    expect(findings).toEqual([]);
  });

  test("4/4 の中の3拍オスティナートは拍子とのグルーピング", () => {
    const score = dslScore(`[ c5 h. , c5 q tie-start , barline ,
  c5 h tie-end , c5 h tie-start , barline ,
  c5 q tie-end , c5 h. , barline ,
  c5 h. , r q , barline , ] voice
1array treble-staff
1array <score>`);
    // 発音は 0,3,6,9,12 拍 (周期3) の等間隔5音
    const { layers, findings } = metricalDissonances(score);
    expect(layers).toHaveLength(1);
    expect(layers[0] && formatFraction(layers[0].period)).toBe("3");
    expect(findings).toHaveLength(1);
    expect(findings[0]?.kind).toBe("grouping");
    expect(findings[0]?.layers[1].voice).toBe(-1);
    expect(findings[0] && formatFraction(findings[0].realign)).toBe("12");
  });

  test("打楽器の等間隔打撃も層になる", () => {
    const score = dslScore(`[ kick q , kick q , kick q , kick q , barline , ] voice
1array percussion-staff
[ r e , snare q , snare q , snare q , snare e , barline , ] voice
1array percussion-staff
2array <score>`);
    const { findings } = metricalDissonances(score);
    expect(findings.map((f) => f.kind)).toEqual(["displacement"]);
  });
});

describe("比分布 (本体 ratio-distribution)", () => {
  test("長三和音: 5/4・3/2・6/5 が各4拍、コンマ摩擦なし", () => {
    const score = dslScore(`[ [ c4 , e4 , g4 , ] cmn-raw chord w , barline , ] voice
1array treble-staff
1array <score>`);
    const summary = ratioDistribution(score, "triadic");
    expect(summary.sonorities).toBe(1);
    expect(summary.commaFriction).toBe(0);
    expect(summary.otherWeight).toBe(0);
    const byRatio = new Map(summary.top.map((c) => [c.ratio, c.weight]));
    expect(byRatio.get("5/4")).toBe(4);
    expect(byRatio.get("3/2")).toBe(4);
    expect(byRatio.get("6/5")).toBe(4);
    expect(summary.totalWeight).toBe(12);
  });

  test("短三和音は長三和音と同じ分布 (転回を見ない限界も本体どおり)", () => {
    const major = dslScore(`[ [ c4 , e4 , g4 , ] cmn-raw chord w , barline , ] voice
1array treble-staff
1array <score>`);
    const minor = dslScore(`[ [ c4 , ees4 , g4 , ] cmn-raw chord w , barline , ] voice
1array treble-staff
1array <score>`);
    const a = ratioDistribution(major, "triadic").top;
    const b = ratioDistribution(minor, "triadic").top;
    expect(b).toEqual(a);
  });

  test("コンマ摩擦: コンマ上げした同音とのペアが 81/80 になる", () => {
    const score = dslScore(`[ c4 w , barline , ] voice
1array treble-staff
[ c4 comma-up w , barline , ] voice
1array bass-staff
2array piano-staff 1array <score>`);
    const summary = ratioDistribution(score, "triadic");
    expect(summary.commaFriction).toBe(4);
    expect(summary.top[0]?.ratio).toBe("81/80");
  });

  test("meantone の五度は分数に復元できず「その他」に入る", () => {
    const score = dslScore(
      `[ [ c4 , g4 , ] cmn-raw chord w , barline , ] voice
1array treble-staff
1array <score>`,
      { tuning: "meantone" },
    );
    const summary = ratioDistribution(score, "meantone");
    expect(summary.otherWeight).toBe(4);
    expect(summary.top.map((c) => c.ratio)).toEqual(["その他"]);
  });

  test("単音だけでは同時音なし", () => {
    const score = dslScore(`[ c4 q , d4 q , e4 q , f4 q , barline , ] voice
1array treble-staff
1array <score>`);
    const summary = ratioDistribution(score, "triadic");
    expect(summary.sonorities).toBe(0);
    expect(summary.top).toEqual([]);
    expect(summary.totalWeight).toBe(0);
  });

  test("ratioToFraction: 上限と許容セント", () => {
    expect(ratioToFraction(1.5, 128, 0.5)).toEqual({ n: 3, d: 2 });
    expect(ratioToFraction(81 / 80, 128, 0.5)).toEqual({ n: 81, d: 80 });
    // meantone の五度 (5 の四乗根) は上限128・0.5セントでは復元できない
    expect(ratioToFraction(Math.pow(5, 0.25), 128, 0.5)).toBeNull();
  });

  test("夜の窓辺 (septimal): 分布が取れ、7/4 系の成分を含む", () => {
    const parsed = parseDsl(NIGHT_PIECE_DSL);
    if (!parsed.score) throw new Error("夜の窓辺を解析できない");
    const summary = ratioDistribution(parsed.score, "septimal");
    expect(summary.sonorities).toBeGreaterThan(0);
    expect(summary.totalWeight).toBeGreaterThan(0);
    expect(summary.top.length).toBeGreaterThan(0);
    expect(summary.top.length).toBeLessThanOrEqual(5);
    expect(summary.commaFriction).toBeGreaterThanOrEqual(0);
  });
});
