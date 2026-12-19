// 譜面レイアウト: 描画オペレーション列を生成し、SVG (画面・HTML) と
// PDF (ベクタ) の両方へ出力する。

import {
barBeatsOf,
barCount,
keySignatureAlters,
percussionNotehead,
percussionPosition,
pitchAlter,
type NoteEv,
type Score,
} from "./music";

export type Op =
  | { t: "line"; x1: number; y1: number; x2: number; y2: number; w: number; sys: number }
  | { t: "ellipse"; x: number; y: number; rx: number; ry: number; fill: boolean; sys: number }
  | { t: "text"; x: number; y: number; s: string; size: number; italic?: boolean; bold?: boolean; anchor?: "start" | "middle" | "end"; sys: number }
  | { t: "path"; d: string; fill: boolean; w?: number; sys: number }
  | { t: "rect"; x: number; y: number; w: number; h: number; fill: boolean; sys: number; bar?: number };

export interface Layout {
  width: number;
  height: number;
  ops: Op[];
  systems: { y: number; height: number }[];
}

const W = 980;
const MARGIN = 34;
const LINE = 9; // staff line spacing
const STAFF_H = LINE * 4;

function stepY(topY: number, topStep: number, step: number): number {
  return topY + ((topStep - step) * LINE) / 2;
}

export function layoutScore(score: Score, opts?: { title?: string }): Layout {
  const ops: Op[] = [];
  const systems: { y: number; height: number }[] = [];
  const bars = Math.max(1, barCount(score));
  const barBeats = barBeatsOf(score);
  const staffCount = Math.max(1, score.staves.length);
  const barsPerSystem = staffCount === 1 ? 6 : staffCount === 2 ? 4 : 3;
  const systemCount = Math.ceil(bars / barsPerSystem);
  const staffGap = 52;
  const systemH = staffCount * STAFF_H + (staffCount - 1) * staffGap;
  const titleH = 58;
  const systemGap = 62;
  const height = titleH + systemCount * (systemH + systemGap) + 10;
  const keyAlters = keySignatureAlters(score.tonic, score.mode);

  const title = opts?.title ?? score.title;
  if (title)
    ops.push({ t: "text", x: W / 2, y: 34, s: title, size: 24, bold: true, anchor: "middle", sys: -1 });
  ops.push({
    t: "text", x: MARGIN + 92, y: titleH - 8,
    s: `♩ = ${score.tempo}`, size: 14, bold: true, sys: -1,
  });
  ops.push({
    t: "text", x: W - MARGIN, y: titleH - 8,
    s: `${score.tuning} tuning`, size: 12, italic: true, anchor: "end", sys: -1,
  });

  for (let sys = 0; sys < systemCount; sys++) {
    const sysY = titleH + sys * (systemH + systemGap);
    systems.push({ y: sysY, height: systemH });
    const firstBar = sys * barsPerSystem + 1;
    const lastBar = Math.min(bars, firstBar + barsPerSystem - 1);
    const nBars = lastBar - firstBar + 1;
    const indent = sys === 0 ? 86 : 44;
    const barsX = MARGIN + indent;
    const barW = (W - MARGIN - barsX) / nBars;

    // bar number
    ops.push({ t: "text", x: barsX, y: sysY - 8, s: String(firstBar), size: 11, sys });

    score.staves.forEach((staff, si) => {
      const topY = sysY + si * (STAFF_H + staffGap);
      const isPercussion =
        staff.clef === "percussion" || staff.clef === "percussion-1";
      const oneLine = staff.clef === "percussion-1";
      // 打楽器5線はト音記号と同じ段位置 (既定位置27..40が収まる)。
      const topStep = staff.clef === "bass" ? 26 : 38;
      const midStep = staff.clef === "bass" ? 22 : 34;
      // staff lines (1線譜は中央の1本だけ)
      if (oneLine) {
        ops.push({ t: "line", x1: MARGIN, y1: topY + STAFF_H / 2, x2: W - MARGIN, y2: topY + STAFF_H / 2, w: 0.8, sys });
      } else {
        for (let l = 0; l < 5; l++)
          ops.push({ t: "line", x1: MARGIN, y1: topY + l * LINE, x2: W - MARGIN, y2: topY + l * LINE, w: 0.8, sys });
      }
      // clef (打楽器記号は2本の太い縦棒)
      if (isPercussion) {
        for (const dx of [4, 12])
          ops.push({ t: "rect", x: MARGIN + dx, y: topY + LINE, w: 4.5, h: STAFF_H - LINE * 2, fill: true, sys });
      } else {
        ops.push({
          t: "text", x: MARGIN + 2, y: topY + STAFF_H - 2,
          s: staff.clef === "treble" ? "𝄞" : "𝄢",
          size: staff.clef === "treble" ? 46 : 34, sys,
        });
      }
      if (sys === 0 && !isPercussion) {
        // key signature
        let kx = MARGIN + 40;
        const order = [3, 0, 4, 1, 5, 2, 6];
        const flatOrder = [6, 2, 5, 1, 4, 0, 3];
        const entries = [...keyAlters.entries()];
        const sorted = entries.sort(
          (a, b) =>
            (entries[0]?.[1] === 1 ? order.indexOf(a[0]) - order.indexOf(b[0])
              : flatOrder.indexOf(a[0]) - flatOrder.indexOf(b[0])),
        );
        for (const [letter, alter] of sorted) {
          // place within staff: find step with that letter near middle
          let step = midStep - 3;
          while (((step % 7) + 7) % 7 !== letter) step++;
          ops.push({
            t: "text", x: kx, y: stepY(topY, topStep, step) + 5,
            s: alter > 0 ? "♯" : "♭", size: 17, sys,
          });
          kx += 11;
        }
        // time signature
        ops.push({ t: "text", x: barsX - 16, y: topY + LINE * 1.8, s: String(score.time[0]), size: 19, bold: true, anchor: "middle", sys });
        ops.push({ t: "text", x: barsX - 16, y: topY + LINE * 3.8, s: String(score.time[1]), size: 19, bold: true, anchor: "middle", sys });
      }
      if (sys === 0 && isPercussion) {
        ops.push({ t: "text", x: barsX - 16, y: topY + LINE * 1.8, s: String(score.time[0]), size: 19, bold: true, anchor: "middle", sys });
        ops.push({ t: "text", x: barsX - 16, y: topY + LINE * 3.8, s: String(score.time[1]), size: 19, bold: true, anchor: "middle", sys });
      }
      // barlines + playhead rects
      for (let b = 0; b <= nBars; b++) {
        const x = barsX + b * barW;
        const isFinal = firstBar + b - 1 === bars && b === nBars;
        ops.push({ t: "line", x1: x, y1: topY, x2: x, y2: topY + STAFF_H, w: isFinal ? 2.4 : 0.9, sys });
        if (isFinal)
          ops.push({ t: "line", x1: x - 5, y1: topY, x2: x - 5, y2: topY + STAFF_H, w: 0.9, sys });
      }
      if (si === 0) {
        for (let b = 0; b < nBars; b++) {
          ops.push({
            t: "rect",
            x: barsX + b * barW, y: sysY - 4,
            w: barW, h: systemH + 8,
            fill: true, sys, bar: firstBar + b,
          });
        }
      }

      staff.voices.forEach((voice) => {
        const barAccidentals = new Map<string, number>();
        let currentBar = -1;
        let slurStart: { x: number; y: number } | null = null;
        const notePos = new Map<NoteEv, { x: number; yTop: number; yBot: number; stemUp: boolean; stemEndY: number }>();
        // first pass: positions
        for (const note of voice.notes) {
          if (note.bar < firstBar || note.bar > lastBar) continue;
          const barIdx = note.bar - firstBar;
          const x = barsX + barIdx * barW + 20 + (note.beatInBar / barBeats) * (barW - 34);
          const headSteps = [
            ...note.pitches.map((p) => p.step),
            ...(note.percussion ?? []).map((h) =>
              oneLine ? midStep : percussionPosition(h),
            ),
          ];
          const ys = headSteps.map((step) => stepY(topY, topStep, step));
          const yTop = ys.length ? Math.min(...ys) : topY + STAFF_H / 2;
          const yBot = ys.length ? Math.max(...ys) : topY + STAFF_H / 2;
          const avgStep = headSteps.length
            ? headSteps.reduce((s, step) => s + step, 0) / headSteps.length
            : midStep;
          const stemUp = avgStep < midStep;
          notePos.set(note, {
            x, yTop, yBot, stemUp,
            stemEndY: stemUp ? yTop - 30 : yBot + 30,
          });
        }
        // beams: consecutive short notes within a beat
        const beamGroups: NoteEv[][] = [];
        let group: NoteEv[] = [];
        for (const note of voice.notes) {
          if (note.bar < firstBar || note.bar > lastBar) continue;
          const beamable =
            note.beats <= 0.5 &&
            (note.pitches.length > 0 || (note.percussion?.length ?? 0) > 0);
          if (beamable) {
            const prev = group[group.length - 1];
            if (prev && (prev.bar !== note.bar || Math.floor(prev.beatInBar) !== Math.floor(note.beatInBar))) {
              if (group.length > 1) beamGroups.push(group);
              group = [];
            }
            group.push(note);
          } else {
            if (group.length > 1) beamGroups.push(group);
            group = [];
          }
        }
        if (group.length > 1) beamGroups.push(group);
        const beamed = new Set<NoteEv>();
        for (const g of beamGroups) {
          const positions = g.map((n) => notePos.get(n)).filter(Boolean) as { x: number; yTop: number; yBot: number; stemUp: boolean; stemEndY: number }[];
          if (positions.length < 2) continue;
          const stemUp = positions[0]?.stemUp ?? true;
          const beamY = stemUp
            ? Math.min(...positions.map((p) => p.stemEndY))
            : Math.max(...positions.map((p) => p.stemEndY));
          for (const n of g) {
            const pos = notePos.get(n);
            if (pos) pos.stemEndY = beamY;
            beamed.add(n);
          }
          const x1 = (positions[0]?.x ?? 0) + (stemUp ? 5 : -5);
          const x2 = (positions[positions.length - 1]?.x ?? 0) + (stemUp ? 5 : -5);
          ops.push({ t: "rect", x: Math.min(x1, x2), y: stemUp ? beamY : beamY - 4, w: Math.abs(x2 - x1), h: 4, fill: true, sys });
          if (g.some((n) => n.beats <= 0.25))
            ops.push({ t: "rect", x: Math.min(x1, x2), y: stemUp ? beamY + 7 : beamY - 11, w: Math.abs(x2 - x1), h: 3.4, fill: true, sys });
        }

        for (const [noteIdx, note] of voice.notes.entries()) {
          if (note.bar < firstBar || note.bar > lastBar) continue;
          if (note.bar !== currentBar) {
            currentBar = note.bar;
            barAccidentals.clear();
          }
          const pos = notePos.get(note);
          if (!pos) continue;
          const { x } = pos;
          if (note.spacer) {
            // nothing
          } else if (
            note.rest ||
            (note.pitches.length === 0 && (note.percussion?.length ?? 0) === 0)
          ) {
            const glyph = note.beats >= 4 ? "𝄻" : note.beats >= 2 ? "𝄼" : note.beats >= 1 ? "𝄽" : "𝄾";
            ops.push({ t: "text", x, y: topY + STAFF_H / 2 + 8, s: glyph, size: 26, anchor: "middle", sys });
          } else {
            // ledger lines + accidentals + noteheads
            const sorted = [...note.pitches].sort((a, b) => a.step - b.step);
            const ledgerFor = (step: number) => {
              if (oneLine) return;
              if (step > topStep)
                for (let ls = topStep + 2; ls <= step; ls += 2)
                  ops.push({ t: "line", x1: x - 9, y1: stepY(topY, topStep, ls), x2: x + 9, y2: stepY(topY, topStep, ls), w: 0.9, sys });
              if (step < topStep - 8)
                for (let ls = topStep - 10; ls >= step; ls -= 2)
                  ops.push({ t: "line", x1: x - 9, y1: stepY(topY, topStep, ls), x2: x + 9, y2: stepY(topY, topStep, ls), w: 0.9, sys });
            };
            for (const p of sorted) {
              const y = stepY(topY, topStep, p.step);
              ledgerFor(p.step);
              const alter = pitchAlter(p);
              const letter = ((p.step % 7) + 7) % 7;
              const keyAlter = keyAlters.get(letter) ?? 0;
              const stateKey = `${p.step}`;
              const current = barAccidentals.get(stateKey) ?? keyAlter;
              if (alter !== current) {
                const sym = alter === 1 ? "♯" : alter === -1 ? "♭" : alter === 2 ? "𝄪" : alter === -2 ? "𝄫" : "♮";
                ops.push({ t: "text", x: x - 13, y: y + 5, s: sym, size: 16, anchor: "middle", sys });
                barAccidentals.set(stateKey, alter);
              }
              ops.push({
                t: "ellipse", x, y, rx: 5.4, ry: 3.8,
                fill: note.beats < 2, sys,
              });
            }
            // 打楽器の符頭: 既定符頭 (通常 / x / ダイヤ / ハーモニクス)
            for (const head of note.percussion ?? []) {
              const step = oneLine ? midStep : percussionPosition(head);
              const y = stepY(topY, topStep, step);
              ledgerFor(step);
              const kind = percussionNotehead(head);
              if (kind === "x") {
                ops.push({ t: "line", x1: x - 4.5, y1: y - 4, x2: x + 4.5, y2: y + 4, w: 1.4, sys });
                ops.push({ t: "line", x1: x - 4.5, y1: y + 4, x2: x + 4.5, y2: y - 4, w: 1.4, sys });
              } else if (kind === "diamond" || kind === "harmonic") {
                ops.push({
                  t: "path",
                  d: `M ${x} ${y - 5} L ${x + 6} ${y} L ${x} ${y + 5} L ${x - 6} ${y} Z`,
                  fill: kind === "diamond" && note.beats < 2, sys,
                });
              } else {
                ops.push({
                  t: "ellipse", x, y, rx: 5.4, ry: 3.8,
                  fill: note.beats < 2, sys,
                });
              }
              if (head.instrument === "hihat-open")
                ops.push({ t: "text", x, y: y - 10, s: "o", size: 13, anchor: "middle", sys });
            }
            // flam / drag の装飾打撃 (小さい符頭を主音の前に)
            if (
              (note.percussion?.length ?? 0) > 0 &&
              (note.marks.includes("flam") || note.marks.includes("drag"))
            ) {
              const graceCount = note.marks.includes("drag") ? 2 : 1;
              const head = (note.percussion ?? [])[0];
              const step = oneLine
                ? midStep
                : head
                  ? percussionPosition(head)
                  : midStep;
              const gy = stepY(topY, topStep, step);
              for (let g = 0; g < graceCount; g++) {
                const gx = x - 13 - (graceCount - 1 - g) * 10;
                ops.push({ t: "ellipse", x: gx, y: gy, rx: 3.4, ry: 2.4, fill: true, sys });
                ops.push({ t: "line", x1: gx + 3, y1: gy, x2: gx + 3, y2: gy - 16, w: 0.9, sys });
                ops.push({ t: "line", x1: gx - 1, y1: gy - 6, x2: gx + 7, y2: gy - 13, w: 1, sys });
              }
            }
            // stem
            if (note.beats < 4) {
              const stemX = pos.stemUp ? x + 5 : x - 5;
              const stemY1 = pos.stemUp ? pos.yTop : pos.yBot;
              ops.push({ t: "line", x1: stemX, y1: stemY1, x2: stemX, y2: pos.stemEndY, w: 1.1, sys });
              if (note.beats < 1 && !beamed.has(note)) {
                const dir = pos.stemUp ? 1 : -1;
                ops.push({
                  t: "path",
                  d: `M ${stemX} ${pos.stemEndY} Q ${stemX + 9 * dir} ${pos.stemEndY + 6 * dir} ${stemX + 7 * dir} ${pos.stemEndY + 15 * dir} Q ${stemX + 3 * dir} ${pos.stemEndY + 8 * dir} ${stemX} ${pos.stemEndY + 10 * dir} Z`,
                  fill: true, sys,
                });
              }
            }
            if (note.marks.includes("roll") && note.beats < 4) {
              // ロール: 符幹を横切るトレモロの斜線3本
              const stemX = pos.stemUp ? x + 5 : x - 5;
              const midY = (pos.stemEndY + (pos.stemUp ? pos.yTop : pos.yBot)) / 2;
              for (let r = -1; r <= 1; r++)
                ops.push({
                  t: "line",
                  x1: stemX - 6, y1: midY + r * 6 + 3,
                  x2: stemX + 6, y2: midY + r * 6 - 3,
                  w: 1.8, sys,
                });
            }
            if (note.durTok.includes(".")) {
              const dots = note.durTok.split(".").length - 1;
              for (let d = 0; d < dots; d++)
                ops.push({ t: "ellipse", x: x + 11 + d * 7, y: pos.yTop, rx: 1.9, ry: 1.9, fill: true, sys });
            }
          }
          // marks
          for (const m of note.marks) {
            if (["pp", "p", "piano", "mp", "mf", "f", "forte", "ff", "sfz"].includes(m)) {
              ops.push({
                t: "text", x, y: topY + STAFF_H + 20,
                s: m === "piano" ? "p" : m === "forte" ? "f" : m,
                size: 15, italic: true, bold: true, anchor: "middle", sys,
              });
            } else if (m.startsWith("rehearsal:")) {
              const label = m.slice(10);
              ops.push({ t: "rect", x: x - 9, y: topY - 30, w: 18, h: 18, fill: false, sys });
              ops.push({ t: "text", x, y: topY - 16, s: label, size: 13, bold: true, anchor: "middle", sys });
            } else if (m === "fermata") {
              ops.push({ t: "text", x, y: pos.yTop - 14, s: "𝄐", size: 20, anchor: "middle", sys });
            } else if (m === "prall" || m === "turn" || m === "mordent" || m === "trill") {
              ops.push({ t: "text", x, y: pos.yTop - 12, s: m, size: 11, italic: true, anchor: "middle", sys });
            } else if (m === "ritardando") {
              ops.push({ t: "text", x, y: topY - 14, s: "rit.", size: 13, italic: true, sys });
            } else if (m === "pedal-start") {
              ops.push({ t: "text", x, y: topY + STAFF_H + 20, s: "Ped.", size: 12, italic: true, sys });
            } else if (m === "pedal-end") {
              ops.push({ t: "text", x, y: topY + STAFF_H + 20, s: "*", size: 15, sys });
            } else if (m === "slur-start") {
              slurStart = { x, y: pos.yTop - 16 };
            } else if (m === "slur-end" && slurStart) {
              const x2 = x;
              const y1 = slurStart.y;
              const y2 = pos.yTop - 16;
              const midY = Math.min(y1, y2) - 14;
              ops.push({
                t: "path",
                d: `M ${slurStart.x} ${y1} Q ${(slurStart.x + x2) / 2} ${midY} ${x2} ${y2}`,
                fill: false, w: 1.2, sys,
              });
              slurStart = null;
            } else if (m === "accent") {
              ops.push({
                t: "text", x, y: pos.yTop - 12,
                s: ">", size: 16, bold: true, anchor: "middle", sys,
              });
            } else if (
              m === "tie-start" &&
              (note.pitches.length > 0 || (note.percussion?.length ?? 0) > 0)
            ) {
              const nextNote = voice.notes[noteIdx + 1];
              const nextPos = nextNote ? notePos.get(nextNote) : undefined;
              const tieSteps = [
                ...note.pitches.map((pitch) => pitch.step),
                ...(note.percussion ?? []).map((head) =>
                  oneLine ? midStep : percussionPosition(head),
                ),
              ];
              for (const tieStep of tieSteps) {
                const y = stepY(topY, topStep, tieStep) + (pos.stemUp ? 7 : -7);
                const x2 = nextPos ? nextPos.x - 6 : x + 26;
                const dir = pos.stemUp ? 1 : -1;
                ops.push({
                  t: "path",
                  d: `M ${x + 6} ${y} Q ${(x + 6 + x2) / 2} ${y + 7 * dir} ${x2} ${y}`,
                  fill: false, w: 1.1, sys,
                });
              }
            } else if (m === "cresc-start" || m === "dim-start") {
              ops.push({
                t: "text", x, y: topY + STAFF_H + 20,
                s: m === "cresc-start" ? "cresc." : "dim.",
                size: 12, italic: true, sys,
              });
            }
          }
          const commaPitches = note.pitches.filter((pitch) => (pitch.comma ?? 0) !== 0);
          if (commaPitches.length > 0) {
            ops.push({
              t: "text", x: x + 9, y: pos.yTop - 6,
              s: commaPitches
                .map((pitch) => `${(pitch.comma ?? 0) > 0 ? "+" : ""}${pitch.comma}c`)
                .join(" "),
              size: 9, italic: true, sys,
            });
          }
        }
      });
    });
  }

  return { width: W, height, ops, systems };
}

// ------------------------------------------------------------------- SVG

function esc(s: string): string {
  return s
    .replace(/&/g, "&amp;")
    .replace(/</g, "&lt;")
    .replace(/>/g, "&gt;")
    .replace(/"/g, "&quot;");
}

export function layoutToSvg(layout: Layout, ink = "#2a2620"): string {
  const parts: string[] = [];
  for (const op of layout.ops) {
    if (op.t === "rect" && op.bar !== undefined) {
      parts.push(
        `<rect class="bar-highlight" data-bar="${op.bar}" x="${op.x}" y="${op.y}" width="${op.w}" height="${op.h}" fill="rgba(224,164,88,0)" />`,
      );
    } else if (op.t === "line") {
      parts.push(`<line x1="${op.x1}" y1="${op.y1}" x2="${op.x2}" y2="${op.y2}" stroke="${ink}" stroke-width="${op.w}" />`);
    } else if (op.t === "ellipse") {
      parts.push(
        `<ellipse cx="${op.x}" cy="${op.y}" rx="${op.rx}" ry="${op.ry}" transform="rotate(-18 ${op.x} ${op.y})" fill="${op.fill ? ink : "none"}" stroke="${ink}" stroke-width="1.2" />`,
      );
    } else if (op.t === "text") {
      parts.push(
        `<text x="${op.x}" y="${op.y}" font-size="${op.size}" font-family="'Hiragino Mincho ProN','Yu Mincho',serif" ${op.italic ? 'font-style="italic"' : ""} ${op.bold ? 'font-weight="bold"' : ""} text-anchor="${op.anchor ?? "start"}" fill="${ink}">${esc(op.s)}</text>`,
      );
    } else if (op.t === "path") {
      parts.push(
        `<path d="${op.d}" fill="${op.fill ? ink : "none"}" stroke="${ink}" stroke-width="${op.w ?? 1}" />`,
      );
    } else if (op.t === "rect") {
      parts.push(
        `<rect x="${op.x}" y="${op.y}" width="${op.w}" height="${op.h}" fill="${op.fill ? ink : "none"}" stroke="${ink}" stroke-width="1" />`,
      );
    }
  }
  return `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ${layout.width} ${layout.height}" width="100%" role="img" aria-label="楽譜">${parts.join("")}</svg>`;
}

// ------------------------------------------------------------------- PDF

function pdfText(s: string): string {
  const mapped = s
    .replace(/♩/g, "q")
    .replace(/♯/g, "#")
    .replace(/♭/g, "b")
    .replace(/♮/g, "n")
    .replace(/[𝄞𝄢𝄻𝄼𝄽𝄾𝄐𝄪𝄫]/g, "");
  const ascii = [...mapped].filter((c) => c.charCodeAt(0) < 128).join("");
  return ascii.replace(/\\/g, "\\\\").replace(/\(/g, "\\(").replace(/\)/g, "\\)");
}

export function layoutToPdf(layout: Layout): Blob {
  const pageW = 595;
  const pageH = 842;
  const margin = 36;
  const scale = (pageW - margin * 2) / layout.width;
  // paginate systems
  const pages: { sysFrom: number; sysTo: number }[] = [];
  let sysFrom = -1;
  let usedH = 0;
  const titleH = 58 * scale;
  for (let i = 0; i < layout.systems.length; i++) {
    const sysH = ((layout.systems[i]?.height ?? 0) + 62) * scale;
    if (usedH + sysH > pageH - margin * 2 && i > 0) {
      pages.push({ sysFrom, sysTo: i - 1 });
      sysFrom = i;
      usedH = sysH;
    } else {
      usedH += sysH + (i === 0 ? titleH : 0);
    }
  }
  pages.push({ sysFrom, sysTo: layout.systems.length - 1 });

  const pageStreams: string[] = pages.map((page, pageIdx) => {
    const cmds: string[] = ["0.16 0.15 0.13 rg", "0.16 0.15 0.13 RG"];
    const yOffset =
      pageIdx === 0
        ? margin
        : margin - ((layout.systems[page.sysFrom]?.y ?? 0) - 58) * scale;
    const X = (x: number) => (margin + x * scale).toFixed(2);
    const Y = (y: number) => (pageH - yOffset - y * scale).toFixed(2);
    for (const op of layout.ops) {
      if (op.sys >= 0 && (op.sys < page.sysFrom || op.sys > page.sysTo)) continue;
      if (op.sys === -1 && pageIdx > 0) continue;
      if (op.t === "line") {
        cmds.push(`${(op.w * scale).toFixed(2)} w ${X(op.x1)} ${Y(op.y1)} m ${X(op.x2)} ${Y(op.y2)} l S`);
      } else if (op.t === "ellipse") {
        const cx = margin + op.x * scale;
        const cy = pageH - yOffset - op.y * scale;
        const rx = op.rx * scale;
        const ry = op.ry * scale;
        const k = 0.5523;
        cmds.push(
          `${(cx - rx).toFixed(2)} ${cy.toFixed(2)} m ` +
            `${(cx - rx).toFixed(2)} ${(cy + ry * k).toFixed(2)} ${(cx - rx * k).toFixed(2)} ${(cy + ry).toFixed(2)} ${cx.toFixed(2)} ${(cy + ry).toFixed(2)} c ` +
            `${(cx + rx * k).toFixed(2)} ${(cy + ry).toFixed(2)} ${(cx + rx).toFixed(2)} ${(cy + ry * k).toFixed(2)} ${(cx + rx).toFixed(2)} ${cy.toFixed(2)} c ` +
            `${(cx + rx).toFixed(2)} ${(cy - ry * k).toFixed(2)} ${(cx + rx * k).toFixed(2)} ${(cy - ry).toFixed(2)} ${cx.toFixed(2)} ${(cy - ry).toFixed(2)} c ` +
            `${(cx - rx * k).toFixed(2)} ${(cy - ry).toFixed(2)} ${(cx - rx).toFixed(2)} ${(cy - ry * k).toFixed(2)} ${(cx - rx).toFixed(2)} ${cy.toFixed(2)} c ` +
            (op.fill ? "f" : "S"),
        );
      } else if (op.t === "text") {
        const text = pdfText(op.s);
        if (!text.trim()) continue;
        const font = op.bold ? "F2" : op.italic ? "F3" : "F1";
        const size = op.size * scale;
        const estW = text.length * size * 0.5;
        let x = margin + op.x * scale;
        if (op.anchor === "middle") x -= estW / 2;
        if (op.anchor === "end") x -= estW;
        cmds.push(
          `BT /${font} ${size.toFixed(2)} Tf ${x.toFixed(2)} ${Y(op.y)} Td (${text}) Tj ET`,
        );
      } else if (op.t === "path") {
        const tokens = op.d.trim().split(/\s+/);
        const out: string[] = [];
        let i = 0;
        while (i < tokens.length) {
          const cmd = tokens[i];
          if (cmd === "M" || cmd === "L") {
            out.push(`${X(Number(tokens[i + 1]))} ${Y(Number(tokens[i + 2]))} ${cmd === "M" ? "m" : "l"}`);
            i += 3;
          } else if (cmd === "Q") {
            const x1 = Number(tokens[i + 1]);
            const y1 = Number(tokens[i + 2]);
            const x2 = Number(tokens[i + 3]);
            const y2 = Number(tokens[i + 4]);
            // quadratic -> cubic approximation needs start point; use line-ish curve with control = quad point
            out.push(`${X(x1)} ${Y(y1)} ${X(x1)} ${Y(y1)} ${X(x2)} ${Y(y2)} c`);
            i += 5;
          } else if (cmd === "Z") {
            out.push("h");
            i += 1;
          } else i += 1;
        }
        cmds.push(`${((op.w ?? 1) * scale).toFixed(2)} w ${out.join(" ")} ${op.fill ? "f" : "S"}`);
      } else if (op.t === "rect" && op.bar === undefined) {
        const x = margin + op.x * scale;
        const y = pageH - yOffset - (op.y + op.h) * scale;
        cmds.push(
          `${x.toFixed(2)} ${y.toFixed(2)} ${(op.w * scale).toFixed(2)} ${(op.h * scale).toFixed(2)} re ${op.fill ? "f" : "S"}`,
        );
      }
    }
    cmds.push(
      `BT /F1 9 Tf ${(pageW / 2 - 4).toFixed(2)} ${(margin - 14).toFixed(2)} Td (${pageIdx + 1}) Tj ET`,
    );
    return cmds.join("\n");
  });

  // assemble PDF
  const objects: string[] = [];
  const addObj = (body: string) => {
    objects.push(body);
    return objects.length;
  };
  const font1 = addObj("<< /Type /Font /Subtype /Type1 /BaseFont /Times-Roman >>");
  const font2 = addObj("<< /Type /Font /Subtype /Type1 /BaseFont /Times-Bold >>");
  const font3 = addObj("<< /Type /Font /Subtype /Type1 /BaseFont /Times-Italic >>");
  const pageObjNums: number[] = [];
  const contentObjNums: number[] = [];
  for (const stream of pageStreams) {
    contentObjNums.push(
      addObj(`<< /Length ${stream.length} >>\nstream\n${stream}\nendstream`),
    );
    pageObjNums.push(0); // placeholder
  }
  const pagesObjNum = objects.length + pageStreams.length + 1;
  pageStreams.forEach((_, i) => {
    const num = addObj(
      `<< /Type /Page /Parent ${pagesObjNum} 0 R /MediaBox [0 0 ${pageW} ${pageH}] ` +
        `/Contents ${contentObjNums[i]} 0 R /Resources << /Font << /F1 ${font1} 0 R /F2 ${font2} 0 R /F3 ${font3} 0 R >> >> >>`,
    );
    pageObjNums[i] = num;
  });
  const pagesNum = addObj(
    `<< /Type /Pages /Kids [${pageObjNums.map((n) => `${n} 0 R`).join(" ")}] /Count ${pageStreams.length} >>`,
  );
  const catalogNum = addObj(`<< /Type /Catalog /Pages ${pagesNum} 0 R >>`);

  let pdf = "%PDF-1.4\n";
  const offsets: number[] = [];
  objects.forEach((body, i) => {
    offsets.push(pdf.length);
    pdf += `${i + 1} 0 obj\n${body}\nendobj\n`;
  });
  const xrefPos = pdf.length;
  pdf += `xref\n0 ${objects.length + 1}\n0000000000 65535 f \n`;
  for (const off of offsets)
    pdf += `${String(off).padStart(10, "0")} 00000 n \n`;
  pdf += `trailer\n<< /Size ${objects.length + 1} /Root ${catalogNum} 0 R >>\nstartxref\n${xrefPos}\n%%EOF`;
  return new Blob([pdf], { type: "application/pdf" });
}
