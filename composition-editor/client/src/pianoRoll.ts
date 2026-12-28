// ピアノロール表示の純粋ロジック (React/DOM/WebAudio 非依存)。
// Score を「横軸=拍 (0始まり)、縦軸=音高」の配置へ射影する。
// 小節番号の表示は1始まり。音域は曲の最低音〜最高音に余白を付けた
// 自動範囲で、最低1オクターブを確保する。打楽器は音高を持たないので
// 楽器ごとのレーンへ分ける (ティンパニは音高があるので音符側)。
// 参考: gemjam-piano-roll-visualization スキル (自動音域・0始まり拍と
// 1始まり小節番号・プレイヘッド分離の原則)。綴りと比が正本という
// 本エディタの立場は変えず、semi は表示座標としてだけ使う。

import {
  PERCUSSION_TABLE,
  barBeatsOf,
  barCount,
  type Pitch,
  type Score,
  type StaffClef,
} from "./music";

/** 声部の色分けパレット (明暗どちらの背景でも読める彩度)。
 *  デザイントークンではなくデータ側のカテゴリ色なので、純粋ロジック側に置く。 */
export const VOICE_COLORS: readonly string[] = [
  "#c05621", // 焼けた橙
  "#2f7f72", // 青緑
  "#3b6ea5", // 青
  "#7d4fa6", // 紫
  "#b84a3a", // 赤
  "#5a7d2a", // 緑
  "#a63d7a", // 桃
  "#8a6d1f", // 黄土
];

export function voiceColor(voiceIndex: number): string {
  return VOICE_COLORS[voiceIndex % VOICE_COLORS.length] ?? "#c05621";
}

const CLEF_LABELS: Record<StaffClef, string> = {
  treble: "ト音",
  bass: "ヘ音",
  percussion: "打楽器",
  "percussion-1": "打楽器1線",
};

export interface PianoRollVoice {
  index: number;
  staffIndex: number;
  clef: StaffClef;
  /** 声部1、声部2… (段をまたいだ通し番号) */
  label: string;
  clefLabel: string;
  color: string;
}

export interface PianoRollNote {
  id: string;
  voiceIndex: number;
  pitch: Pitch;
  semi: number;
  startBeat: number;
  beats: number;
  bar: number;
  beatInBar: number;
  tieStart: boolean;
  tieEnd: boolean;
  /** instrument:timpani 指定の有音高打楽器 */
  timpani: boolean;
}

export interface PianoRollPercussionItem {
  id: string;
  voiceIndex: number;
  instrument: string;
  startBeat: number;
  beats: number;
  bar: number;
  beatInBar: number;
}

export interface PianoRollLane {
  instrument: string;
  items: PianoRollPercussionItem[];
}

export interface BarStart {
  bar: number;
  startBeat: number;
}

export interface PianoRollLayout {
  /** 表示音域 (余白込み)。rows = maxSemi - minSemi + 1 */
  minSemi: number;
  maxSemi: number;
  rows: number;
  /** 横軸の長さ (拍)。最終小節の終わりまで丸める */
  totalBeats: number;
  totalBars: number;
  barBeats: number;
  /** 拍グリッドの間隔 (拍)。3/4なら1、6/8なら0.5 */
  beatUnit: number;
  barStarts: BarStart[];
  voices: PianoRollVoice[];
  notes: PianoRollNote[];
  lanes: PianoRollLane[];
  hasPitched: boolean;
}

const EPS = 1e-9;

/**
 * 小節の開始拍 (0始まり) を音符の bar / beatInBar から求める。
 * 弱起や不完全小節でも実際の小節線位置にグリッドが合う。
 * 音符のない小節は直前 + 1小節分で補う。
 */
export function barStartsOf(score: Score): BarStart[] {
  const totalBars = Math.max(1, barCount(score));
  const barBeats = barBeatsOf(score);
  const found = new Map<number, number>();
  for (const staff of score.staves)
    for (const voice of staff.voices)
      for (const note of voice.notes) {
        const start = note.startBeat - note.beatInBar;
        const prev = found.get(note.bar);
        if (prev === undefined || start < prev) found.set(note.bar, start);
      }
  const starts: BarStart[] = [];
  let cursor = 0;
  for (let bar = 1; bar <= totalBars; bar++) {
    const start = found.get(bar) ?? cursor;
    starts.push({ bar, startBeat: start });
    cursor = start + barBeats;
  }
  return starts;
}

export function buildPianoRollLayout(score: Score): PianoRollLayout {
  const voices: PianoRollVoice[] = [];
  const notes: PianoRollNote[] = [];
  const laneMap = new Map<string, PianoRollPercussionItem[]>();
  let minSemi = Infinity;
  let maxSemi = -Infinity;
  let maxEnd = 0;

  score.staves.forEach((staff, staffIndex) => {
    staff.voices.forEach((voice) => {
      const voiceIndex = voices.length;
      voices.push({
        index: voiceIndex,
        staffIndex,
        clef: staff.clef,
        label: `声部${voiceIndex + 1}`,
        clefLabel: CLEF_LABELS[staff.clef],
        color: voiceColor(voiceIndex),
      });
      voice.notes.forEach((note, noteIndex) => {
        maxEnd = Math.max(maxEnd, note.startBeat + note.beats);
        note.pitches.forEach((pitch, pitchIndex) => {
          minSemi = Math.min(minSemi, pitch.semi);
          maxSemi = Math.max(maxSemi, pitch.semi);
          notes.push({
            id: `n${voiceIndex}-${noteIndex}-${pitchIndex}`,
            voiceIndex,
            pitch,
            semi: pitch.semi,
            startBeat: note.startBeat,
            beats: note.beats,
            bar: note.bar,
            beatInBar: note.beatInBar,
            tieStart: note.marks.includes("tie-start"),
            tieEnd: note.marks.includes("tie-end"),
            timpani: note.marks.includes("instrument:timpani"),
          });
        });
        (note.percussion ?? []).forEach((head, headIndex) => {
          const item: PianoRollPercussionItem = {
            id: `p${voiceIndex}-${noteIndex}-${headIndex}`,
            voiceIndex,
            instrument: head.instrument,
            startBeat: note.startBeat,
            beats: note.beats,
            bar: note.bar,
            beatInBar: note.beatInBar,
          };
          const lane = laneMap.get(head.instrument);
          if (lane) lane.push(item);
          else laneMap.set(head.instrument, [item]);
        });
      });
    });
  });

  const hasPitched = notes.length > 0;
  if (!hasPitched) {
    // 空・打楽器のみ: 中央Cから1オクターブを既定の表示範囲にする
    minSemi = 60;
    maxSemi = 72;
  } else {
    minSemi -= 2;
    maxSemi += 2;
    if (maxSemi - minSemi < 12) {
      const mid = Math.round((minSemi + maxSemi) / 2);
      minSemi = mid - 6;
      maxSemi = minSemi + 12;
    }
    if (minSemi < 0) {
      maxSemi -= minSemi;
      minSemi = 0;
    }
    if (maxSemi > 127) {
      minSemi -= maxSemi - 127;
      maxSemi = 127;
    }
    minSemi = Math.max(0, minSemi);
  }

  const barBeats = barBeatsOf(score);
  const barStarts = barStartsOf(score);
  const totalBars = barStarts.length;
  const lastBarStart = barStarts[barStarts.length - 1]?.startBeat ?? 0;
  // 横軸は最終小節の終わりまで。音符が小節をはみ出す場合は
  // その分だけ小節単位で伸ばす。
  const barsFromLast = Math.max(
    1,
    Math.ceil((maxEnd - lastBarStart - EPS) / barBeats),
  );
  const totalBeats = Math.max(barBeats, lastBarStart + barsFromLast * barBeats);

  let beatUnit = 4 / score.time[1];
  while (barBeats / beatUnit > 24) beatUnit *= 2;

  const tableOrder = new Map<string, number>();
  PERCUSSION_TABLE.forEach((entry, i) => {
    if (!tableOrder.has(entry.name)) tableOrder.set(entry.name, i);
  });
  const lanes: PianoRollLane[] = [...laneMap.entries()]
    .map(([instrument, items]) => ({ instrument, items }))
    .sort(
      (a, b) =>
        (tableOrder.get(a.instrument) ?? Number.MAX_SAFE_INTEGER) -
        (tableOrder.get(b.instrument) ?? Number.MAX_SAFE_INTEGER),
    );

  notes.sort((a, b) => a.startBeat - b.startBeat || b.semi - a.semi);

  return {
    minSemi,
    maxSemi,
    rows: maxSemi - minSemi + 1,
    totalBeats,
    totalBars,
    barBeats,
    beatUnit,
    barStarts,
    voices,
    notes,
    lanes,
    hasPitched,
  };
}

/** 再生位置 (拍) で鳴っている音符・打楽器の id 集合。 */
export function activeIds(layout: PianoRollLayout, beat: number): Set<string> {
  const active = new Set<string>();
  for (const note of layout.notes)
    if (beat >= note.startBeat - EPS && beat < note.startBeat + note.beats - EPS)
      active.add(note.id);
  for (const lane of layout.lanes)
    for (const item of lane.items)
      if (beat >= item.startBeat - EPS && beat < item.startBeat + item.beats - EPS)
        active.add(item.id);
  return active;
}

/** スクラブ位置を範囲内へ収め、十六分音符 (0.25拍) へ吸着させる。 */
export function snapScrubBeat(beat: number, totalBeats: number): number {
  const maxStart = Math.max(0, totalBeats - 0.25);
  const snapped = Math.round(beat / 0.25) * 0.25;
  return Math.min(maxStart, Math.max(0, snapped));
}

/** 拍位置 (0始まり) を小節番号 (1始まり) と小節内の拍へ変換する。 */
export function positionAtBeat(
  layout: PianoRollLayout,
  beat: number,
): { bar: number; beatInBar: number } {
  const clamped = Math.min(layout.totalBeats, Math.max(0, beat));
  let current: BarStart = layout.barStarts[0] ?? { bar: 1, startBeat: 0 };
  for (const start of layout.barStarts) {
    if (start.startBeat <= clamped + EPS) current = start;
    else break;
  }
  return { bar: current.bar, beatInBar: clamped - current.startBeat };
}

function trimNumber(value: number): string {
  return String(Math.round(value * 100) / 100);
}

/** 「第3小節2拍目」のような表示。拍は1始まり。 */
export function formatPosition(layout: PianoRollLayout, beat: number): string {
  const { bar, beatInBar } = positionAtBeat(layout, beat);
  return `第${bar}小節${trimNumber(beatInBar + 1)}拍目`;
}

/** Score から直接、拍位置の表示文字列を作る (実行ログ用)。 */
export function scorePositionLabel(score: Score, beat: number): string {
  return formatPosition(buildPianoRollLayout(score), beat);
}

/** 拍位置が属する小節番号 (1始まり)。スクラブと開始小節の同期用。 */
export function scoreBarAtBeat(score: Score, beat: number): number {
  return positionAtBeat(buildPianoRollLayout(score), beat).bar;
}

/** 小節番号 (1始まり) の開始拍。弱起でも実際の小節線位置を返す。 */
export function scoreBarStartBeat(score: Score, bar: number): number {
  const starts = barStartsOf(score);
  return starts[bar - 1]?.startBeat ?? (bar - 1) * barBeatsOf(score);
}
