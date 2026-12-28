// ピアノロール表示UI。横軸=拍、縦軸=音高で全曲を横スクロールなしに
// 収める。音符ブロックとグリッドは静的レイヤーとしてメモ化し、
// 再生中のプレイヘッド移動と鳴っている音の強調は requestAnimationFrame
// から DOM を直接更新する (60fps でグリッドを再レイアウトしない)。
// 音符タップでその音を純正律の周波数で鳴らし、背景ドラッグで
// 再生位置をスクラブする (離した位置から再生開始できる)。

import {
  memo,
  useCallback,
  useEffect,
  useMemo,
  useRef,
  useState,
  type PointerEvent as ReactPointerEvent,
  type RefObject,
} from "react";
import { freqFor, pitchName, type Score } from "./music";
import type { Player } from "./audio";
import {
  activeIds,
  buildPianoRollLayout,
  formatPosition,
  snapScrubBeat,
  type PianoRollLayout,
  type PianoRollNote,
  type PianoRollPercussionItem,
} from "./pianoRoll";

const RULER_H = 20;
const LANE_H = 16;
const EPS = 1e-9;

export function PianoRollView({
  score,
  tuning,
  volume,
  playerRef,
  playing,
  startBeat,
  onScrub,
}: {
  score: Score;
  tuning: string;
  volume: number;
  playerRef: RefObject<Player | null>;
  /** エディタの譜面を再生中か (案の試聴中はプレイヘッドを動かさない) */
  playing: boolean;
  /** 停止時のプレイヘッド位置 = 次の Run の開始位置 (拍) */
  startBeat: number;
  /** スクラブ確定 (ドラッグを離した / スライダー操作) */
  onScrub: (beat: number) => void;
}) {
  const layout = useMemo(() => buildPianoRollLayout(score), [score]);
  const gutter = layout.lanes.length > 0 ? 88 : 44;
  const rowH = Math.min(14, Math.max(6, Math.floor(420 / layout.rows)));
  const pitchH = layout.rows * rowH;
  const lanesH =
    layout.lanes.length > 0 ? 4 + layout.lanes.length * LANE_H + 2 : 0;
  const totalH = RULER_H + pitchH + lanesH;
  const restingBeat = Math.min(startBeat, layout.totalBeats);

  const [scrubBeat, setScrubBeat] = useState<number | null>(null);
  const [plotWidth, setPlotWidth] = useState(0);
  const scrubRef = useRef<number | null>(null);
  const draggingRef = useRef(false);
  const outerRef = useRef<HTMLDivElement | null>(null);
  const plotRef = useRef<HTMLDivElement | null>(null);
  const playheadRef = useRef<HTMLDivElement | null>(null);
  const noteElsRef = useRef(new Map<string, HTMLElement>());
  const activeRef = useRef(new Set<string>());

  const displayBeat = scrubBeat ?? restingBeat;

  const registerEl = useCallback((id: string, el: HTMLElement | null) => {
    if (el) noteElsRef.current.set(id, el);
    else noteElsRef.current.delete(id);
  }, []);

  const setPlayhead = useCallback(
    (beat: number) => {
      const el = playheadRef.current;
      if (!el) return;
      const frac = Math.min(1, Math.max(0, beat / layout.totalBeats));
      el.style.left = `calc(${gutter}px + (100% - ${gutter}px) * ${frac})`;
    },
    [gutter, layout.totalBeats],
  );

  const clearActive = useCallback(() => {
    for (const id of activeRef.current) {
      const el = noteElsRef.current.get(id);
      if (el) delete el.dataset.active;
    }
    activeRef.current = new Set();
  }, []);

  const updateActive = useCallback(
    (beat: number) => {
      const next = activeIds(layout, beat);
      for (const id of activeRef.current)
        if (!next.has(id)) {
          const el = noteElsRef.current.get(id);
          if (el) delete el.dataset.active;
        }
      for (const id of next)
        if (!activeRef.current.has(id)) {
          const el = noteElsRef.current.get(id);
          if (el) el.dataset.active = "true";
        }
      activeRef.current = next;
    },
    [layout],
  );

  // 譜面が変わったら強調をいったん消す (再生中なら次のフレームで付け直す)
  useEffect(() => {
    clearActive();
  }, [layout, clearActive]);

  // 停止中・スクラブ中はプレイヘッドをその位置へ
  useEffect(() => {
    if (scrubBeat !== null) setPlayhead(scrubBeat);
    else if (!playing) setPlayhead(restingBeat);
  }, [scrubBeat, playing, restingBeat, setPlayhead]);

  // 再生中はプレイヘッドと強調だけを rAF で動かす
  useEffect(() => {
    if (!playing) return;
    let raf = 0;
    const tick = () => {
      if (scrubRef.current === null) {
        const pos = playerRef.current?.positionBeats();
        if (pos !== null && pos !== undefined) {
          setPlayhead(pos);
          updateActive(pos);
        }
      }
      raf = window.requestAnimationFrame(tick);
    };
    raf = window.requestAnimationFrame(tick);
    return () => {
      window.cancelAnimationFrame(raf);
      clearActive();
    };
  }, [playing, playerRef, setPlayhead, updateActive, clearActive]);

  // 小節番号の間引き・拍線の密度判定に実幅を使う
  useEffect(() => {
    const outer = outerRef.current;
    if (!outer) return;
    const measure = () =>
      setPlotWidth(Math.max(0, outer.clientWidth - gutter));
    measure();
    const observer = new ResizeObserver(measure);
    observer.observe(outer);
    return () => observer.disconnect();
  }, [gutter]);

  const auditionNote = useCallback(
    (note: PianoRollNote) => {
      const freq = freqFor(note.pitch, score.tonic, tuning);
      if (note.timpani)
        playerRef.current?.playDrum("timpani", volume, 0.8, freq);
      else playerRef.current?.playPitch(freq, volume);
    },
    [score.tonic, tuning, volume, playerRef],
  );

  const auditionPercussion = useCallback(
    (item: PianoRollPercussionItem) => {
      playerRef.current?.playDrum(item.instrument, volume, 0.8);
    },
    [volume, playerRef],
  );

  const setScrub = useCallback((beat: number | null) => {
    scrubRef.current = beat;
    setScrubBeat(beat);
  }, []);

  const commitScrub = useCallback(() => {
    const beat = scrubRef.current;
    if (beat === null) return;
    setScrub(null);
    onScrub(beat);
  }, [onScrub, setScrub]);

  const beatFromClientX = useCallback(
    (clientX: number) => {
      const plot = plotRef.current;
      if (!plot) return 0;
      const rect = plot.getBoundingClientRect();
      const frac =
        rect.width > 0 ? (clientX - rect.left) / rect.width : 0;
      return snapScrubBeat(frac * layout.totalBeats, layout.totalBeats);
    },
    [layout.totalBeats],
  );

  const onPointerDown = (e: ReactPointerEvent<HTMLDivElement>) => {
    if (e.pointerType === "mouse" && e.button !== 0) return;
    if (draggingRef.current) return;
    draggingRef.current = true;
    try {
      e.currentTarget.setPointerCapture(e.pointerId);
    } catch {
      // キャプチャできなくてもドラッグ自体は続ける
    }
    clearActive();
    setScrub(beatFromClientX(e.clientX));
  };
  const onPointerMove = (e: ReactPointerEvent<HTMLDivElement>) => {
    if (!draggingRef.current) return;
    setScrub(beatFromClientX(e.clientX));
  };
  const onPointerUp = () => {
    if (!draggingRef.current) return;
    draggingRef.current = false;
    commitScrub();
  };

  const playheadFrac = Math.min(
    1,
    Math.max(0, displayBeat / layout.totalBeats),
  );

  return (
    <div className="rounded-xl border border-[var(--color-border)] bg-[var(--color-bg-surface)] p-2 shadow-[var(--shadow-card)]">
      <div
        ref={outerRef}
        className="max-h-[70vh] overflow-x-hidden overflow-y-auto"
      >
        <div
          role="group"
          aria-label="ピアノロール（背景ドラッグで再生位置スクラブ）"
          className="piano-roll-plot relative select-none"
          style={{ height: totalH }}
          onPointerDown={onPointerDown}
          onPointerMove={onPointerMove}
          onPointerUp={onPointerUp}
          onPointerCancel={onPointerUp}
        >
          <StaticLayer
            layout={layout}
            gutter={gutter}
            rowH={rowH}
            plotWidth={plotWidth}
            tonicSemi={score.tonic.semi}
            tonicLabel={pitchName(score.tonic)}
            plotRef={plotRef}
            registerEl={registerEl}
            onAuditionNote={auditionNote}
            onAuditionPercussion={auditionPercussion}
          />
          <div
            ref={playheadRef}
            aria-hidden="true"
            className="pointer-events-none absolute top-0 bottom-0 z-10 w-0.5 bg-[var(--color-error)] opacity-90"
            style={{
              left: `calc(${gutter}px + (100% - ${gutter}px) * ${playheadFrac})`,
            }}
          >
            <div className="absolute top-0 -left-[3px] h-2 w-2 rotate-45 bg-[var(--color-error)]" />
          </div>
        </div>
      </div>

      <div className="flex flex-wrap items-center gap-x-3 gap-y-1 pt-2 type-supporting">
        <span className="flex flex-wrap items-center gap-x-2 gap-y-0.5">
          {layout.voices.map((voice) => (
            <span key={voice.index} className="inline-flex items-center gap-1">
              <span
                aria-hidden="true"
                className="inline-block h-2.5 w-2.5 rounded-sm"
                style={{ backgroundColor: voice.color }}
              />
              {voice.label}（{voice.clefLabel}）
            </span>
          ))}
        </span>
        <label className="flex min-w-44 flex-1 items-center gap-2">
          <span className="font-bold whitespace-nowrap text-[var(--color-text-secondary)]">
            再生位置
          </span>
          <input
            type="range"
            aria-label="再生位置スクラブ"
            min={0}
            max={Math.max(0, layout.totalBeats - 0.25)}
            step={0.25}
            value={displayBeat}
            onChange={(e) => setScrub(Number(e.target.value))}
            onPointerUp={commitScrub}
            onKeyUp={commitScrub}
            onBlur={commitScrub}
            className="min-w-24 flex-1"
          />
        </label>
        <span role="status" className="font-medium whitespace-nowrap">
          {playing && scrubBeat === null
            ? "再生中"
            : formatPosition(layout, displayBeat)}
        </span>
        <span className="text-[var(--color-text-secondary)]">
          音符タップで試聴・背景ドラッグでスクラブ
        </span>
      </div>
    </div>
  );
}

// ------------------------------------------------------------ 静的レイヤー
// グリッド線・行の陰影・音符ブロック・打楽器レーン。再生中の
// プレイヘッド移動では再描画されないよう memo 化する。

const StaticLayer = memo(function StaticLayer({
  layout,
  gutter,
  rowH,
  plotWidth,
  tonicSemi,
  tonicLabel,
  plotRef,
  registerEl,
  onAuditionNote,
  onAuditionPercussion,
}: {
  layout: PianoRollLayout;
  gutter: number;
  rowH: number;
  plotWidth: number;
  tonicSemi: number;
  tonicLabel: string;
  plotRef: RefObject<HTMLDivElement | null>;
  registerEl: (id: string, el: HTMLElement | null) => void;
  onAuditionNote: (note: PianoRollNote) => void;
  onAuditionPercussion: (item: PianoRollPercussionItem) => void;
}) {
  const pitchH = layout.rows * rowH;
  const lanesTop = RULER_H + pitchH;
  const totalH =
    lanesTop +
    (layout.lanes.length > 0 ? 4 + layout.lanes.length * LANE_H + 2 : 0);
  const pct = (beat: number) => `${(beat / layout.totalBeats) * 100}%`;

  const pxPerBar = plotWidth > 0 ? plotWidth / layout.totalBars : 24;
  const labelStep =
    pxPerBar >= 16 ? 1 : pxPerBar >= 8 ? 2 : pxPerBar >= 4 ? 4 : 8;
  const pxPerBeat = plotWidth > 0 ? plotWidth / layout.totalBeats : 8;
  const showBeatLines = pxPerBeat * layout.beatUnit >= 3;

  const beatLines: number[] = [];
  if (showBeatLines) {
    layout.barStarts.forEach((start, i) => {
      const end =
        layout.barStarts[i + 1]?.startBeat ?? layout.totalBeats;
      for (
        let beat = start.startBeat + layout.beatUnit;
        beat < end - EPS;
        beat += layout.beatUnit
      )
        beatLines.push(beat);
    });
  }

  const rows: number[] = [];
  for (let semi = layout.maxSemi; semi >= layout.minSemi; semi--)
    rows.push(semi);
  const isBlackKey = (semi: number) =>
    [1, 3, 6, 8, 10].includes(((semi % 12) + 12) % 12);
  const voiceOf = (voiceIndex: number) => layout.voices[voiceIndex];

  return (
    <>
      {/* 左ガター: 音高ラベルと打楽器名 */}
      <div
        aria-hidden="true"
        className="absolute top-0 left-0 border-r border-[var(--color-border)]"
        style={{ width: gutter, height: totalH }}
      >
        {rows
          .filter((semi) => semi % 12 === 0)
          .map((semi) => (
            <span
              key={semi}
              className="absolute right-1 -translate-y-1/2 type-caption text-[var(--color-text-secondary)]"
              style={{
                top: RULER_H + (layout.maxSemi - semi) * rowH + rowH / 2,
              }}
            >
              C{semi / 12 - 1}
            </span>
          ))}
        {tonicSemi >= layout.minSemi &&
          tonicSemi <= layout.maxSemi &&
          tonicSemi % 12 !== 0 && (
            <span
              className="absolute right-1 -translate-y-1/2 type-caption font-bold text-[var(--color-accent)]"
              style={{
                top:
                  RULER_H + (layout.maxSemi - tonicSemi) * rowH + rowH / 2,
              }}
            >
              {tonicLabel}
            </span>
          )}
        {layout.lanes.map((lane, i) => (
          <span
            key={lane.instrument}
            title={lane.instrument}
            className="absolute right-1 left-1 truncate text-right type-caption text-[var(--color-text-secondary)]"
            style={{
              top: lanesTop + 4 + i * LANE_H,
              lineHeight: `${LANE_H}px`,
            }}
          >
            {lane.instrument}
          </span>
        ))}
      </div>

      {/* プロット領域 */}
      <div
        ref={plotRef}
        className="absolute top-0 right-0 bottom-0"
        style={{ left: gutter }}
      >
        {/* 小節番号ルーラー */}
        {layout.barStarts
          .filter((start) => (start.bar - 1) % labelStep === 0)
          .map((start) => (
            <span
              key={start.bar}
              aria-hidden="true"
              className="absolute top-0.5 type-caption text-[var(--color-text-secondary)]"
              style={{ left: `calc(${pct(start.startBeat)} + 2px)` }}
            >
              {start.bar}
            </span>
          ))}

        {/* 音高の行 (黒鍵の陰影・Cの境界・主音の行) */}
        {rows.map((semi) => (
          <div
            key={semi}
            aria-hidden="true"
            className="absolute right-0 left-0"
            style={{
              top: RULER_H + (layout.maxSemi - semi) * rowH,
              height: rowH,
              backgroundColor:
                semi === tonicSemi
                  ? "var(--color-roll-tonic)"
                  : isBlackKey(semi)
                    ? "var(--color-roll-blackkey)"
                    : undefined,
              borderTop:
                semi % 12 === 0
                  ? "1px solid var(--color-border)"
                  : undefined,
            }}
          />
        ))}

        {/* 拍グリッド線 */}
        {beatLines.map((beat, i) => (
          <div
            key={`beat-${i}`}
            aria-hidden="true"
            className="absolute bottom-0 w-px bg-[var(--color-roll-grid)]"
            style={{ left: pct(beat), top: RULER_H }}
          />
        ))}
        {/* 小節グリッド線 */}
        {layout.barStarts.map((start) => (
          <div
            key={`bar-${start.bar}`}
            aria-hidden="true"
            className="absolute bottom-0 w-px bg-[var(--color-text-secondary)] opacity-50"
            style={{ left: pct(start.startBeat), top: RULER_H }}
          />
        ))}
        <div
          aria-hidden="true"
          className="absolute right-0 bottom-0 w-px bg-[var(--color-text-secondary)] opacity-50"
          style={{ top: RULER_H }}
        />

        {/* 打楽器レーンの背景 */}
        {layout.lanes.length > 0 && (
          <div
            aria-hidden="true"
            className="absolute right-0 left-0 border-t border-[var(--color-border)]"
            style={{ top: lanesTop, height: totalH - lanesTop }}
          >
            {layout.lanes.map((lane, i) => (
              <div
                key={lane.instrument}
                className="absolute right-0 left-0"
                style={{
                  top: 4 + i * LANE_H,
                  height: LANE_H,
                  backgroundColor:
                    i % 2 === 1 ? "var(--color-roll-lane-alt)" : undefined,
                }}
              />
            ))}
          </div>
        )}

        {layout.notes.length === 0 && layout.lanes.length === 0 && (
          <p className="absolute inset-x-0 text-center type-body text-[var(--color-text-secondary)]"
            style={{ top: RULER_H + pitchH / 2 - 10 }}
          >
            音符がありません
          </p>
        )}

        {/* 音符ブロック */}
        {layout.notes.map((note) => {
          const voice = voiceOf(note.voiceIndex);
          const label = `${pitchName(note.pitch)} ${formatPosition(layout, note.startBeat)} ${voice?.label ?? ""}を鳴らす`;
          return (
            <button
              key={note.id}
              type="button"
              tabIndex={-1}
              aria-label={label}
              title={label}
              ref={(el) => registerEl(note.id, el)}
              className="piano-roll-note absolute min-h-0 p-0"
              style={{
                left: pct(note.startBeat),
                width: pct(note.beats),
                minWidth: 3,
                top: RULER_H + (layout.maxSemi - note.semi) * rowH + 0.5,
                height: Math.max(3, rowH - 1),
                backgroundColor: voice?.color,
                opacity: note.tieEnd ? 0.72 : 0.92,
                border: "1px solid var(--color-note-border)",
                borderRadius: note.tieEnd
                  ? "0 2px 2px 0"
                  : note.tieStart
                    ? "2px 0 0 2px"
                    : 2,
                zIndex: 2,
              }}
              onPointerDown={(e) => {
                e.stopPropagation();
                onAuditionNote(note);
              }}
              onKeyDown={(e) => {
                if (e.key === "Enter" || e.key === " ") {
                  e.preventDefault();
                  onAuditionNote(note);
                }
              }}
            />
          );
        })}

        {/* 打楽器ブロック */}
        {layout.lanes.map((lane, laneIndex) =>
          lane.items.map((item) => {
            const voice = voiceOf(item.voiceIndex);
            const label = `${item.instrument} ${formatPosition(layout, item.startBeat)} ${voice?.label ?? ""}を鳴らす`;
            return (
              <button
                key={item.id}
                type="button"
                tabIndex={-1}
                aria-label={label}
                title={label}
                ref={(el) => registerEl(item.id, el)}
                className="piano-roll-note absolute min-h-0 p-0"
                style={{
                  left: pct(item.startBeat),
                  width: pct(item.beats),
                  minWidth: 4,
                  top: lanesTop + 4 + laneIndex * LANE_H + 3,
                  height: LANE_H - 6,
                  backgroundColor: voice?.color,
                  opacity: 0.92,
                  border: "1px solid var(--color-note-border)",
                  borderRadius: 2,
                  zIndex: 2,
                }}
                onPointerDown={(e) => {
                  e.stopPropagation();
                  onAuditionPercussion(item);
                }}
                onKeyDown={(e) => {
                  if (e.key === "Enter" || e.key === " ") {
                    e.preventDefault();
                    onAuditionPercussion(item);
                  }
                }}
              />
            );
          }),
        )}
      </div>
    </>
  );
});
