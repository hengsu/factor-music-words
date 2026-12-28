// 演奏パッドタブの UI。配置・追記・クオンタイズの純粋ロジックは
// push.ts、発音は audio.ts の Player (Karplus-Strong) を使う。
// 設計は PUSH-TAB-DESIGN.md の決定事項と未決事項の確定15項目に従う。

import { useEffect, useMemo, useRef, useState } from "react";
import type { Player } from "./audio";
import { barBeatsOf, pitchName, type Pitch, type Score } from "./music";
import {
  DYNAMIC_VELOCITY,
  addPercussionStaff,
  buildDrumGrid,
  PUSH_DURATIONS,
  PUSH_DYNAMICS,
  PUSH_LAYOUTS,
  appendSequence,
  appendToVoice,
  buildPushGrid,
  durationBeats,
  dynamicMarks,
  getVoice,
  lastDynamic,
  listVoices,
  nextPosition,
  normalizeChord,
  originLabel,
  quantizeEvents,
  type DrumPad,
  type PushInputMode,
  type PushLayout,
  type PushPad,
  type RecordedEvent,
  type VoiceRef,
} from "./push";

export interface PushSettingsState {
  pushLayout?: PushLayout;
  pushMode?: PushInputMode;
  pushDuration?: "w" | "h" | "q" | "e" | "s";
  pushDotted?: boolean;
  pushVoice?: string;
  pushOctave?: number;
  pushDynamic?: "pp" | "p" | "mp" | "mf" | "f" | "ff";
  pushQuantize?: "q" | "e" | "s";
  pushRecord?: boolean;
}

const btn =
  "rounded-lg border border-[var(--color-border)] bg-[var(--color-bg-inset)] px-3 py-1.5 type-body text-[var(--color-text-primary)] active:opacity-70 disabled:opacity-40";
const btnAccent =
  "rounded-lg bg-[var(--color-accent)] px-3 py-1.5 type-body font-bold text-[var(--color-on-accent)] active:opacity-80 disabled:opacity-40";
const inputCls =
  "rounded-lg border border-[var(--color-border)] bg-[var(--color-bg-surface)] px-2 py-1.5 type-body text-[var(--color-text-primary)]";
const labelCls = "type-supporting font-bold text-[var(--color-text-secondary)]";

function formatBeat(beatInBar: number): string {
  const beat = beatInBar + 1;
  return Number.isInteger(beat) ? String(beat) : String(Math.round(beat * 100) / 100);
}

export function PushPanel({
  score,
  disabledReason,
  tuning,
  tempo,
  volume,
  playerRef,
  settings,
  onSettingsChange,
  onCommit,
  onUndo,
  canUndo,
  addLog,
}: {
  score: Score | null;
  disabledReason: string | null;
  tuning: string;
  tempo: number;
  volume: number;
  playerRef: React.RefObject<Player | null>;
  settings: PushSettingsState;
  onSettingsChange: (patch: PushSettingsState) => void;
  onCommit: (next: Score, label: string) => void;
  onUndo: () => void;
  canUndo: boolean;
  addLog: (line: string) => void;
}) {
  const layout = settings.pushLayout ?? "scale";
  const mode = settings.pushMode ?? "step";
  const durationTok = settings.pushDuration ?? "q";
  const dotted = settings.pushDotted ?? false;
  const octaveShift = settings.pushOctave ?? 0;
  const quantizeTok = settings.pushQuantize ?? "e";
  const record = settings.pushRecord ?? true;

  const voices = useMemo(() => (score ? listVoices(score) : []), [score]);
  const voiceRef: VoiceRef = useMemo(() => {
    const [si, vi] = (settings.pushVoice ?? "0:0").split(":").map(Number);
    const found = voices.find(
      (v) => v.ref.staffIndex === si && v.ref.voiceIndex === vi,
    );
    return found?.ref ?? voices[0]?.ref ?? { staffIndex: 0, voiceIndex: 0 };
  }, [settings.pushVoice, voices]);
  const voiceLabel =
    voices.find(
      (v) =>
        v.ref.staffIndex === voiceRef.staffIndex &&
        v.ref.voiceIndex === voiceRef.voiceIndex,
    )?.label ?? "声部なし";

  const dynamic =
    settings.pushDynamic ??
    (score ? lastDynamic(score, voiceRef) : null) ??
    "mf";

  const [accentArm, setAccentArm] = useState(false);
  const [pedal, setPedal] = useState(false);
  const [activePads, setActivePads] = useState<ReadonlySet<number>>(new Set());
  // 遅延補正値は端末依存のため保存しない (設計12)
  const [latencyMs, setLatencyMs] = useState(0);
  const [phase, setPhase] = useState<"idle" | "countin" | "recording">("idle");
  const [beatIndicator, setBeatIndicator] = useState(0);

  const pendingChordRef = useRef(new Map<number, PushPad>());
  const pendingDrumsRef = useRef(new Map<number, DrumPad>());
  const activePointersRef = useRef(new Map<number, number>());
  const pedalPendingRef = useRef<"pedal-start" | "pedal-end" | null>(null);
  const eventsRef = useRef<RecordedEvent[]>([]);
  const recordStartRef = useRef(0);
  const timerRef = useRef<number | null>(null);

  const disabled = disabledReason !== null || !score;
  const beats = durationBeats(durationTok, dotted);
  const grid = useMemo(
    () =>
      score
        ? buildPushGrid({
            layout,
            tonic: score.tonic,
            mode: score.mode,
            tuning,
            octaveShift,
          })
        : [],
    [score, layout, tuning, octaveShift],
  );
  const isDrums = layout === "drums";
  const drumGrid = useMemo(() => buildDrumGrid(), []);
  const next = score ? nextPosition(score, voiceRef) : null;
  const origin = score
    ? originLabel({ layout, tonic: score.tonic, mode: score.mode, tuning, octaveShift })
    : "-";

  useEffect(
    () => () => {
      if (timerRef.current !== null) window.clearInterval(timerRef.current);
    },
    [],
  );

  const takePedalMarks = (): string[] => {
    const pending = pedalPendingRef.current;
    pedalPendingRef.current = null;
    return pending ? [pending] : [];
  };

  const commitChord = (pads: PushPad[]) => {
    if (!score || pads.length === 0) return;
    const pitches = normalizeChord(pads.map((p) => p.pitch));
    const marks = [
      ...dynamicMarks(score, voiceRef, dynamic, accentArm),
      ...takePedalMarks(),
    ];
    const nextScore = appendToVoice(score, voiceRef, { pitches, beats, marks });
    const names = pitches.map((p) => pitchName(p)).join(" ");
    onCommit(nextScore, `演奏パッド入力 ${names} (${beats}拍) → ${voiceLabel}末尾`);
    const warned = pads.filter((p) => p.warning);
    if (warned.length > 0)
      addLog(
        `演奏パッド警告: ${warned.map((p) => p.name).join(" ")} は調律表とのずれがコンマ指数で表せないため、最も近いコンマ指数で保持しました (残差 ${warned.map((p) => p.residualCents.toFixed(1)).join(", ")}セント)`,
      );
    setAccentArm(false);
  };

  const commitDrums = (pads: DrumPad[]) => {
    if (!score || pads.length === 0) return;
    const instruments = pads
      .map((pad) => pad.instrument)
      .filter((name): name is string => name !== null);
    if (instruments.length === 0) return;
    const marks = [
      ...dynamicMarks(score, voiceRef, dynamic, accentArm),
      ...takePedalMarks(),
    ];
    const nextScore = appendToVoice(score, voiceRef, {
      pitches: [],
      percussion: instruments,
      beats,
      marks,
    });
    onCommit(
      nextScore,
      `演奏パッド ドラム入力 ${instruments.join(" ")} (${beats}拍) → ${voiceLabel}末尾`,
    );
    setAccentArm(false);
  };

  const pressDrum = (pad: DrumPad, pointerId: number) => {
    if (disabled || pad.disabled || !pad.instrument) return;
    const velocity =
      (DYNAMIC_VELOCITY[dynamic] ?? 0.72) * (accentArm ? 1.3 : 1);
    playerRef.current?.playDrum(pad.instrument, volume, velocity);
    activePointersRef.current.set(pointerId, pad.index);
    setActivePads((prev) => new Set(prev).add(pad.index));
    if (mode === "realtime") {
      if (phase === "recording") {
        const beatMs = 60000 / tempo;
        eventsRef.current.push({
          pitches: [],
          percussion: [pad.instrument],
          beat:
            (performance.now() - recordStartRef.current - latencyMs) / beatMs,
          dynamic,
          accent: accentArm,
        });
        setAccentArm(false);
      }
    } else {
      pendingDrumsRef.current.set(pad.index, pad);
    }
  };

  const pressPad = (pad: PushPad, pointerId: number) => {
    if (disabled || pad.disabled) return;
    const velocity =
      (DYNAMIC_VELOCITY[dynamic] ?? 0.72) * (accentArm ? 1.3 : 1);
    playerRef.current?.playPad(pad.freq, volume, velocity, pedal);
    activePointersRef.current.set(pointerId, pad.index);
    setActivePads((prev) => new Set(prev).add(pad.index));
    if (mode === "realtime") {
      if (phase === "recording") {
        const beatMs = 60000 / tempo;
        eventsRef.current.push({
          pitches: [{ ...pad.pitch }],
          beat:
            (performance.now() - recordStartRef.current - latencyMs) / beatMs,
          dynamic,
          accent: accentArm,
        });
        setAccentArm(false);
      }
    } else {
      pendingChordRef.current.set(pad.index, pad);
    }
  };

  const releasePointer = (pointerId: number) => {
    const padIndex = activePointersRef.current.get(pointerId);
    activePointersRef.current.delete(pointerId);
    if (padIndex !== undefined)
      setActivePads((prev) => {
        const nextSet = new Set(prev);
        if (![...activePointersRef.current.values()].includes(padIndex))
          nextSet.delete(padIndex);
        return nextSet;
      });
    // 和音は指を全部離して確定する (設計5)
    if (mode === "step" && activePointersRef.current.size === 0) {
      const pads = [...pendingChordRef.current.values()];
      pendingChordRef.current.clear();
      const drumPads = [...pendingDrumsRef.current.values()];
      pendingDrumsRef.current.clear();
      if (drumPads.length > 0) {
        if (record) commitDrums(drumPads);
        else setAccentArm(false);
      } else if (pads.length > 0) {
        if (record) commitChord(pads);
        else setAccentArm(false);
      }
    }
  };

  const handlePointerMove = (e: React.PointerEvent) => {
    if (!activePointersRef.current.has(e.pointerId)) return;
    const el = document.elementFromPoint(e.clientX, e.clientY);
    const padEl = el?.closest<HTMLElement>("[data-pad-index]");
    if (!padEl) return;
    const index = Number(padEl.dataset.padIndex);
    if (activePointersRef.current.get(e.pointerId) === index) return;
    // 滑走はグリッサンドとして新しいパッドを鳴らす (設計11)
    if (isDrums) {
      const drumPad = drumGrid[index];
      if (drumPad && !drumPad.disabled) pressDrum(drumPad, e.pointerId);
      return;
    }
    const pad = grid[index];
    if (pad && !pad.disabled) pressPad(pad, e.pointerId);
  };

  const insertRest = () => {
    if (!score || disabled) return;
    const nextScore = appendToVoice(score, voiceRef, {
      pitches: [],
      beats,
      marks: takePedalMarks(),
    });
    onCommit(nextScore, `演奏パッド入力 休符 (${beats}拍) → ${voiceLabel}末尾`);
  };

  const insertTie = () => {
    if (!score || disabled) return;
    const voice = getVoice(score, voiceRef);
    const last = voice?.notes[voice.notes.length - 1];
    if (!last || (last.pitches.length === 0 && !last.percussion?.length)) {
      addLog("演奏パッド: タイで伸ばす音がありません");
      return;
    }
    const pitches: Pitch[] = last.pitches.map((p) => ({ ...p }));
    const percussion = (last.percussion ?? []).map((h) => h.instrument);
    // 打楽器のタイは再発音なしで伸ばす (小節またぎ分割と同じ扱い)
    const marks = takePedalMarks();
    const percTie = percussion.length > 0 && pitches.length === 0;
    if (percTie) marks.push("tie-end");
    const nextScore = appendToVoice(score, voiceRef, {
      pitches,
      ...(percussion.length > 0 ? { percussion } : {}),
      beats,
      marks,
      tieFromPrevious: true,
    });
    if (percTie) {
      const nextVoice = getVoice(nextScore, voiceRef);
      const prevNote = nextVoice?.notes[(voice?.notes.length ?? 1) - 1];
      if (prevNote && !prevNote.marks.includes("tie-start"))
        prevNote.marks.push("tie-start");
    }
    onCommit(
      nextScore,
      `演奏パッド入力 タイ ${[...pitches.map((p) => pitchName(p)), ...percussion].join(" ")} +${beats}拍`,
    );
  };

  const stopRealtime = (commit: boolean) => {
    if (timerRef.current !== null) {
      window.clearInterval(timerRef.current);
      timerRef.current = null;
    }
    const wasRecording = phase === "recording";
    setPhase("idle");
    setBeatIndicator(0);
    if (!commit || !wasRecording || !score) {
      eventsRef.current = [];
      return;
    }
    const beatMs = 60000 / tempo;
    const stopBeat = (performance.now() - recordStartRef.current) / beatMs;
    const gridBeats = durationBeats(quantizeTok, false);
    const items = quantizeEvents(
      eventsRef.current,
      gridBeats,
      stopBeat,
      lastDynamic(score, voiceRef),
    );
    eventsRef.current = [];
    if (items.length === 0) {
      addLog("演奏パッド リアルタイム録音: 音がなかったため何も追加しませんでした");
      return;
    }
    if (pedal) {
      const firstPitched = items.find(
        (item) => item.pitches.length > 0 || (item.percussion?.length ?? 0) > 0,
      );
      if (firstPitched)
        firstPitched.marks = [...(firstPitched.marks ?? []), "pedal-start"];
    }
    const noteCount = items.filter(
      (item) => item.pitches.length > 0 || (item.percussion?.length ?? 0) > 0,
    ).length;
    onCommit(
      appendSequence(score, voiceRef, items),
      `演奏パッド リアルタイム録音 ${noteCount}音をクオンタイズして ${voiceLabel}末尾へ追加`,
    );
  };

  const startRealtime = () => {
    if (!score || disabled || phase !== "idle") return;
    const barBeats = Math.max(1, Math.round(barBeatsOf(score)));
    const beatMs = 60000 / tempo;
    const countinStart = performance.now();
    recordStartRef.current = countinStart + barBeats * beatMs;
    eventsRef.current = [];
    setPhase("countin");
    addLog(`演奏パッド リアルタイム録音: カウントイン ${barBeats}拍 (♩=${tempo})`);
    let nextClick = 0;
    timerRef.current = window.setInterval(() => {
      const now = performance.now();
      while (countinStart + nextClick * beatMs <= now) {
        playerRef.current?.click(volume, nextClick % barBeats === 0);
        setBeatIndicator((nextClick % barBeats) + 1);
        if (nextClick === barBeats) {
          setPhase("recording");
          addLog("演奏パッド リアルタイム録音: 録音開始");
        }
        nextClick++;
      }
    }, 25);
  };

  const togglePedal = () => {
    const nextPedal = !pedal;
    setPedal(nextPedal);
    pedalPendingRef.current = nextPedal ? "pedal-start" : "pedal-end";
    addLog(nextPedal ? "演奏パッド ペダル: 踏む" : "演奏パッド ペダル: 離す");
  };

  const rows = [7, 6, 5, 4, 3, 2, 1, 0];

  return (
    <div className="rounded-xl border border-[var(--color-border)] bg-[var(--color-bg-surface)] p-3">
      <div className="flex flex-wrap items-center gap-2">
        <h3 className="font-serif-jp font-bold">演奏パッド</h3>
        <span className="type-body text-[var(--color-text-secondary)]" role="status">
          {next
            ? `次は第${next.bar}小節 ${formatBeat(next.beatInBar)}拍目 (${voiceLabel}の末尾)`
            : "声部がありません"}
        </span>
        {isDrums ? (
          <span className="type-body text-[var(--color-text-secondary)]">
            楽器表56件を全面配置 (最上段は空き)
          </span>
        ) : (
          <span className="type-body text-[var(--color-text-secondary)]">
            原点 {origin}
            {layout === "lattice" ? " (左から4列目・下から4段目)" : " (左下)"}
          </span>
        )}
        {phase !== "idle" && (
          <span className="type-body font-bold text-[var(--color-error)]" role="status">
            {phase === "countin" ? "カウントイン" : "● 録音中"} {beatIndicator}拍目
          </span>
        )}
      </div>

      {disabledReason && (
        <p className="pt-2 type-body text-[var(--color-error)]" role="alert">
          演奏パッド入力は無効です: {disabledReason}
        </p>
      )}

      <div className="flex flex-wrap items-center gap-1 pt-3">
        <span className={labelCls}>配置</span>
        <div className="flex gap-1" role="group" aria-label="演奏パッド配置">
          {PUSH_LAYOUTS.map((l) => (
            <button
              key={l.id}
              type="button"
              className={layout === l.id ? btnAccent : btn}
              aria-pressed={layout === l.id}
              onClick={() => {
                if (l.id === "drums" && score) {
                  const percVoice = voices.find((v) =>
                    (score.staves[v.ref.staffIndex]?.clef ?? "").startsWith(
                      "percussion",
                    ),
                  );
                  onSettingsChange({
                    pushLayout: l.id,
                    ...(percVoice
                      ? {
                          pushVoice: `${percVoice.ref.staffIndex}:${percVoice.ref.voiceIndex}`,
                        }
                      : {}),
                  });
                } else {
                  onSettingsChange({ pushLayout: l.id });
                }
              }}
            >
              {l.label}
            </button>
          ))}
        </div>
        <span className={labelCls}>方式</span>
        <div className="flex gap-1" role="group" aria-label="演奏パッド入力方式">
          <button
            type="button"
            className={mode === "step" ? btnAccent : btn}
            aria-pressed={mode === "step"}
            onClick={() => onSettingsChange({ pushMode: "step" })}
          >
            ステップ入力
          </button>
          <button
            type="button"
            className={mode === "realtime" ? btnAccent : btn}
            aria-pressed={mode === "realtime"}
            onClick={() => onSettingsChange({ pushMode: "realtime" })}
          >
            リアルタイム録音
          </button>
        </div>
        <label className={labelCls} htmlFor="push-voice">
          声部
        </label>
        <select
          id="push-voice"
          aria-label="演奏パッド声部"
          className={inputCls}
          value={`${voiceRef.staffIndex}:${voiceRef.voiceIndex}`}
          onChange={(e) => onSettingsChange({ pushVoice: e.target.value })}
        >
          {voices.map((v) => (
            <option
              key={`${v.ref.staffIndex}:${v.ref.voiceIndex}`}
              value={`${v.ref.staffIndex}:${v.ref.voiceIndex}`}
            >
              {v.label}
            </option>
          ))}
        </select>
        <button
          type="button"
          className={record ? btnAccent : btn}
          aria-pressed={record}
          aria-label="演奏パッド入力の有効無効"
          onClick={() => onSettingsChange({ pushRecord: !record })}
        >
          {record ? "入力: する" : "入力: 演奏のみ"}
        </button>
        {isDrums && (
          <>
            <button
              type="button"
              className={btn}
              disabled={disabled}
              onClick={() => {
                if (!score) return;
                const nextScore = addPercussionStaff(score, "percussion");
                onSettingsChange({
                  pushVoice: `${nextScore.staves.length - 1}:0`,
                });
                onCommit(nextScore, "演奏パッド: 打楽器段 (5線) を追加");
              }}
            >
              打楽器段を追加 (5線)
            </button>
            <button
              type="button"
              className={btn}
              disabled={disabled}
              onClick={() => {
                if (!score) return;
                const nextScore = addPercussionStaff(score, "percussion-1");
                onSettingsChange({
                  pushVoice: `${nextScore.staves.length - 1}:0`,
                });
                onCommit(nextScore, "演奏パッド: 打楽器段 (1線) を追加");
              }}
            >
              打楽器段を追加 (1線)
            </button>
          </>
        )}
      </div>

      <div
        className="grid grid-cols-8 gap-1 pt-3 select-none [touch-action:none]"
        role="group"
        aria-label="演奏パッド 8×8"
        onPointerMove={handlePointerMove}
        onPointerUp={(e) => releasePointer(e.pointerId)}
        onPointerCancel={(e) => releasePointer(e.pointerId)}
        onContextMenu={(e) => e.preventDefault()}
      >
        {isDrums
          ? rows.map((row) =>
              drumGrid
                .filter((pad) => pad.row === row)
                .map((pad) => {
                  const active = activePads.has(pad.index);
                  return (
                    <button
                      key={pad.index}
                      type="button"
                      data-pad-index={pad.index}
                      aria-label={
                        pad.instrument
                          ? `ドラムパッド ${pad.instrument} (${pad.short})${pad.gm === null ? " GM対応なし" : ` GM${pad.gm}`}`
                          : "空きパッド"
                      }
                      title={
                        pad.instrument
                          ? `${pad.instrument} (${pad.short})${pad.gm === null ? " — GMドラムマップに対応なし" : ` — GM ${pad.gm}`}`
                          : ""
                      }
                      disabled={disabled || pad.disabled}
                      className={`flex aspect-square min-h-11 flex-col items-center justify-center rounded-lg border border-[var(--color-border)] px-0.5 py-1 leading-tight ${
                        pad.row <= 1
                          ? "bg-[var(--color-bg-inset)] text-[var(--color-text-primary)]"
                          : "bg-[var(--color-bg-body)] text-[var(--color-text-primary)]"
                      } ${active ? "brightness-125 ring-2 ring-[var(--color-text-primary)] ring-inset" : ""} disabled:opacity-30`}
                      onPointerDown={(e) => {
                        e.preventDefault();
                        pressDrum(pad, e.pointerId);
                      }}
                      onClick={(e) => {
                        if (e.detail !== 0 || disabled || pad.disabled || !pad.instrument)
                          return;
                        const velocity =
                          (DYNAMIC_VELOCITY[dynamic] ?? 0.72) *
                          (accentArm ? 1.3 : 1);
                        playerRef.current?.playDrum(pad.instrument, volume, velocity);
                        if (mode === "step" && record) commitDrums([pad]);
                        else setAccentArm(false);
                      }}
                    >
                      <span className="type-pad font-bold break-all sm:type-supporting">
                        {pad.short}
                      </span>
                      <span className="max-w-full truncate type-micro opacity-70">
                        {pad.instrument ?? ""}
                      </span>
                    </button>
                  );
                }),
            )
          : rows.map((row) =>
              grid
                .filter((pad) => pad.row === row)
                .map((pad) => {
              const active = activePads.has(pad.index);
              const base = pad.isTonic
                ? "bg-[var(--color-accent)] text-[var(--color-on-accent)]"
                : pad.inScale
                  ? "bg-[var(--color-bg-inset)] text-[var(--color-text-primary)]"
                  : "bg-[var(--color-bg-body)] text-[var(--color-text-secondary)]";
              return (
                <button
                  key={pad.index}
                  type="button"
                  data-pad-index={pad.index}
                  aria-label={`演奏パッド ${pad.name} 度数${pad.degreeLabel}${pad.isOrigin ? " 原点" : ""}${pad.warning ? " 警告: コンマ指数で表せないずれ" : ""}`}
                  title={
                    pad.warning
                      ? `調律表とのずれがコンマ指数で表せません (残差 ${pad.residualCents.toFixed(1)}セント)。入力時は最も近いコンマ指数で保持します`
                      : `${pad.name} 度数${pad.degreeLabel}`
                  }
                  disabled={disabled || pad.disabled}
                  className={`flex aspect-square min-h-11 flex-col items-center justify-center rounded-lg border px-0.5 py-1 leading-tight ${base} ${
                    pad.warning
                      ? "border-[var(--color-error)]"
                      : "border-[var(--color-border)]"
                  } ${pad.isOrigin ? "ring-2 ring-[var(--color-success)] ring-inset" : ""} ${
                    active ? "brightness-125 ring-2 ring-[var(--color-text-primary)] ring-inset" : ""
                  } disabled:opacity-30`}
                  onPointerDown={(e) => {
                    e.preventDefault();
                    pressPad(pad, e.pointerId);
                  }}
                  onClick={(e) => {
                    // キーボード操作 (detail 0) だけ単音として確定する。
                    // ポインタ操作は pointerdown/up 側で確定済み。
                    if (e.detail !== 0 || disabled || pad.disabled) return;
                    const velocity =
                      (DYNAMIC_VELOCITY[dynamic] ?? 0.72) *
                      (accentArm ? 1.3 : 1);
                    playerRef.current?.playPad(pad.freq, volume, velocity, pedal);
                    if (mode === "step" && record) commitChord([pad]);
                    else setAccentArm(false);
                  }}
                >
                  <span className="type-pad font-bold sm:type-supporting">
                    {pad.name}
                  </span>
                  <span className="type-caption opacity-80">
                    {pad.degreeLabel}
                    {pad.isOrigin ? " 原点" : ""}
                    {pad.warning ? " ⚠" : ""}
                  </span>
                </button>
              );
                }),
            )}
      </div>

      <div className="flex flex-wrap items-center gap-1 pt-3">
        <span className={labelCls}>音価</span>
        <div className="flex gap-1" role="group" aria-label="演奏パッド音価">
          {PUSH_DURATIONS.map((d) => (
            <button
              key={d.tok}
              type="button"
              className={durationTok === d.tok ? btnAccent : btn}
              aria-pressed={durationTok === d.tok}
              aria-label={`音価 ${d.label}音符`}
              onClick={() => onSettingsChange({ pushDuration: d.tok })}
            >
              {d.label}
            </button>
          ))}
        </div>
        <button
          type="button"
          className={dotted ? btnAccent : btn}
          aria-pressed={dotted}
          aria-label="付点"
          onClick={() => onSettingsChange({ pushDotted: !dotted })}
        >
          付点
        </button>
        <button type="button" className={btn} disabled={disabled || !record || mode !== "step"} onClick={insertRest}>
          休符
        </button>
        <button type="button" className={btn} disabled={disabled || !record || mode !== "step"} onClick={insertTie}>
          タイで伸ばす
        </button>
        <button type="button" className={btn} disabled={!canUndo} onClick={onUndo}>
          演奏パッド取り消し
        </button>
      </div>

      <div className="flex flex-wrap items-center gap-1 pt-2">
        <span className={labelCls}>強弱</span>
        <div className="flex gap-1" role="group" aria-label="演奏パッド強弱">
          {PUSH_DYNAMICS.map((d) => (
            <button
              key={d}
              type="button"
              className={dynamic === d ? btnAccent : btn}
              aria-pressed={dynamic === d}
              aria-label={`強弱 ${d}`}
              onClick={() => onSettingsChange({ pushDynamic: d })}
            >
              {d}
            </button>
          ))}
        </div>
        <button
          type="button"
          className={accentArm ? btnAccent : btn}
          aria-pressed={accentArm}
          aria-label="アクセント"
          onClick={() => setAccentArm(!accentArm)}
        >
          アクセント
        </button>
        <button
          type="button"
          className={pedal ? btnAccent : btn}
          aria-pressed={pedal}
          aria-label="ペダル"
          onClick={togglePedal}
        >
          ペダル
        </button>
        {!isDrums && (
          <>
          {!isDrums && <span className={labelCls}>オクターブ</span>}
          <button
            type="button"
            className={btn}
            aria-label="原点をオクターブ下げる"
            disabled={octaveShift <= -3}
            onClick={() => onSettingsChange({ pushOctave: octaveShift - 1 })}
          >
            −
          </button>
          <span className="type-body" role="status">
            {octaveShift > 0 ? `+${octaveShift}` : octaveShift}
          </span>
          <button
            type="button"
            className={btn}
            aria-label="原点をオクターブ上げる"
            disabled={octaveShift >= 3}
            onClick={() => onSettingsChange({ pushOctave: octaveShift + 1 })}
          >
            ＋
          </button>

          </>
        )}
      </div>

      {mode === "realtime" && (
        <div className="flex flex-wrap items-center gap-2 pt-3">
          {phase === "idle" ? (
            <button
              type="button"
              className={btnAccent}
              disabled={disabled}
              onClick={startRealtime}
            >
              ● 録音開始 (カウントイン付き)
            </button>
          ) : (
            <>
              <button type="button" className={btnAccent} onClick={() => stopRealtime(true)}>
                ■ 停止して楽譜へ入れる
              </button>
              <button type="button" className={btn} onClick={() => stopRealtime(false)}>
                破棄
              </button>
            </>
          )}
          <label className={labelCls} htmlFor="push-quantize">
            クオンタイズ
          </label>
          <select
            id="push-quantize"
            aria-label="クオンタイズ粒度"
            className={inputCls}
            value={quantizeTok}
            onChange={(e) =>
              onSettingsChange({ pushQuantize: e.target.value as "q" | "e" | "s" })
            }
          >
            <option value="q">四分</option>
            <option value="e">八分</option>
            <option value="s">十六分</option>
          </select>
          <label className={labelCls} htmlFor="push-latency">
            遅延補正 ms
          </label>
          <input
            id="push-latency"
            aria-label="遅延補正ミリ秒"
            type="number"
            min={-200}
            max={200}
            step={5}
            className={`${inputCls} w-20`}
            value={latencyMs}
            onChange={(e) =>
              setLatencyMs(Math.max(-200, Math.min(200, Number(e.target.value) || 0)))
            }
          />
          <span className="type-supporting text-[var(--color-text-secondary)]">
            遅延補正値は端末依存のため保存されません
          </span>
        </div>
      )}

      <p className="pt-3 type-body leading-relaxed text-[var(--color-text-secondary)]">
        {layout === "scale" &&
          "スケール配置: 右へ音階の次の音、上へ完全四度。主音は色付き、原点は左下です。"}
        {layout === "lattice" &&
          "純正律格子: 右へ五度 (3/2)、上へ長三度 (5/4)。和音が長方形になり、コンマ違いの音は別の場所に見えます。+1c / −1c はシントニックコンマのずれで、DSLに comma-up / comma-down として保持されます。⚠ は調律表とのずれがコンマ指数で表せない点です。"}
        {layout === "chromatic" &&
          "半音階配置: 右へ半音、上へ四度。調の外の音も弾け、綴りは調律表を優先して決めます。"}
        {layout === "drums" &&
          "ドラム配置: 楽器表56件 (ドラムキット+管弦楽打楽器) の全面配置。下段がキットの中心で、ハイハットの開閉は別パッドです。入力先に打楽器段がなければ「打楽器段を追加」で作れます。"}
        {mode === "step"
          ? " パッドを押すと鳴り、指を全部離すと選んだ音価で声部の末尾へ入ります (複数同時押しは和音、滑走はグリッサンド)。"
          : " カウントインの後、メトロノームに合わせて弾き、停止時にクオンタイズして一括で入れます。音価は次の発音までの間隔です。"}
      </p>
    </div>
  );
}
