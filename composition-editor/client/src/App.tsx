import {
useCallback,
useEffect,
useMemo,
useRef,
useState,
} from "react";
import { useMutation, useQuery, useQueryClient } from "@tanstack/react-query";
import { SafeAreaTopScrim } from "@hatch/space-sdk/client";
import { actionFields } from "@hatch/space-sdk/fields" with { type: "macro" };
import type { Actions } from "../../server/src/actions";
import { api, type ApiResponse } from "./api";
import {
ENSEMBLES,
EXAMPLES,
MOOD_NAMES,
SNIPPETS,
TONIC_CHOICES,
TUNING_NAMES,
appendVoices,
barCount,
developCandidates,
freqFor,
generatePhrases,
harmonyCheck,
harmonyVerdict,
keySignatureAlters,
parseDsl,
parsePitchToken,
pitchName,
scoreToDsl,
scoreToLilypond,
tuningAnalysis,
validateScore,
type DevelopCandidate,
type PhraseCandidate,
type Pitch,
type Score,
type Voice,
} from "./music";
import { Player, blobToBase64, renderWav } from "./audio";
import { layoutScore, layoutToPdf, layoutToSvg } from "./notation";
import { ABC_SNIPPETS, ABC_TEMPLATE, parseAbc, scoreToAbc } from "./abc";
import { PushPanel, type PushSettingsState } from "./pushPanel";
import {
  metricalDissonances,
  metricalFindingLabel,
  metricalLayerLabel,
  nonchordToneLabel,
  nonchordTones,
  ratioDistribution,
  type NonchordKind,
} from "./omt2Check";
import { PianoRollView } from "./pianoRollPanel";
import {
  scoreBarAtBeat,
  scoreBarStartBeat,
  scorePositionLabel,
} from "./pianoRoll";
import {
  SOURCE_FILES,
  SOURCE_TOTAL_BYTES,
  buildSourceZip,
  sourceFileBytes,
  sourceFileSize,
} from "./sourceExport";

const FIELDS = actionFields<typeof Actions>();

type Project = ApiResponse<typeof api, "getProject">["project"];
type Variant = { id: string; name: string; note: string; dsl: string };
type Settings = {
  tempo?: number;
  tuning?: string;
  loop?: boolean;
  volume?: number;
  notation?: string;
  scoreView?: "score" | "piano-roll";
} & PushSettingsState;

const BLANK_DSL = `f4 [ septimal-tuning [
[ a4 q pp slur-start , c5 h , barline ,
  bes4 q , a4 q , g4 q , barline ,
  a4 q , f4 q , a4 q , barline ,
  c5 h. slur-end , ] voice
1array treble-staff
[ f2 q pedal-start , [ a2 , c3 , ] cmn-raw chord e ,
  [ a2 , c3 , ] cmn-raw chord e , [ f3 , a3 , ] cmn-raw chord q pedal-end , barline ,
  bes2 q pedal-start , [ d3 , f3 , ] cmn-raw chord e ,
  [ d3 , f3 , ] cmn-raw chord e , [ f3 , bes3 , ] cmn-raw chord q pedal-end , barline ,
  f2 q pedal-start , [ a2 , c3 , ] cmn-raw chord e ,
  [ a2 , c3 , ] cmn-raw chord e , [ f3 , a3 , ] cmn-raw chord q pedal-end , barline ,
  c2 q pedal-start , [ e3 , g3 , ] cmn-raw chord e ,
  [ e3 , g3 , ] cmn-raw chord e , [ c3 , e3 , ] cmn-raw chord q pedal-end , ] voice
1array bass-staff
2array piano-staff 1array <score>
f4 >>tonic "major" >>mode "septimal" >>tuning-name
{ 3 4 } >>time
"新しい曲" score-title
] with-tuning ] with-tonic`;

function download(blob: Blob, filename: string) {
  const url = URL.createObjectURL(blob);
  const a = document.createElement("a");
  a.href = url;
  a.download = filename;
  document.body.appendChild(a);
  a.click();
  a.remove();
  window.setTimeout(() => URL.revokeObjectURL(url), 4000);
}

function escHtml(s: string): string {
  return s
    .replace(/&/g, "&amp;")
    .replace(/</g, "&lt;")
    .replace(/>/g, "&gt;");
}

const btn =
  "rounded-lg border border-[var(--color-border)] bg-[var(--color-bg-inset)] px-3 py-1.5 type-body text-[var(--color-text-primary)] active:opacity-70 disabled:opacity-40";
const btnAccent =
  "rounded-lg bg-[var(--color-accent)] px-4 py-1.5 type-body font-bold text-[var(--color-on-accent)] active:opacity-80 disabled:opacity-40";
const inputCls =
  "rounded-lg border border-[var(--color-border)] bg-[var(--color-bg-surface)] px-2 py-1.5 type-body text-[var(--color-text-primary)]";
const labelCls = "type-supporting font-bold text-[var(--color-text-secondary)]";

export function App() {
  const queryClient = useQueryClient();
  const [selectedId, setSelectedId] = useState<number | null>(null);
  const list = useQuery({
    queryKey: ["projects"],
    queryFn: () => api.listProjects({}),
  });
  const seed = useMutation({
    mutationFn: () => api.seedNightPiece({}),
    onSuccess: (r) => {
      void queryClient.invalidateQueries({ queryKey: ["projects"] });
      setSelectedId(r.id);
    },
    onError: () => {},
  });
  const seedRef = useRef(false);
  useEffect(() => {
    if (!list.data) return;
    if (list.data.projects.length === 0 && !seedRef.current) {
      seedRef.current = true;
      seed.mutate();
    } else if (selectedId === null && list.data.projects[0]) {
      setSelectedId(list.data.projects[0].id);
    }
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [list.data]);

  const projectQuery = useQuery({
    queryKey: ["project", selectedId],
    queryFn: () => api.getProject({ id: selectedId as number }),
    enabled: selectedId !== null,
  });
  const project = projectQuery.data?.project ?? null;

  return (
    <div className="min-h-screen bg-[var(--color-bg-body)] text-[var(--color-text-primary)]">
      <SafeAreaTopScrim backgroundColor="var(--color-bg-body)" />
      <main className="mx-auto max-w-[1500px] px-3 pb-10 sm:px-4">
        <header className="flex flex-wrap items-center gap-2 py-3">
          <label className={labelCls} htmlFor="project-select">
            プロジェクト
          </label>
          <select
            id="project-select"
            aria-label="プロジェクト選択"
            className={inputCls}
            value={selectedId ?? ""}
            onChange={(e) => setSelectedId(Number(e.target.value))}
          >
            {(list.data?.projects ?? []).map((p) => (
              <option key={p.id} value={p.id}>
                {p.title}
              </option>
            ))}
          </select>
          <NewProjectButtons
            onCreated={(id) => {
              void queryClient.invalidateQueries({ queryKey: ["projects"] });
              setSelectedId(id);
            }}
            current={project}
          />
          <button
            type="button"
            className={btn}
            onClick={() => seed.mutate()}
            disabled={seed.isPending}
          >
            「夜の窓辺」を読み込む
          </button>
          {list.isPending && <span className="type-body text-[var(--color-text-secondary)]">読み込み中…</span>}
          {list.error && (
            <span className="type-body text-[var(--color-error)]">
              読み込みに失敗しました: {String(list.error)}
            </span>
          )}
        </header>

        {project ? (
          <Editor
            key={project.id}
            project={project}
            onDeleted={() => {
              setSelectedId(null);
              void queryClient.invalidateQueries({ queryKey: ["projects"] });
            }}
          />
        ) : (
          <p className="py-10 text-center text-[var(--color-text-secondary)]">
            {selectedId === null
              ? "プロジェクトを準備しています…"
              : "プロジェクトを読み込んでいます…"}
          </p>
        )}
      </main>
    </div>
  );
}

function NewProjectButtons({
  onCreated,
  current,
}: {
  onCreated: (id: number) => void;
  current: Project;
}) {
  const create = useMutation({
    mutationFn: async (mode: "blank" | "abc" | "duplicate") => {
      if (mode === "abc") {
        const parsed = parseAbc(ABC_TEMPLATE);
        const created = await api.createProject({
          title: "新しい曲",
          dsl: parsed.score ? scoreToDsl(parsed.score) : BLANK_DSL,
          notes: "",
        });
        await api.saveProject({
          id: created.project.id,
          title: created.project.title,
          dsl: created.project.dsl,
          variants: [],
          settings: { tempo: 56, tuning: "septimal", notation: "abc" },
          notes: "",
        });
        return created.project.id;
      }
      if (mode === "duplicate" && current) {
        const created = await api.createProject({
          title: `${current.title} のコピー`,
          dsl: current.dsl,
          notes: current.notes,
        });
        await api.saveProject({
          id: created.project.id,
          title: created.project.title,
          dsl: current.dsl,
          variants: current.variants,
          settings: current.settings,
          notes: current.notes,
        });
        return created.project.id;
      }
      const created = await api.createProject({
        title: "新しい曲",
        dsl: BLANK_DSL,
        notes: "",
      });
      return created.project.id;
    },
    onSuccess: onCreated,
    onError: () => {},
  });
  return (
    <>
      <button
        type="button"
        className={btn}
        onClick={() => create.mutate("blank")}
        disabled={create.isPending}
      >
        新規
      </button>
      <button
        type="button"
        className={btn}
        onClick={() => create.mutate("abc")}
        disabled={create.isPending}
      >
        新規 (ABC)
      </button>
      <button
        type="button"
        className={btn}
        onClick={() => create.mutate("duplicate")}
        disabled={create.isPending || !current}
      >
        複製
      </button>
      {create.error && (
        <span className="type-body text-[var(--color-error)]">
          作成に失敗しました: {String(create.error)}
        </span>
      )}
    </>
  );
}

function MiniScore({ score, label }: { score: Score; label: string }) {
  const svg = useMemo(() => layoutToSvg(layoutScore(score)), [score]);
  return (
    <div
      aria-label={label}
      className="max-h-64 overflow-auto rounded-lg bg-[var(--color-bg-paper)] p-2"
      dangerouslySetInnerHTML={{ __html: svg }}
    />
  );
}

type Tab = "propose" | "push" | "develop" | "variants" | "check" | "export" | "help";

// ------------------------------------------------------------ ステータスバー
// トランスポート帯の下段に常時表示する小さな帯。調 (主音・調号)・調律表・
// 音域・小節数・検証状態を、DSL/ABC編集・プロジェクト切替・調律変更に
// 追随して表示する。解析エラー中は調・音域・小節数が直前の正常な譜面の
// 値になるため、その旨を添える。

const MODE_LABELS: Record<string, string> = {
  major: "長調",
  ionian: "長調",
  minor: "短調",
  aeolian: "短調",
  dorian: "ドリア旋法",
  phrygian: "フリギア旋法",
  lydian: "リディア旋法",
  mixolydian: "ミクソリディア旋法",
  locrian: "ロクリア旋法",
};

/** 主音の表示名 (f4 → F、bes4 → B♭、fis4 → F♯)。オクターブは付けない。 */
function tonicLabel(tonic: Pitch): string {
  const name = pitchName(tonic).replace(/\d+$/, "");
  const letter = (name[0] ?? "c").toUpperCase();
  const rest = name.slice(1);
  if (rest === "is") return `${letter}♯`;
  if (rest === "isis") return `${letter}𝄪`;
  if (rest === "es") return `${letter}♭`;
  if (rest === "eses") return `${letter}𝄫`;
  return letter;
}

/** 調号の表示 (♯2 / ♭1 / 調号なし)。譜面描画と同じ keySignatureAlters を使う。 */
function keySignatureLabel(score: Score): string {
  const alters = [...keySignatureAlters(score.tonic, score.mode).values()];
  const sharps = alters.filter((a) => a > 0).length;
  const flats = alters.filter((a) => a < 0).length;
  if (sharps > 0) return `♯${sharps}`;
  if (flats > 0) return `♭${flats}`;
  return "調号なし";
}

/** 全声部の音高の範囲 (c2–f5)。打楽器の頭部は音高を持たないので含めない。 */
function pitchRangeLabel(score: Score): string {
  let low: Pitch | null = null;
  let high: Pitch | null = null;
  let hasPercussion = false;
  for (const staff of score.staves)
    for (const voice of staff.voices)
      for (const note of voice.notes) {
        if ((note.percussion?.length ?? 0) > 0) hasPercussion = true;
        for (const pitch of note.pitches) {
          if (
            !low ||
            pitch.semi < low.semi ||
            (pitch.semi === low.semi && pitch.step < low.step)
          )
            low = pitch;
          if (
            !high ||
            pitch.semi > high.semi ||
            (pitch.semi === high.semi && pitch.step > high.step)
          )
            high = pitch;
        }
      }
  if (!low || !high) return hasPercussion ? "打楽器のみ" : "—";
  return low.semi === high.semi && low.step === high.step
    ? pitchName(low)
    : `${pitchName(low)}–${pitchName(high)}`;
}

function StatusBar({
  score,
  tuning,
  errorCount,
  warningCount,
  stale,
}: {
  score: Score | null;
  tuning: string;
  errorCount: number;
  warningCount: number;
  stale: boolean;
}) {
  const item = (label: string, value: string) => (
    <span key={label} className="whitespace-nowrap">
      <span className="text-[var(--color-text-secondary)]">{label} </span>
      <span className="font-medium text-[var(--color-text-primary)]">{value}</span>
    </span>
  );
  return (
    <div
      role="status"
      aria-label="ステータスバー"
      className="flex w-full flex-wrap items-center gap-x-3 gap-y-0.5 border-t border-[var(--color-border)] pt-1.5 type-supporting leading-5"
    >
      {item(
        "調",
        score
          ? `${tonicLabel(score.tonic)}${MODE_LABELS[score.mode] ?? score.mode}（${keySignatureLabel(score)}）`
          : "—",
      )}
      {item("調律", tuning)}
      {item("音域", score ? pitchRangeLabel(score) : "—")}
      {item("小節数", score ? `${barCount(score)}小節` : "—")}
      {errorCount > 0 ? (
        <span className="whitespace-nowrap font-bold text-[var(--color-error)]">
          エラー {errorCount}件
        </span>
      ) : (
        <span className="whitespace-nowrap font-bold text-[var(--color-success)]">
          検証OK
          {warningCount > 0 && (
            <span className="font-normal text-[var(--color-text-secondary)]">
              （注意 {warningCount}件）
            </span>
          )}
        </span>
      )}
      {stale && (
        <span className="whitespace-nowrap text-[var(--color-text-secondary)]">
          ※調・音域・小節数は直前の正常な譜面の値
        </span>
      )}
    </div>
  );
}

function Editor({
  project,
  onDeleted,
}: {
  project: NonNullable<Project>;
  onDeleted: () => void;
}) {
  const queryClient = useQueryClient();
  const [title, setTitle] = useState(project.title);
  const [dsl, setDsl] = useState(project.dsl);
  const [variants, setVariants] = useState<Variant[]>(project.variants);
  const [settings, setSettings] = useState<Settings>(project.settings);
  const [notes, setNotes] = useState(project.notes);
  const [notation, setNotation] = useState<"dsl" | "abc">(
    project.settings.notation === "abc" ? "abc" : "dsl",
  );
  const [abcText, setAbcText] = useState<string>(() => {
    const initial = parseDsl(project.dsl).score;
    return initial
      ? scoreToAbc({
          ...initial,
          title: project.title,
          tempo: project.settings.tempo ?? initial.tempo,
          tuning: project.settings.tuning ?? initial.tuning,
        })
      : ABC_TEMPLATE;
  });
  const [abcErrors, setAbcErrors] = useState<{ message: string }[]>([]);
  const [abcWarnings, setAbcWarnings] = useState<string[]>([]);
  const dslFromAbcRef = useRef(false);
  const [saveState, setSaveState] = useState("保存済み");
  const [tab, setTab] = useState<Tab>("propose");
  const [log, setLog] = useState<string[]>([
    "作曲エディタ起動。Run で鳴らす、書き換えてもう一度 Run。",
  ]);
  const [playingLabel, setPlayingLabel] = useState<string | null>(null);
  const [currentBar, setCurrentBar] = useState(0);
  const [startBar, setStartBar] = useState(1);
  // 楽譜表示の切替 (楽譜 / ピアノロール)。設定に保存して次回も保つ。
  const [scoreView, setScoreView] = useState<"score" | "piano-roll">(
    project.settings.scoreView === "piano-roll" ? "piano-roll" : "score",
  );
  // ピアノロールのスクラブで決めた再生開始位置 (拍)。開始小節の
  // 入力を触ると解除され、小節頭からの再生に戻る。
  const [startBeatOverride, setStartBeatOverride] = useState<number | null>(
    null,
  );
  const [confirmDelete, setConfirmDelete] = useState(false);
  // 演奏パッド入力直前の DSL スナップショット (取り消し用、設計9)
  const [pushUndoStack, setPushUndoStack] = useState<string[]>([]);
  const playerRef = useRef<Player | null>(null);
  if (!playerRef.current) playerRef.current = new Player();
  const compareRef = useRef(false);
  const textareaRef = useRef<HTMLTextAreaElement | null>(null);
  const scoreRef = useRef<HTMLDivElement | null>(null);

  const addLog = useCallback((line: string) => {
    const time = new Date().toLocaleTimeString("ja-JP", { hour12: false });
    setLog((prev) => [...prev.slice(-59), `${time} ${line}`]);
  }, []);

  const parsed = useMemo(() => parseDsl(dsl), [dsl]);
  const lastGoodRef = useRef<Score | null>(null);
  if (parsed.score) lastGoodRef.current = parsed.score;
  const score = parsed.score ?? lastGoodRef.current;
  const tempo = settings.tempo ?? score?.tempo ?? 72;
  const tuning = settings.tuning ?? score?.tuning ?? "septimal";
  const volume = settings.volume ?? 0.8;
  const loop = settings.loop ?? false;

  const displayScore = useMemo<Score | null>(() => {
    if (!score) return null;
    return { ...score, tempo, tuning, title: title || score.title };
  }, [score, tempo, tuning, title]);

  const svg = useMemo(
    () => (displayScore ? layoutToSvg(layoutScore(displayScore)) : ""),
    [displayScore],
  );

  // ABC記譜法で編集されたら、正本のDSLへ変換して同期する。
  // 解析できない間はDSLを最後に正常だった内容のまま保つ。
  const applyAbc = useCallback((text: string) => {
    setAbcText(text);
    const result = parseAbc(text);
    setAbcErrors(result.errors);
    setAbcWarnings(result.warnings);
    if (result.score) {
      dslFromAbcRef.current = true;
      setDsl(scoreToDsl(result.score));
      if (result.score.title) setTitle(result.score.title);
      setSettings((s) => ({
        ...s,
        tempo: result.score?.tempo,
        tuning: result.score?.tuning,
        notation: "abc",
      }));
    }
  }, []);

  const switchNotation = useCallback(
    (next: "dsl" | "abc") => {
      if (next === notation) return;
      if (next === "abc") {
        if (displayScore) {
          setAbcText(scoreToAbc(displayScore));
          setAbcErrors([]);
          setAbcWarnings([]);
        }
        addLog("ABC記譜法へ切替 (編集はDSLへ自動変換されます)");
      } else if (abcErrors.length > 0) {
        addLog("ABCにエラーがあるため、DSLは最後に正常だった内容を表示します");
      } else {
        addLog("Factor DSLへ切替");
      }
      setNotation(next);
      setSettings((s) => ({ ...s, notation: next }));
    },
    [notation, displayScore, abcErrors, addLog],
  );

  // フレーズ採用・展開・案の適用など、ABC以外からDSLが変わったらABC表示も追随する
  useEffect(() => {
    if (notation !== "abc") return;
    if (dslFromAbcRef.current) {
      dslFromAbcRef.current = false;
      return;
    }
    if (parsed.score) {
      setAbcText(scoreToAbc({ ...parsed.score, title, tempo, tuning }));
      setAbcErrors([]);
      setAbcWarnings([]);
    }
    // dsl の変化だけを契機にする
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [dsl]);

  // 曲名・テンポ・調律のUI変更をABCヘッダへも反映する
  const updateAbcHeader = useCallback(
    (pattern: RegExp, line: string) => {
      if (notation !== "abc") return;
      setAbcText((prev) =>
        pattern.test(prev)
          ? prev.replace(pattern, line)
          : prev.replace(/^(X:.*)$/m, `$1\n${line}`),
      );
    },
    [notation],
  );

  // playhead highlight
  useEffect(() => {
    const root = scoreRef.current;
    if (!root) return;
    root.querySelectorAll(".bar-highlight").forEach((el) => {
      const bar = Number(el.getAttribute("data-bar"));
      (el as SVGElement).style.fill =
        playingLabel === "editor" && bar === currentBar
          ? "var(--color-accent-muted)"
          : "transparent";
    });
  }, [currentBar, playingLabel, svg]);

  // autosave
  const save = useMutation({
    mutationFn: () =>
      api.saveProject({
        id: project.id,
        title: title.trim() || "無題",
        dsl,
        variants,
        settings,
        notes,
      }),
    onSuccess: () => {
      setSaveState(
        `保存済み ${new Date().toLocaleTimeString("ja-JP", { hour12: false })}`,
      );
      void queryClient.invalidateQueries({ queryKey: ["projects"] });
    },
    onError: (e) => setSaveState(`保存失敗: ${String(e)}`),
  });
  const saveRef = useRef(save.mutate);
  saveRef.current = save.mutate;
  const firstRender = useRef(true);
  useEffect(() => {
    if (firstRender.current) {
      firstRender.current = false;
      return;
    }
    setSaveState("未保存の変更あり");
    const t = window.setTimeout(() => saveRef.current(), 900);
    return () => window.clearTimeout(t);
  }, [title, dsl, variants, settings, notes]);

  const stopAll = useCallback(() => {
    compareRef.current = false;
    playerRef.current?.stop();
    setPlayingLabel(null);
    setCurrentBar(0);
  }, []);

  const playScore = useCallback(
    (
      target: Score,
      label: string,
      opts?: {
        startBar?: number;
        startBeat?: number;
        loop?: boolean;
        onDone?: () => void;
      },
    ) => {
      playerRef.current?.play(target, {
        tempo,
        tuning,
        loop: opts?.loop ?? false,
        volume,
        startBar: opts?.startBar ?? 1,
        startBeat: opts?.startBeat,
        onBar: (bar) => setCurrentBar(bar),
        onEnd: () => {
          setPlayingLabel(null);
          setCurrentBar(0);
          opts?.onDone?.();
        },
      });
      setPlayingLabel(label);
    },
    [tempo, tuning, volume],
  );

  const runEditor = useCallback(() => {
    if (notation === "abc" && abcErrors.length > 0) {
      addLog(`実行できません: ABC ${abcErrors[0]?.message ?? "解析エラー"}`);
      return;
    }
    if (!parsed.score) {
      addLog(`実行できません: ${parsed.errors[0]?.message ?? "解析エラー"}`);
      return;
    }
    compareRef.current = false;
    const target = { ...parsed.score, tempo, tuning, title };
    playScore(target, "editor", {
      startBar,
      startBeat:
        startBeatOverride ?? scoreBarStartBeat(target, startBar),
      loop,
    });
    addLog(
      `▶ Run「${title}」${barCount(target)}小節 ♩=${tempo} ${tuning}${loop ? " loop" : ""} ${
        startBeatOverride !== null
          ? `${scorePositionLabel(target, startBeatOverride)}から`
          : `第${startBar}小節から`
      }`,
    );
  }, [parsed, tempo, tuning, title, playScore, startBar, startBeatOverride, loop, addLog, notation, abcErrors]);

  // ピアノロールのスクラブ確定: 開始位置として保持し、再生中なら
  // その位置から鳴らし直す。停止中は次の Run がそこから始まる。
  const onScrub = useCallback(
    (beat: number) => {
      setStartBeatOverride(beat);
      if (score) {
        setStartBar(
          Math.min(
            barCount(score) || 1,
            Math.max(1, scoreBarAtBeat(score, beat)),
          ),
        );
      }
      if (playingLabel !== null && parsed.score) {
        compareRef.current = false;
        const target = { ...parsed.score, tempo, tuning, title };
        playScore(target, "editor", { startBeat: beat, loop });
        addLog(
          `スクラブ: ${scorePositionLabel(target, beat)}から再生`,
        );
      }
    },
    [score, playingLabel, parsed, tempo, tuning, title, playScore, loop, addLog],
  );

  const switchScoreView = useCallback((next: "score" | "piano-roll") => {
    setScoreView(next);
    setSettings((s) => ({ ...s, scoreView: next }));
  }, []);

  useEffect(() => {
    const onKey = (e: KeyboardEvent) => {
      if ((e.metaKey || e.ctrlKey) && e.key === "Enter") {
        e.preventDefault();
        runEditor();
      } else if (e.key === "Escape") {
        stopAll();
      }
    };
    window.addEventListener("keydown", onKey);
    return () => window.removeEventListener("keydown", onKey);
  }, [runEditor, stopAll]);

  useEffect(() => () => playerRef.current?.stop(), []);

  const insertAtCursor = useCallback(
    (text: string) => {
      const ta = textareaRef.current;
      const current = notation === "abc" ? abcText : dsl;
      const apply = notation === "abc" ? applyAbc : setDsl;
      if (!ta) {
        apply(`${current}\n${text}`);
        return;
      }
      const start = ta.selectionStart ?? current.length;
      const end = ta.selectionEnd ?? start;
      const next = current.slice(0, start) + text + current.slice(end);
      apply(next);
      window.setTimeout(() => {
        ta.focus();
        const pos = start + text.length;
        ta.setSelectionRange(pos, pos);
      }, 0);
    },
    [dsl, abcText, notation, applyAbc],
  );

  // 演奏パッド入力の確定: 設定の調律・テンポを正として DSL を再生成し、
  // ABC 表示も追随させる (dsl 変化の effect が処理する)。
  // 譜面と本文は末尾へ自動スクロールする (設計6)。
  const commitPush = useCallback(
    (next: Score, label: string) => {
      setPushUndoStack((stack) => [...stack.slice(-49), dsl]);
      setDsl(scoreToDsl({ ...next, title, tempo, tuning }));
      addLog(label);
      window.setTimeout(() => {
        const scoreEl = scoreRef.current;
        if (scoreEl) scoreEl.scrollTop = scoreEl.scrollHeight;
        const ta = textareaRef.current;
        if (ta) ta.scrollTop = ta.scrollHeight;
      }, 60);
    },
    [dsl, title, tempo, tuning, addLog],
  );

  const undoPush = useCallback(() => {
    setPushUndoStack((stack) => {
      const previous = stack[stack.length - 1];
      if (previous !== undefined) {
        setDsl(previous);
        addLog("演奏パッド取り消し: 直前の状態へ戻しました");
      }
      return stack.slice(0, -1);
    });
  }, [addLog]);

  const deleteProject = useMutation({
    mutationFn: () => api.deleteProject({ id: project.id }),
    onSuccess: onDeleted,
    onError: () => {},
  });

  const validationFindings = useMemo(
    () => (score ? validateScore(score) : []),
    [score],
  );
  const findings = useMemo(
    () => (score ? [...validationFindings, ...harmonyCheck(score)] : []),
    [score, validationFindings],
  );

  // 検証状態の定義はステータスバーと編集欄下の表示で共通:
  // 解析エラーがあればその件数、なければ検証 (小節の拍数など
  // validateScore) の error 件数。和声チェックは別掲で含めない。
  // 注意は検証の warning とABCの警告の合計。
  const parseErrorCount =
    notation === "abc" ? abcErrors.length : parsed.errors.length;
  const statusErrorCount =
    parseErrorCount > 0
      ? parseErrorCount
      : validationFindings.filter((f) => f.severity === "error").length;
  const statusWarningCount =
    parseErrorCount > 0
      ? 0
      : validationFindings.filter((f) => f.severity === "warning").length +
        (notation === "abc" ? abcWarnings.length : 0);

  return (
    <div>
      <div className="flex flex-wrap items-center gap-2 pb-2">
        <input
          {...FIELDS.saveProject.title}
          aria-label="曲名"
          className="font-serif-jp min-w-44 flex-1 rounded-lg border border-[var(--color-border)] bg-[var(--color-bg-surface)] px-3 py-1.5 type-title font-bold"
          value={title}
          onChange={(e) => {
            setTitle(e.target.value);
            updateAbcHeader(/^T:.*$/m, `T:${e.target.value}`);
          }}
        />
        <span className="type-supporting text-[var(--color-text-secondary)]" role="status">
          {saveState}
        </span>
        {confirmDelete ? (
          <>
            <span className="type-body text-[var(--color-error)]">削除しますか?</span>
            <button
              type="button"
              className={btn}
              onClick={() => deleteProject.mutate()}
              disabled={deleteProject.isPending}
            >
              削除する
            </button>
            <button type="button" className={btn} onClick={() => setConfirmDelete(false)}>
              やめる
            </button>
          </>
        ) : (
          <button type="button" className={btn} onClick={() => setConfirmDelete(true)}>
            プロジェクト削除
          </button>
        )}
      </div>

      {/* transport: Sonic Pi 的 Run / Stop / Loop */}
      <div className="sticky top-0 z-10 -mx-1 flex flex-wrap items-center gap-2 rounded-xl border border-[var(--color-border)] bg-[var(--color-bg-surface)] px-3 py-2 pt-safe shadow-[var(--shadow-card)]">
        <button type="button" className={btnAccent} onClick={runEditor} aria-label="実行して再生">
          ▶ Run
        </button>
        <button type="button" className={btn} onClick={stopAll} aria-label="停止">
          ■ Stop
        </button>
        <button
          type="button"
          className={loop ? btnAccent : btn}
          aria-pressed={loop}
          aria-label="ループ再生"
          onClick={() => setSettings((s) => ({ ...s, loop: !loop }))}
        >
          ↻ Loop
        </button>
        <span className="type-body text-[var(--color-text-secondary)]" role="status">
          {playingLabel
            ? playingLabel === "editor"
              ? `再生中 第${currentBar}小節`
              : `試聴中: ${playingLabel}`
            : "停止中"}
        </span>
        <label className={labelCls} htmlFor="tempo-input">
          テンポ ♩=
        </label>
        <input
          id="tempo-input"
          aria-label="テンポ"
          type="number"
          min={20}
          max={240}
          className={`${inputCls} w-20`}
          value={tempo}
          onChange={(e) => {
            const t = Number(e.target.value) || 72;
            setSettings((s) => ({ ...s, tempo: t }));
            updateAbcHeader(/^Q:.*$/m, `Q:1/4=${t}`);
          }}
        />
        <input
          aria-label="テンポスライダー"
          type="range"
          min={30}
          max={160}
          value={Math.min(160, Math.max(30, tempo))}
          onChange={(e) => {
            const t = Number(e.target.value);
            setSettings((s) => ({ ...s, tempo: t }));
            updateAbcHeader(/^Q:.*$/m, `Q:1/4=${t}`);
          }}
          className="w-28"
        />
        <label className={labelCls} htmlFor="tuning-select">
          調律
        </label>
        <select
          id="tuning-select"
          aria-label="調律表"
          className={inputCls}
          value={tuning}
          onChange={(e) => {
            setSettings((s) => ({ ...s, tuning: e.target.value }));
            updateAbcHeader(
              /^%%factor-tuning.*$/m,
              `%%factor-tuning ${e.target.value}`,
            );
          }}
        >
          {TUNING_NAMES.map((t) => (
            <option key={t} value={t}>
              {t}
            </option>
          ))}
        </select>
        <label className={labelCls} htmlFor="start-bar">
          開始小節
        </label>
        <input
          id="start-bar"
          aria-label="再生開始小節"
          type="number"
          min={1}
          max={score ? barCount(score) : 1}
          className={`${inputCls} w-16`}
          value={startBar}
          onChange={(e) => {
            setStartBar(Math.max(1, Number(e.target.value) || 1));
            setStartBeatOverride(null);
          }}
        />
        <label className={labelCls} htmlFor="volume-range">
          音量
        </label>
        <input
          id="volume-range"
          aria-label="音量"
          type="range"
          min={0}
          max={100}
          value={Math.round(volume * 100)}
          onChange={(e) =>
            setSettings((s) => ({ ...s, volume: Number(e.target.value) / 100 }))
          }
          className="w-24"
        />
        <StatusBar
          score={score}
          tuning={tuning}
          errorCount={statusErrorCount}
          warningCount={statusWarningCount}
          stale={parseErrorCount > 0 && score !== null}
        />
      </div>

      <div className="grid gap-4 pt-4 lg:grid-cols-[minmax(400px,5fr)_7fr]">
        {/* score */}
        <section aria-label="譜面" className="order-1 lg:order-2">
          <div className="flex items-center justify-end gap-1 pb-2">
            <div
              className="flex gap-1"
              role="group"
              aria-label="楽譜表示の切替"
            >
              <button
                type="button"
                className={scoreView === "score" ? btnAccent : btn}
                aria-pressed={scoreView === "score"}
                onClick={() => switchScoreView("score")}
              >
                楽譜
              </button>
              <button
                type="button"
                className={scoreView === "piano-roll" ? btnAccent : btn}
                aria-pressed={scoreView === "piano-roll"}
                onClick={() => switchScoreView("piano-roll")}
              >
                ピアノロール
              </button>
            </div>
          </div>
          {scoreView === "piano-roll" ? (
            displayScore ? (
              <PianoRollView
                score={displayScore}
                tuning={tuning}
                volume={volume}
                playerRef={playerRef}
                playing={playingLabel === "editor"}
                startBeat={
                  startBeatOverride ??
                  scoreBarStartBeat(displayScore, startBar)
                }
                onScrub={onScrub}
              />
            ) : (
              <div className="rounded-xl bg-[var(--color-bg-paper)] p-3 shadow-[var(--shadow-card)]">
                <p className="p-6 text-[var(--color-ink)]">
                  DSLを解析できません。左のエラーを直してください。
                </p>
              </div>
            )
          ) : (
            <div className="rounded-xl bg-[var(--color-bg-paper)] p-3 shadow-[var(--shadow-card)]">
              {displayScore ? (
                <div
                  ref={scoreRef}
                  className="max-h-[70vh] overflow-auto"
                  dangerouslySetInnerHTML={{ __html: svg }}
                />
              ) : (
                <p className="p-6 text-[var(--color-ink)]">
                  DSLを解析できません。左のエラーを直してください。
                </p>
              )}
            </div>
          )}
          <div className="flex flex-wrap gap-1 pt-3" role="tablist" aria-label="支援パネル">
            {(
              [
                ["propose", "フレーズ提案"],
                ["push", "演奏パッド"],
                ["develop", "展開支援"],
                ["variants", `案比較 (${variants.length})`],
                ["check", "チェック"],
                ["export", "出力"],
                ["help", "ヘルプ・例"],
              ] as [Tab, string][]
            ).map(([key, label]) => (
              <button
                key={key}
                type="button"
                role="tab"
                aria-selected={tab === key}
                className={tab === key ? btnAccent : btn}
                onClick={() => setTab(key)}
              >
                {label}
              </button>
            ))}
          </div>
          <div className="pt-3">
            {tab === "propose" && (
              <ProposePanel
                onPlay={(s, label) => playScore(s, label)}
                onAdopt={(cand) => {
                  setDsl(cand.dsl);
                  addLog(`フレーズ${cand.label}をエディタへ採用`);
                }}
                onSaveVariant={(cand) => {
                  setVariants((v) => [
                    ...v,
                    {
                      id: `v${Date.now()}`,
                      name: cand.label,
                      note: cand.note,
                      dsl: cand.dsl,
                    },
                  ]);
                  addLog(`フレーズ${cand.label}を案として保存`);
                }}
              />
            )}
            {tab === "push" && (
              <PushPanel
                score={displayScore}
                disabledReason={
                  notation === "abc" && abcErrors.length > 0
                    ? `ABCにエラーがあります (${abcErrors[0]?.message ?? ""})`
                    : parsed.errors.length > 0
                      ? `DSLにエラーがあります (${parsed.errors[0]?.message ?? ""})`
                      : !parsed.score
                        ? "スコアを解析できません"
                        : null
                }
                tuning={tuning}
                tempo={tempo}
                volume={volume}
                playerRef={playerRef}
                settings={settings}
                onSettingsChange={(patch) =>
                  setSettings((prev) => ({ ...prev, ...patch }))
                }
                onCommit={commitPush}
                onUndo={undoPush}
                canUndo={pushUndoStack.length > 0}
                addLog={addLog}
              />
            )}
            {tab === "develop" && score && (
              <DevelopPanel
                score={score}
                onPlay={(s, label) => playScore(s, label)}
                onReplace={(cand) => {
                  setDsl(scoreToDsl({ ...cand.score, title }));
                  addLog(`展開候補「${cand.label}」で置換`);
                }}
                onAppend={(cand) => {
                  const next: Score = {
                    ...score,
                    staves: score.staves.map((staff, si) =>
                      si === 0
                        ? {
                            ...staff,
                            voices: staff.voices.map((voice, vi) =>
                              vi === 0
                                ? appendVoices(voice, cand.voice)
                                : voice,
                            ),
                          }
                        : staff,
                    ),
                  };
                  setDsl(scoreToDsl({ ...next, title }));
                  addLog(`展開候補「${cand.label}」を第一声部の末尾に追加`);
                }}
                onSaveVariant={(cand) => {
                  setVariants((v) => [
                    ...v,
                    {
                      id: `v${Date.now()}`,
                      name: `展開: ${cand.label}`,
                      note: `罰点 ${cand.metrics.penalty.toFixed(2)}`,
                      dsl: scoreToDsl({ ...cand.score, title }),
                    },
                  ]);
                  addLog(`展開候補「${cand.label}」を案として保存`);
                }}
              />
            )}
            {tab === "variants" && (
              <VariantsPanel
                variants={variants}
                currentDsl={dsl}
                currentTitle={title}
                onChange={setVariants}
                onPlay={(s, label, onDone) => playScore(s, label, { onDone })}
                onApply={(v) => {
                  setDsl(v.dsl);
                  addLog(`案「${v.name}」をエディタへ`);
                }}
                compareRef={compareRef}
                stopAll={stopAll}
                addLog={addLog}
              />
            )}
            {tab === "check" && score && (
              <CheckPanel
                score={score}
                findings={findings}
                tuning={tuning}
                parseErrors={notation === "abc" ? abcErrors : parsed.errors}
              />
            )}
            {tab === "export" && (
              <div className="grid gap-3">
                {score ? (
                  <ExportPanel
                    score={{ ...score, tempo, tuning, title }}
                    dsl={dsl}
                    notes={notes}
                    variants={variants}
                    findings={findings}
                    tempo={tempo}
                    tuning={tuning}
                    addLog={addLog}
                  />
                ) : (
                  <p className="rounded-xl border border-[var(--color-border)] bg-[var(--color-bg-surface)] p-3 type-body text-[var(--color-text-secondary)]">
                    楽譜の出力は、DSLのエラーを直すと使えます。
                  </p>
                )}
                <SourceExportPanel addLog={addLog} />
              </div>
            )}
            {tab === "help" && (
              <HelpPanel
                onApply={(dslText, name) => {
                  setDsl(dslText);
                  addLog(`例「${name}」をエディタへ`);
                }}
                onSaveVariant={(dslText, name, note) => {
                  setVariants((v) => [
                    ...v,
                    { id: `v${Date.now()}`, name, note, dsl: dslText },
                  ]);
                  addLog(`例「${name}」を案として保存`);
                }}
              />
            )}
          </div>
        </section>

        {/* editor */}
        <section aria-label="記譜エディタ" className="order-2 lg:order-1">
          <div className="flex flex-wrap items-center gap-2 pb-1">
            <h2 className="font-serif-jp type-input font-bold">
              {notation === "abc" ? "ABC記譜法" : "Factor DSL (cmn記法)"}
            </h2>
            <div className="flex gap-1" role="group" aria-label="記譜法の切替">
              <button
                type="button"
                className={notation === "dsl" ? btnAccent : btn}
                aria-pressed={notation === "dsl"}
                onClick={() => switchNotation("dsl")}
              >
                Factor DSL
              </button>
              <button
                type="button"
                className={notation === "abc" ? btnAccent : btn}
                aria-pressed={notation === "abc"}
                onClick={() => switchNotation("abc")}
              >
                ABC記譜法
              </button>
            </div>
            {notation === "abc" && (
              <label className={`${btn} cursor-pointer`}>
                ABCファイルを開く
                <input
                  type="file"
                  accept=".abc,.txt,text/plain"
                  aria-label="ABCファイルを開く"
                  className="hidden"
                  onChange={(e) => {
                    const file = e.target.files?.[0];
                    e.target.value = "";
                    if (!file) return;
                    void file.text().then((text) => {
                      applyAbc(text);
                      addLog(`ABCファイル「${file.name}」を読み込み`);
                    });
                  }}
                />
              </label>
            )}
            <span className="ml-auto type-supporting text-[var(--color-text-secondary)]">
              ⌘/Ctrl+Enter で Run、Esc で Stop
            </span>
          </div>
          {notation === "abc" ? (
            <textarea
              ref={textareaRef}
              aria-label="ABC記譜法本文"
              className="font-dsl h-[46vh] w-full rounded-xl border border-[var(--color-border)] bg-[var(--color-bg-surface)] p-3 type-code leading-relaxed text-[var(--color-text-primary)]"
              value={abcText}
              onChange={(e) => applyAbc(e.target.value)}
              spellCheck={false}
            />
          ) : (
            <textarea
              {...FIELDS.saveProject.dsl}
              ref={textareaRef}
              aria-label="Factor DSL本文"
              className="font-dsl h-[46vh] w-full rounded-xl border border-[var(--color-border)] bg-[var(--color-bg-surface)] p-3 type-code leading-relaxed text-[var(--color-text-primary)]"
              value={dsl}
              onChange={(e) => setDsl(e.target.value)}
              spellCheck={false}
            />
          )}
          {notation === "abc" && abcErrors.length > 0 ? (
            <ul className="rounded-lg border border-[var(--color-error)] bg-[var(--color-bg-surface)] p-2 type-body text-[var(--color-error)]">
              {abcErrors.slice(0, 8).map((e, i) => (
                <li key={i}>ABC検証エラー: {e.message}</li>
              ))}
            </ul>
          ) : notation === "dsl" && parsed.errors.length > 0 ? (
            <ul className="rounded-lg border border-[var(--color-error)] bg-[var(--color-bg-surface)] p-2 type-body text-[var(--color-error)]">
              {parsed.errors.slice(0, 8).map((e, i) => (
                <li key={i}>検証エラー: {e.message}</li>
              ))}
            </ul>
          ) : (
            <p
              className={`pt-1 type-body ${statusErrorCount > 0 ? "text-[var(--color-error)]" : "text-[var(--color-success)]"}`}
              role="status"
            >
              {statusErrorCount > 0
                ? `検証エラー ${statusErrorCount}件`
                : "検証OK"}
              : {score ? `${barCount(score)}小節` : ""} /{" "}
              {harmonyVerdict(findings.filter((f) => f.kind !== "bar-duration" && f.kind !== "spelling"))}
              {notation === "abc" ? " / DSLへ自動変換・保存中" : ""}
            </p>
          )}
          {notation === "abc" && abcWarnings.length > 0 && (
            <ul className="pt-1 type-body text-[var(--color-accent)]">
              {abcWarnings.slice(0, 6).map((w, i) => (
                <li key={i}>注意: {w}</li>
              ))}
            </ul>
          )}

          <NotePad
            tonic={score?.tonic ?? { step: 31, semi: 65 }}
            tuning={tuning}
            volume={volume}
            playerRef={playerRef}
            onInsert={insertAtCursor}
            notation={notation}
          />

          <div className="pt-3">
            <h3 className={labelCls}>素材を挿入 (カーソル位置)</h3>
            <div className="flex flex-wrap gap-1 pt-1">
              {(notation === "abc" ? ABC_SNIPPETS : SNIPPETS).map((s) => (
                <button
                  key={s.name}
                  type="button"
                  className={btn}
                  onClick={() => insertAtCursor(`${s.text}\n`)}
                >
                  {s.name}
                </button>
              ))}
            </div>
          </div>

          <div className="pt-4">
            <label className={labelCls} htmlFor="notes-area">
              作曲ノート (HTML出力に含まれます)
            </label>
            <textarea
              id="notes-area"
              {...FIELDS.saveProject.notes}
              aria-label="作曲ノート"
              className="mt-1 h-28 w-full rounded-xl border border-[var(--color-border)] bg-[var(--color-bg-surface)] p-3 type-body leading-relaxed"
              value={notes}
              onChange={(e) => setNotes(e.target.value)}
              placeholder="選択の経緯、次に試すこと…"
            />
          </div>

          <div className="pt-4">
            <h3 className={labelCls}>実行ログ</h3>
            <pre
              aria-label="実行ログ"
              className="font-dsl mt-1 max-h-36 overflow-auto rounded-xl bg-[var(--color-code-bg)] p-3 type-supporting leading-relaxed text-[var(--color-code-text)]"
            >
              {log.join("\n")}
            </pre>
          </div>
        </section>
      </div>
    </div>
  );
}

function NotePad({
  tonic,
  tuning,
  volume,
  playerRef,
  onInsert,
  notation,
}: {
  tonic: { step: number; semi: number };
  tuning: string;
  volume: number;
  playerRef: React.RefObject<Player | null>;
  onInsert: (text: string) => void;
  notation: "dsl" | "abc";
}) {
  const [octave, setOctave] = useState(4);
  const [alter, setAlter] = useState<"" | "is" | "es">("");
  const [dur, setDur] = useState("q");
  const letters = ["c", "d", "e", "f", "g", "a", "b"];
  // ABC: L:1/4 前提の音価表記と、オクターブ記号 (大文字=4, 小文字=5, , / ')
  const abcDur: Record<string, string> = {
    w: "4", "h.": "3", h: "2", "q.": "3/2", q: "", e: "/2", s: "/4",
  };
  const abcName = (letter: string, oct: number, withAlter: boolean) => {
    const acc = withAlter ? (alter === "is" ? "^" : alter === "es" ? "_" : "") : "";
    if (oct <= 4) return `${acc}${letter.toUpperCase()}${",".repeat(4 - oct)}`;
    return `${acc}${letter}${"'".repeat(oct - 5)}`;
  };
  const insertPitch = (letter: string) => {
    const token = `${letter}${alter}${octave}`;
    const pitch = parsePitchToken(token);
    if (pitch) playerRef.current?.playPitch(freqFor(pitch, tonic, tuning), volume);
    if (notation === "abc")
      onInsert(`${abcName(letter, octave, true)}${abcDur[dur] ?? ""} `);
    else onInsert(`${token} ${dur} , `);
  };
  return (
    <div className="pt-3">
      <h3 className={labelCls}>音符入力 (押すと鳴って挿入)</h3>
      <div className="flex flex-wrap items-center gap-1 pt-1">
        {letters.map((l) => (
          <button
            key={l}
            type="button"
            className={`${btn} font-dsl min-w-11 type-input font-bold`}
            aria-label={`音 ${l}${alter}${octave} を挿入`}
            onClick={() => insertPitch(l)}
          >
            {l}
            {alter === "is" ? "♯" : alter === "es" ? "♭" : ""}
          </button>
        ))}
        <select
          aria-label="オクターブ"
          className={inputCls}
          value={octave}
          onChange={(e) => setOctave(Number(e.target.value))}
        >
          {[2, 3, 4, 5, 6].map((o) => (
            <option key={o} value={o}>
              {o}
            </option>
          ))}
        </select>
        <select
          aria-label="変化記号"
          className={inputCls}
          value={alter}
          onChange={(e) => setAlter(e.target.value as "" | "is" | "es")}
        >
          <option value="">♮</option>
          <option value="is">♯ is</option>
          <option value="es">♭ es</option>
        </select>
        <select
          aria-label="音価"
          className={inputCls}
          value={dur}
          onChange={(e) => setDur(e.target.value)}
        >
          <option value="w">全音符 w</option>
          <option value="h.">付点二分 h.</option>
          <option value="h">二分 h</option>
          <option value="q.">付点四分 q.</option>
          <option value="q">四分 q</option>
          <option value="e">八分 e</option>
          <option value="s">十六分 s</option>
        </select>
        <button
          type="button"
          className={btn}
          onClick={() =>
            onInsert(notation === "abc" ? `z${abcDur[dur] ?? ""} ` : `rest ${dur} , `)
          }
        >
          休符
        </button>
        <button
          type="button"
          className={btn}
          onClick={() => onInsert(notation === "abc" ? "|\n" : "barline ,\n")}
        >
          小節線
        </button>
        <button
          type="button"
          className={btn}
          onClick={() =>
            onInsert(
              notation === "abc"
                ? `[${abcName("a", octave, false)}${abcName("c", octave + 1, false)}]${abcDur[dur] ?? ""} `
                : `[ a${octave} , c${octave + 1} , ] cmn-raw chord ${dur} , `,
            )
          }
        >
          和音
        </button>
      </div>
    </div>
  );
}

function ProposePanel({
  onPlay,
  onAdopt,
  onSaveVariant,
}: {
  onPlay: (score: Score, label: string) => void;
  onAdopt: (cand: PhraseCandidate) => void;
  onSaveVariant: (cand: PhraseCandidate) => void;
}) {
  const [ensemble, setEnsemble] = useState(ENSEMBLES[0] ?? "ピアノ独奏");
  const [mood, setMood] = useState(MOOD_NAMES[0] ?? "静かな夜");
  const [tonicIdx, setTonicIdx] = useState(0);
  const [timeSig, setTimeSig] = useState("3/4");
  const [bars, setBars] = useState(8);
  const [tempo, setTempo] = useState(56);
  const [seed, setSeed] = useState(1);
  const [candidates, setCandidates] = useState<PhraseCandidate[]>([]);

  const generate = () => {
    const tonic = TONIC_CHOICES[tonicIdx] ?? TONIC_CHOICES[0];
    const [num, den] = timeSig.split("/").map(Number);
    if (!tonic) return;
    setCandidates(
      generatePhrases({
        ensemble,
        mood,
        tonicName: tonic.name,
        mode: tonic.mode,
        time: [num ?? 3, den ?? 4],
        bars,
        tempo,
        seed,
      }),
    );
  };

  return (
    <div className="rounded-xl border border-[var(--color-border)] bg-[var(--color-bg-surface)] p-3">
      <p className="type-body text-[var(--color-text-secondary)]">
        編成・雰囲気・調を指定すると、決定的生成器が3案を提示します (同じ種では同じ案)。
        試聴して、採用するか案として保存してください。
      </p>
      <div className="flex flex-wrap items-end gap-2 pt-2">
        <label className="flex flex-col gap-1">
          <span className={labelCls}>編成</span>
          <select aria-label="編成" className={inputCls} value={ensemble} onChange={(e) => setEnsemble(e.target.value)}>
            {ENSEMBLES.map((e) => (
              <option key={e} value={e}>{e}</option>
            ))}
          </select>
        </label>
        <label className="flex flex-col gap-1">
          <span className={labelCls}>雰囲気</span>
          <select aria-label="雰囲気" className={inputCls} value={mood} onChange={(e) => setMood(e.target.value)}>
            {MOOD_NAMES.map((m) => (
              <option key={m} value={m}>{m}</option>
            ))}
          </select>
        </label>
        <label className="flex flex-col gap-1">
          <span className={labelCls}>調</span>
          <select aria-label="調" className={inputCls} value={tonicIdx} onChange={(e) => setTonicIdx(Number(e.target.value))}>
            {TONIC_CHOICES.map((t, i) => (
              <option key={t.label} value={i}>{t.label}</option>
            ))}
          </select>
        </label>
        <label className="flex flex-col gap-1">
          <span className={labelCls}>拍子</span>
          <select aria-label="拍子" className={inputCls} value={timeSig} onChange={(e) => setTimeSig(e.target.value)}>
            {["3/4", "4/4", "2/4", "6/8"].map((t) => (
              <option key={t} value={t}>{t}</option>
            ))}
          </select>
        </label>
        <label className="flex flex-col gap-1">
          <span className={labelCls}>小節数</span>
          <input aria-label="小節数" type="number" min={2} max={32} className={`${inputCls} w-20`} value={bars} onChange={(e) => setBars(Math.max(2, Math.min(32, Number(e.target.value) || 8)))} />
        </label>
        <label className="flex flex-col gap-1">
          <span className={labelCls}>テンポ</span>
          <input aria-label="提案テンポ" type="number" min={30} max={180} className={`${inputCls} w-20`} value={tempo} onChange={(e) => setTempo(Number(e.target.value) || 56)} />
        </label>
        <label className="flex flex-col gap-1">
          <span className={labelCls}>種</span>
          <input aria-label="生成の種" type="number" className={`${inputCls} w-20`} value={seed} onChange={(e) => setSeed(Number(e.target.value) || 1)} />
        </label>
        <button type="button" className={btnAccent} onClick={generate}>
          3案を提案
        </button>
        <button
          type="button"
          className={btn}
          onClick={() => {
            setSeed((s) => s + 1);
          }}
        >
          種を変える
        </button>
      </div>
      <div className="grid gap-3 pt-3 xl:grid-cols-3">
        {candidates.map((cand) => (
          <article key={cand.label} className="rounded-lg border border-[var(--color-border)] p-2">
            <h3 className="font-serif-jp font-bold">{cand.label}</h3>
            <p className="pb-2 type-supporting text-[var(--color-text-secondary)]">{cand.note}</p>
            <MiniScore score={cand.score} label={`${cand.label}の譜例`} />
            <div className="flex flex-wrap gap-1 pt-2">
              <button type="button" className={btn} onClick={() => onPlay(cand.score, cand.label)} aria-label={`${cand.label}を試聴`}>
                ▶ 試聴
              </button>
              <button type="button" className={btnAccent} onClick={() => onAdopt(cand)}>
                採用
              </button>
              <button type="button" className={btn} onClick={() => onSaveVariant(cand)}>
                案として保存
              </button>
            </div>
          </article>
        ))}
      </div>
      {candidates.length === 0 && (
        <p className="pt-3 type-body text-[var(--color-text-secondary)]">条件を選んで「3案を提案」を押してください。</p>
      )}
    </div>
  );
}

function DevelopPanel({
  score,
  onPlay,
  onReplace,
  onAppend,
  onSaveVariant,
}: {
  score: Score;
  onPlay: (score: Score, label: string) => void;
  onReplace: (cand: DevelopCandidate) => void;
  onAppend: (cand: DevelopCandidate) => void;
  onSaveVariant: (cand: DevelopCandidate) => void;
}) {
  const voiceOptions = useMemo(() => {
    const out: { label: string; voice: Voice }[] = [];
    score.staves.forEach((staff, si) => {
      staff.voices.forEach((voice, vi) => {
        out.push({
          label: `${si + 1}段目 (${staff.clef === "treble" ? "ト音" : staff.clef === "bass" ? "ヘ音" : staff.clef === "percussion" ? "打楽器" : "打楽器1線"}) ${vi + 1}声部`,
          voice,
        });
      });
    });
    return out;
  }, [score]);
  const [voiceIdx, setVoiceIdx] = useState(0);
  const [fromBar, setFromBar] = useState(1);
  const [toBar, setToBar] = useState(4);
  const [candidates, setCandidates] = useState<DevelopCandidate[]>([]);
  const [error, setError] = useState("");

  const generate = () => {
    const voice = voiceOptions[voiceIdx]?.voice;
    if (!voice) return;
    const notes = voice.notes.filter((n) => n.bar >= fromBar && n.bar <= toBar);
    if (!notes.some((n) => n.pitches.length > 0)) {
      setError("その範囲に音符がありません");
      setCandidates([]);
      return;
    }
    setError("");
    const offset = notes[0]?.startBeat ?? 0;
    const motive: Voice = {
      notes: notes.map((n) => ({
        ...n,
        bar: n.bar - fromBar + 1,
        startBeat: n.startBeat - offset,
        pitches: n.pitches.map((p) => ({ ...p })),
        marks: n.marks.filter((m) => !m.startsWith("rehearsal:") && !m.startsWith("tempo:")),
      })),
    };
    setCandidates(developCandidates(motive, score));
  };

  return (
    <div className="rounded-xl border border-[var(--color-border)] bg-[var(--color-bg-surface)] p-3">
      <p className="type-body text-[var(--color-text-secondary)]">
        動機の範囲を指定すると、移調・反転・逆行・拡大・模倣などの展開候補を
        罰点 (純正律偏差・音域・跳躍・輪郭・長さ) の低い順に提示します。
      </p>
      <div className="flex flex-wrap items-end gap-2 pt-2">
        <label className="flex flex-col gap-1">
          <span className={labelCls}>対象声部</span>
          <select aria-label="対象声部" className={inputCls} value={voiceIdx} onChange={(e) => setVoiceIdx(Number(e.target.value))}>
            {voiceOptions.map((v, i) => (
              <option key={v.label} value={i}>{v.label}</option>
            ))}
          </select>
        </label>
        <label className="flex flex-col gap-1">
          <span className={labelCls}>開始小節</span>
          <input aria-label="動機の開始小節" type="number" min={1} className={`${inputCls} w-20`} value={fromBar} onChange={(e) => setFromBar(Math.max(1, Number(e.target.value) || 1))} />
        </label>
        <label className="flex flex-col gap-1">
          <span className={labelCls}>終了小節</span>
          <input aria-label="動機の終了小節" type="number" min={1} className={`${inputCls} w-20`} value={toBar} onChange={(e) => setToBar(Math.max(1, Number(e.target.value) || 4))} />
        </label>
        <button type="button" className={btnAccent} onClick={generate}>
          展開候補を生成
        </button>
        {error && <span className="type-body text-[var(--color-error)]">{error}</span>}
      </div>
      <ol className="grid gap-2 pt-3">
        {candidates.slice(0, 14).map((cand, i) => (
          <li
            key={`${cand.label}-${i}`}
            className="flex flex-wrap items-center gap-2 rounded-lg border border-[var(--color-border)] px-3 py-2"
          >
            <span className="font-serif-jp type-heading font-bold">{i + 1}</span>
            <span className="min-w-36 font-bold">{cand.label}</span>
            <span className="type-supporting text-[var(--color-text-secondary)]">
              罰点 {cand.metrics.penalty.toFixed(2)} / JI偏差 {cand.metrics.jiMeanCents.toFixed(1)}¢ /
              純正率 {Math.round(cand.metrics.exactFraction * 100)}% / 音域 {cand.metrics.rangeSemitones}半音 /
              平均跳躍 {cand.metrics.meanLeap.toFixed(1)} / 輪郭 {Math.round(cand.metrics.contour * 100)}%
            </span>
            <span className="ml-auto flex gap-1">
              <button type="button" className={btn} onClick={() => onPlay(cand.score, cand.label)} aria-label={`${cand.label}を試聴`}>
                ▶ 試聴
              </button>
              <button type="button" className={btn} onClick={() => onAppend(cand)}>
                末尾に追加
              </button>
              <button type="button" className={btn} onClick={() => onReplace(cand)}>
                置換
              </button>
              <button type="button" className={btn} onClick={() => onSaveVariant(cand)}>
                案保存
              </button>
            </span>
          </li>
        ))}
      </ol>
      {candidates.length === 0 && (
        <p className="pt-3 type-body text-[var(--color-text-secondary)]">
          例: 「夜の窓辺」なら 1段目 1〜4小節が動機です。
        </p>
      )}
    </div>
  );
}

function VariantsPanel({
  variants,
  currentDsl,
  currentTitle,
  onChange,
  onPlay,
  onApply,
  compareRef,
  stopAll,
  addLog,
}: {
  variants: Variant[];
  currentDsl: string;
  currentTitle: string;
  onChange: (v: Variant[]) => void;
  onPlay: (score: Score, label: string, onDone?: () => void) => void;
  onApply: (v: Variant) => void;
  compareRef: React.RefObject<boolean>;
  stopAll: () => void;
  addLog: (line: string) => void;
}) {
  const [name, setName] = useState("");
  const [note, setNote] = useState("");
  const [aId, setAId] = useState<string | null>(null);
  const [bId, setBId] = useState<string | null>(null);

  const playVariant = (v: Variant, onDone?: () => void) => {
    const parsed = parseDsl(v.dsl);
    if (!parsed.score) {
      addLog(`案「${v.name}」を解析できません: ${parsed.errors[0]?.message ?? ""}`);
      onDone?.();
      return;
    }
    onPlay(parsed.score, v.name, onDone);
  };

  const compare = () => {
    const a = variants.find((v) => v.id === aId);
    const b = variants.find((v) => v.id === bId);
    if (!a || !b) return;
    compareRef.current = true;
    addLog(`A/B交互再生: ${a.name} ⇄ ${b.name}`);
    const loopAB = (first: Variant, second: Variant) => {
      if (!compareRef.current) return;
      playVariant(first, () => {
        if (compareRef.current) loopAB(second, first);
      });
    };
    loopAB(a, b);
  };

  return (
    <div className="rounded-xl border border-[var(--color-border)] bg-[var(--color-bg-surface)] p-3">
      <div className="flex flex-wrap items-end gap-2">
        <label className="flex flex-col gap-1">
          <span className={labelCls}>案の名前</span>
          <input
            aria-label="案の名前"
            className={inputCls}
            value={name}
            onChange={(e) => setName(e.target.value)}
            placeholder={`案${variants.length + 1}`}
          />
        </label>
        <label className="flex min-w-52 flex-1 flex-col gap-1">
          <span className={labelCls}>メモ</span>
          <input
            aria-label="案のメモ"
            className={inputCls}
            value={note}
            onChange={(e) => setNote(e.target.value)}
            placeholder="この案の狙い"
          />
        </label>
        <button
          type="button"
          className={btnAccent}
          onClick={() => {
            const v: Variant = {
              id: `v${Date.now()}`,
              name: name.trim() || `案${variants.length + 1}`,
              note,
              dsl: currentDsl,
            };
            onChange([...variants, v]);
            setName("");
            setNote("");
            addLog(`現在の「${currentTitle}」を案「${v.name}」として保存`);
          }}
        >
          現在を案として保存
        </button>
      </div>

      <div className="flex flex-wrap items-center gap-2 pt-3">
        <span className="type-body">
          A: {variants.find((v) => v.id === aId)?.name ?? "未選択"} / B:{" "}
          {variants.find((v) => v.id === bId)?.name ?? "未選択"}
        </span>
        <button type="button" className={btn} onClick={compare} disabled={!aId || !bId || aId === bId}>
          A/B交互再生
        </button>
        <button type="button" className={btn} onClick={stopAll}>
          ■ 停止
        </button>
      </div>

      <div className="grid gap-3 pt-3 xl:grid-cols-2">
        {variants.map((v) => {
          const parsed = parseDsl(v.dsl);
          return (
            <article key={v.id} className="rounded-lg border border-[var(--color-border)] p-2">
              <h3 className="font-serif-jp font-bold">
                {v.name}
                {v.id === aId && <span className="pl-2 text-[var(--color-accent)]">[A]</span>}
                {v.id === bId && <span className="pl-2 text-[var(--color-success)]">[B]</span>}
              </h3>
              {v.note && <p className="pb-1 type-supporting text-[var(--color-text-secondary)]">{v.note}</p>}
              {parsed.score ? (
                <MiniScore score={parsed.score} label={`${v.name}の譜例`} />
              ) : (
                <p className="type-body text-[var(--color-error)]">
                  解析エラー: {parsed.errors[0]?.message}
                </p>
              )}
              <div className="flex flex-wrap gap-1 pt-2">
                <button type="button" className={btn} onClick={() => playVariant(v)} aria-label={`${v.name}を試聴`}>
                  ▶ 試聴
                </button>
                <button type="button" className={btn} onClick={() => setAId(v.id)}>
                  Aに設定
                </button>
                <button type="button" className={btn} onClick={() => setBId(v.id)}>
                  Bに設定
                </button>
                <button type="button" className={btnAccent} onClick={() => onApply(v)}>
                  エディタへ
                </button>
                <button
                  type="button"
                  className={btn}
                  onClick={() => onChange(variants.filter((x) => x.id !== v.id))}
                >
                  削除
                </button>
              </div>
            </article>
          );
        })}
      </div>
      {variants.length === 0 && (
        <p className="pt-3 type-body text-[var(--color-text-secondary)]">
          まだ案がありません。フレーズ提案・展開支援から保存するか、現在を案として保存してください。
        </p>
      )}
    </div>
  );
}

function CheckPanel({
  score,
  findings,
  tuning,
  parseErrors,
}: {
  score: Score;
  findings: ReturnType<typeof harmonyCheck>;
  tuning: string;
  parseErrors: { message: string }[];
}) {
  const analyses = useMemo(() => tuningAnalysis(score), [score]);
  // OMT2拡張チェック (非和声音・拍節的不協和・比分布)。本体
  // (Factor) の判定が正で、こちらは近似 (詳細は omt2Check.ts)。
  const tones = useMemo(() => nonchordTones(score, tuning), [score, tuning]);
  const metrical = useMemo(() => metricalDissonances(score), [score]);
  const ratioSummary = useMemo(
    () => ratioDistribution(score, tuning),
    [score, tuning],
  );
  const toneCounts = useMemo(() => {
    const counts = new Map<NonchordKind, { ja: string; count: number }>();
    for (const tone of tones) {
      const entry = counts.get(tone.kind) ?? { ja: tone.kindJa, count: 0 };
      entry.count++;
      counts.set(tone.kind, entry);
    }
    return [...counts.entries()].map(
      ([kind, entry]) => `${entry.ja} ${kind} ${entry.count}件`,
    );
  }, [tones]);
  const best = analyses.reduce(
    (acc, a) => (a.meanDeviation < acc.meanDeviation ? a : acc),
    analyses[0] as (typeof analyses)[number],
  );
  const sevLabel = { error: "誤り", warning: "注意", info: "情報" } as const;
  const sevColor = {
    error: "text-[var(--color-error)]",
    warning: "text-[var(--color-accent)]",
    info: "text-[var(--color-success)]",
  } as const;
  return (
    <div className="rounded-xl border border-[var(--color-border)] bg-[var(--color-bg-surface)] p-3">
      <h3 className="font-serif-jp font-bold">{harmonyVerdict(findings)}</h3>
      {parseErrors.length > 0 && (
        <ul className="pt-1 type-body text-[var(--color-error)]">
          {parseErrors.map((e, i) => (
            <li key={i}>記譜エラー: {e.message}</li>
          ))}
        </ul>
      )}
      {findings.length === 0 ? (
        <p className="pt-1 type-body text-[var(--color-text-secondary)]">指摘はありません。</p>
      ) : (
        <ul className="grid gap-1 pt-2 type-body">
          {findings.map((f, i) => (
            <li key={i} className="rounded-lg border border-[var(--color-border)] px-3 py-1.5">
              <span className={`font-bold ${sevColor[f.severity]}`}>
                {sevLabel[f.severity]}
              </span>{" "}
              第{f.bar}小節{f.beat > 0 ? ` ${f.beat + 1}拍目` : ""} [{f.kind}] {f.message}
            </li>
          ))}
        </ul>
      )}
      <h3 className="font-serif-jp pt-4 font-bold">OMT2拡張チェック（近似）</h3>
      <p className="type-supporting text-[var(--color-text-secondary)]">
        非和声音・拍節的不協和・比分布は本体（Factor）の
        music.notation.nonchord / metrical / ratio-distribution
        が正本で、判定が食い違う場合は本体が正です。エディタ側は近似で、
        非和声音の「どの和音の外か」は拍単位で推定した和音
        （本体はローマ数字解析の和音判定）、比は浮動小数点の調律表から
        分数へ復元して数えます。
      </p>

      <h4 className="font-serif-jp pt-3 font-bold">
        非和声音{tones.length > 0 ? `（${tones.length}件）` : ""}
      </h4>
      {tones.length === 0 ? (
        <p className="pt-1 type-body text-[var(--color-text-secondary)]">
          推定和音の外にある装飾音は見つかりませんでした。
        </p>
      ) : (
        <>
          <p className="pt-1 type-body text-[var(--color-text-secondary)]">
            {toneCounts.join("、")}
          </p>
          <ul className="grid max-h-72 gap-1 overflow-y-auto pt-2 type-body">
            {tones.map((tone, i) => (
              <li
                key={i}
                className="rounded-lg border border-[var(--color-border)] px-3 py-1.5"
              >
                {nonchordToneLabel(tone)}
              </li>
            ))}
          </ul>
        </>
      )}

      <h4 className="font-serif-jp pt-3 font-bold">拍節的不協和</h4>
      <p className="pt-1 type-body text-[var(--color-text-secondary)]">
        {metrical.layers.length === 0
          ? "等間隔4音以上の層はないため、判定対象がありません（変化に富むリズムは層とみなしません）。"
          : `推定した層: ${metrical.layers.map(metricalLayerLabel).join("、")}。等間隔4音以上の連なりだけを層とし、整数比の細分は協和として出しません。`}
      </p>
      {metrical.layers.length > 0 &&
        (metrical.findings.length === 0 ? (
          <p className="pt-1 type-body">拍節的不協和はありません。</p>
        ) : (
          <ul className="grid gap-1 pt-2 type-body">
            {metrical.findings.map((finding, i) => (
              <li
                key={i}
                className="rounded-lg border border-[var(--color-border)] px-3 py-1.5"
              >
                {metricalFindingLabel(finding)}
              </li>
            ))}
          </ul>
        ))}

      <h4 className="font-serif-jp pt-3 font-bold">比分布</h4>
      {ratioSummary.sonorities === 0 ? (
        <p className="pt-1 type-body text-[var(--color-text-secondary)]">
          同時音がないため、比のペアがありません。
        </p>
      ) : (
        <>
          <p className="pt-1 type-body text-[var(--color-text-secondary)]">
            調律表 {ratioSummary.tuning} で、同時音
            {ratioSummary.sonorities}か所の音級ペア比を長さで重み付け。
            比の種類は{ratioSummary.distinctRatios}種、全ペア量
            {ratioSummary.totalWeight.toFixed(1)}拍。
          </p>
          <div className="overflow-x-auto pt-2">
            <table className="w-full text-left type-body">
              <thead>
                <tr className="text-[var(--color-text-secondary)]">
                  <th className="py-1 pr-3">よく現れる比</th>
                  <th className="py-1 pr-3">重み（拍）</th>
                  <th className="py-1">割合</th>
                </tr>
              </thead>
              <tbody>
                {ratioSummary.top.map((component) => (
                  <tr key={component.ratio}>
                    <td className="py-1 pr-3 font-medium">
                      {component.ratio}
                    </td>
                    <td className="py-1 pr-3">
                      {component.weight.toFixed(1)}
                    </td>
                    <td className="py-1">
                      {(component.share * 100).toFixed(1)}%
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
          <p className="pt-1 type-body">
            コンマ摩擦（81/80）: {ratioSummary.commaFriction.toFixed(1)}拍
            {ratioSummary.totalWeight > 0
              ? `（全ペアの${((ratioSummary.commaFriction / ratioSummary.totalWeight) * 100).toFixed(1)}%）`
              : ""}
            {ratioSummary.otherWeight > 0 &&
            !ratioSummary.top.some((c) => c.ratio === "その他")
              ? `。分子・分母128を超える比（その他）: ${ratioSummary.otherWeight.toFixed(1)}拍`
              : ""}
          </p>
        </>
      )}

      <h3 className="font-serif-jp pt-4 font-bold">調律表の比較</h3>
      <p className="type-supporting text-[var(--color-text-secondary)]">
        同時音ごとにバスに対する音程の純正比からの偏差を測り、長さで重み付けした平均。
        現在の調律は {tuning}、主音 {pitchName(score.tonic)}。
      </p>
      <div className="overflow-x-auto pt-2">
        <table className="w-full text-left type-body">
          <thead>
            <tr className="text-[var(--color-text-secondary)]">
              <th className="py-1 pr-3">調律表</th>
              <th className="py-1 pr-3">平均偏差</th>
              <th className="py-1 pr-3">最大偏差</th>
              <th className="py-1 pr-3">完全な三和音</th>
              <th className="py-1">同時音</th>
            </tr>
          </thead>
          <tbody>
            {analyses.map((a) => (
              <tr
                key={a.name}
                className={a.name === best.name ? "font-bold text-[var(--color-success)]" : ""}
              >
                <td className="py-1 pr-3">
                  {a.name}
                  {a.name === tuning ? " (現在)" : ""}
                  {a.name === best.name ? " ★最小" : ""}
                </td>
                <td className="py-1 pr-3">{a.meanDeviation.toFixed(2)}¢</td>
                <td className="py-1 pr-3">{a.maxDeviation.toFixed(2)}¢</td>
                <td className="py-1 pr-3">
                  {a.exactTriads}/{a.triads}
                </td>
                <td className="py-1">{a.sonorities}</td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>
    </div>
  );
}

function ExportPanel({
  score,
  dsl,
  notes,
  variants,
  findings,
  tempo,
  tuning,
  addLog,
}: {
  score: Score;
  dsl: string;
  notes: string;
  variants: Variant[];
  findings: ReturnType<typeof harmonyCheck>;
  tempo: number;
  tuning: string;
  addLog: (line: string) => void;
}) {
  const [busy, setBusy] = useState("");
  const [error, setError] = useState("");
  const base = (score.title || "score").replace(/[\\/:*?"<>|]/g, "_");

  const run = async (kind: string, fn: () => Promise<void>) => {
    setBusy(kind);
    setError("");
    try {
      await fn();
      addLog(`出力: ${kind}`);
    } catch (e) {
      setError(`${kind} の生成に失敗しました: ${String(e)}`);
    } finally {
      setBusy("");
    }
  };

  const exportPdf = () =>
    run("楽譜PDF", async () => {
      const asciiTitle = /^[\x00-\x7F]*$/.test(score.title)
        ? score.title
        : "Score";
      const layout = layoutScore(score, { title: asciiTitle });
      download(layoutToPdf(layout), `${base}.pdf`);
    });

  const exportHtml = () =>
    run("HTML作曲ノート", async () => {
      const wav = await renderWav(score, tempo, tuning);
      const b64 = await blobToBase64(wav);
      const svg = layoutToSvg(layoutScore(score));
      const variantSections = variants
        .map((v) => {
          const parsed = parseDsl(v.dsl);
          const vSvg = parsed.score
            ? layoutToSvg(layoutScore(parsed.score))
            : "<p>解析エラー</p>";
          return `<section><h2>${escHtml(v.name)}</h2><p>${escHtml(v.note)}</p><div class="score">${vSvg}</div><details><summary>Factor DSL</summary><pre>${escHtml(v.dsl)}</pre></details></section>`;
        })
        .join("\n");
      const findingList = findings
        .map(
          (f) =>
            `<li>[${f.severity}] 第${f.bar}小節 ${escHtml(f.message)}</li>`,
        )
        .join("");
      const html = `<!DOCTYPE html>
<html lang="ja"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>${escHtml(score.title)} — 作曲ノート</title>
<style>
body{font-family:"Hiragino Mincho ProN","Yu Mincho",serif;background:#101623;color:#e8e4d8;max-width:900px;margin:0 auto;padding:24px;line-height:1.8}
.score{background:#f7f1e3;border-radius:12px;padding:12px;margin:16px 0}
pre{background:#0b0f1a;color:#c8e6c9;padding:12px;border-radius:8px;overflow:auto;font-size:12px}
audio{width:100%;margin:12px 0}
h1{font-size:28px}h2{margin-top:36px}
</style></head><body>
<h1>${escHtml(score.title)}</h1>
<p>♩=${tempo} / ${escHtml(tuning)} tuning (${tuning === "equal" ? "12平均律" : "純正律"}) / ${barCount(score)}小節</p>
${notes.split("\n").filter(Boolean).map((p) => `<p>${escHtml(p)}</p>`).join("\n")}
<div class="score">${svg}</div>
<audio controls src="data:audio/wav;base64,${b64}"></audio>
<h2>和声チェック</h2>
<p>${escHtml(harmonyVerdict(findings))}</p>
<ul>${findingList}</ul>
${variantSections}
<h2>Factor DSL (正本)</h2>
<pre>${escHtml(dsl)}</pre>
<details><summary>ABC記譜法</summary><pre>${escHtml(scoreToAbc(score))}</pre></details>
</body></html>`;
      download(new Blob([html], { type: "text/html" }), `${base}-notebook.html`);
    });

  return (
    <div className="rounded-xl border border-[var(--color-border)] bg-[var(--color-bg-surface)] p-3">
      <div className="flex flex-wrap gap-2">
        <button type="button" className={btnAccent} disabled={!!busy} onClick={exportPdf}>
          楽譜PDFをダウンロード
        </button>
        <button type="button" className={btnAccent} disabled={!!busy} onClick={exportHtml}>
          HTML作曲ノート (音声埋込)
        </button>
        <button
          type="button"
          className={btn}
          disabled={!!busy}
          onClick={() =>
            run("LilyPond", async () =>
              download(
                new Blob([scoreToLilypond(score)], { type: "text/plain" }),
                `${base}.ly`,
              ),
            )
          }
        >
          LilyPond (.ly)
        </button>
        <button
          type="button"
          className={btn}
          disabled={!!busy}
          onClick={() =>
            run("Factor DSL", async () =>
              download(new Blob([dsl], { type: "text/plain" }), `${base}.factor`),
            )
          }
        >
          Factor DSL (.factor)
        </button>
        <button
          type="button"
          className={btn}
          disabled={!!busy}
          onClick={() =>
            run("ABC記譜法", async () =>
              download(
                new Blob([scoreToAbc(score)], { type: "text/plain" }),
                `${base}.abc`,
              ),
            )
          }
        >
          ABC記譜法 (.abc)
        </button>
        <button
          type="button"
          className={btn}
          disabled={!!busy}
          onClick={() =>
            run("WAV", async () => {
              const wav = await renderWav(score, tempo, tuning);
              download(wav, `${base}.wav`);
            })
          }
        >
          音声WAV
        </button>
      </div>
      {busy && <p className="pt-2 type-body text-[var(--color-text-secondary)]">{busy} を生成中…</p>}
      {error && <p className="pt-2 type-body text-[var(--color-error)]">{error}</p>}
      <ul className="list-disc pt-3 pl-5 type-body leading-relaxed text-[var(--color-text-secondary)]">
        <li>
          PDFはこのエディタのベクタ描画で生成します。日本語題名はPDF内では
          英字表記に置き換わります (フォント埋込をしないため)。
        </li>
        <li>
          本格的な組版は LilyPond (.ly) を書き出して
          <span className="font-dsl"> lilypond {base}.ly </span>
          でPDF化してください。DSLが正本で、.ly はその射影です。
        </li>
        <li>
          HTMLは作曲ノート形式で、譜例SVGと純正律で合成したWAV音声
          (モノラル22.05kHz) を埋め込みます。案も一緒に収録されます。
        </li>
        <li>
          ABC記譜法 (.abc) は他のABCツールと交換できます。調律は
          <span className="font-dsl"> %%factor-tuning </span>
          コメントで保持され、このエディタへ読み戻すと復元されます。
        </li>
      </ul>
    </div>
  );
}

function SourceExportPanel({
  addLog,
}: {
  addLog: (line: string) => void;
}) {
  const [error, setError] = useState("");
  const totalKb = Math.round(SOURCE_TOTAL_BYTES / 1024);

  const downloadZip = () => {
    try {
      download(buildSourceZip(), "zuo-qu-edeita-source.zip");
      addLog(`出力: ソースコード一式 (${SOURCE_FILES.length}ファイル)`);
    } catch (e) {
      setError(`ソースコードの生成に失敗しました: ${String(e)}`);
    }
  };

  return (
    <div className="rounded-xl border border-[var(--color-border)] bg-[var(--color-bg-surface)] p-3">
      <h3 className="font-serif-jp font-bold">ソースコードを書き出す</h3>
      <p className="pt-1 type-body leading-relaxed text-[var(--color-text-secondary)]">
        この作曲エディタ自身の実装コード一式 (クライアント・サーバー・
        DBマイグレーション・設定・README・アイコン、全{SOURCE_FILES.length}
        ファイル、約{totalKb}KB) をZIPでダウンロードします。
        GitHubへ置く場合は展開してそのままコミットできます。
        保存済みプロジェクト等の個人データ、node_modules、ビルド成果物は
        含みません。初期曲「夜の窓辺」のDSLはコード内の初期データとして
        含まれます。
      </p>
      <div className="flex flex-wrap gap-2 pt-2">
        <button type="button" className={btnAccent} onClick={downloadZip}>
          ソースコード一式をZIPでダウンロード
        </button>
      </div>
      {error && <p className="pt-2 type-body text-[var(--color-error)]">{error}</p>}
      <details className="pt-3">
        <summary className="cursor-pointer type-body font-bold text-[var(--color-text-primary)]">
          収録ファイル一覧 ({SOURCE_FILES.length})
        </summary>
        <ul className="pt-2">
          {SOURCE_FILES.map((entry) => (
            <li
              key={entry.path}
              className="flex items-center gap-2 border-b border-[var(--color-border)] py-1 last:border-b-0"
            >
              <span className="font-dsl min-w-0 flex-1 truncate type-supporting text-[var(--color-text-primary)]">
                {entry.path}
              </span>
              <span className="type-supporting whitespace-nowrap text-[var(--color-text-secondary)]">
                {sourceFileSize(entry).toLocaleString()} B
              </span>
              <button
                type="button"
                className={btn}
                aria-label={`${entry.path} をダウンロード`}
                onClick={() => {
                  download(
                    new Blob([sourceFileBytes(entry) as BlobPart], {
                      type: "application/octet-stream",
                    }),
                    entry.path.split("/").pop() ?? entry.path,
                  );
                  addLog(`出力: ソースファイル ${entry.path}`);
                }}
              >
                個別
              </button>
            </li>
          ))}
        </ul>
      </details>
    </div>
  );
}

function HelpPanel({
  onApply,
  onSaveVariant,
}: {
  onApply: (dsl: string, name: string) => void;
  onSaveVariant: (dsl: string, name: string, note: string) => void;
}) {
  const rows: [string, string][] = [
    ["a4 q ,", "音名+音価。音価は w h q e s と付点 (h.)。省略すると前の音価を引き継ぐ"],
    ["bes4 / cis5 / ees5", "変化記号は is (♯) / es (♭)。オクターブは数字"],
    ["[ a2 , c3 , ] cmn-raw chord e ,", "和音"],
    ["barline ,", "小節線"],
    ["pp p piano mp mf f forte ff", "強弱"],
    ["a4 comma-up q , / d4 comma-down q ,", "シントニックコンマ (81/80) のずれ。綴りはそのままで鳴る比だけずらす。和音内でも可"],
    ["a4 q tie-start , a4 q tie-end ,", "タイ。再生では再発音せず伸びる"],
    ["slur-start / slur-end", "スラー"],
    ["cresc-start/end, dim-start/end", "クレッシェンド / ディミヌエンド"],
    ["pedal-start / pedal-end", "ペダル"],
    ["fermata, prall, turn", "フェルマータと装飾"],
    ["rest q , / spacer h. ,", "休符 / 見えない休符"],
    ["kick q , snare e , hihat-closed e ,", "打楽器。本名と短縮語 (bd / sd / hh) の両著述、emitは本名。ハイハット開閉は別楽器 (hihat-open / hihat-pedal)"],
    ["[ kick , crash , ] cmn-raw chord q ,", "同時打ち"],
    ["snare q drum-roll , / snare e flam , / snare q drag ,", "ロール (トレモロ) / フラム / ドラッグ"],
    ["snare 33 staff-position q ,", "譜面位置の上書き (C4=28)。省略時は楽器表の既定位置・既定符頭"],
    ["[ ... ] voice 1array percussion-staff", "打楽器段 (5線)。1線は percussion-1-staff"],
    ["c2 q timpani ,", "ティンパニは通常の音高+楽器指定"],
    ['"A" rehearsal-mark ,', "練習番号"],
    ["1/4 56 metronome ,", "テンポ指定"],
    ["[ ... ] voice 1array treble-staff", "声部と五線。bass-staff / piano-staff も"],
    ["f4 [ ... ] with-tonic", "主音の錨。純正律の比は主音から測る"],
    ["septimal-tuning [ ... ] with-tuning", "調律表 (septimal / triadic / fifth-chain / meantone / equal。equal は12平均律)"],
    [":: motive ( -- voice ) ... ;", "動機の定義。再利用できる"],
    ["motive -2 diatonic-transpose-voice", "音階移調。ほかに diatonic-invert-voice, voice-append, augment-voice"],
    ['f4 >>tonic "major" >>mode { 3 4 } >>time', "スコアの属性"],
  ];
  return (
    <div className="rounded-xl border border-[var(--color-border)] bg-[var(--color-bg-surface)] p-3">
      <h3 className="font-serif-jp font-bold">使い方</h3>
      <ol className="list-decimal pt-1 pl-5 type-body leading-relaxed">
        <li>フレーズ提案で案を聴き比べ、採用するか案として保存する。</li>
        <li>DSLかABC記譜法を手で直すか音符入力で足し、▶ Run (⌘/Ctrl+Enter) でその場で鳴らす。演奏中に直してもう一度 Run すれば新しい譜面で鳴り直す。記譜法はいつでも切り替えられ、編集は自動で相互変換・保存される。</li>
        <li>譜面の上の「楽譜／ピアノロール」で表示を切り替える。ピアノロールは横軸が拍・縦軸が音高で、声部ごとに色分けされ、打楽器は下部の楽器名レーンに出る。音符ブロックをタップするとその音が純正律で鳴り、背景をドラッグすると再生位置をスクラブできる (再生中はその位置から鳴り直し、停止中は次の Run がそこから始まる)。</li>
        <li>演奏パッドタブで8×8パッドを弾いて入力する。スケール配置 (右=音階の次、上=完全四度) が既定で、純正律格子 (右=五度3/2、上=長三度5/4)、半音階配置、ドラム配置 (楽器表56件の全面配置) に切り替えられる。ステップ入力は音価を選んで弾き、指を離すと声部の末尾へ入る。リアルタイム録音はカウントイン後に弾き、停止時にクオンタイズして入る。</li>
        <li>展開支援で動機の次の一手を順位付きで比べ、末尾に追加していく。</li>
        <li>チェックで和声・非和声音・拍節的不協和・比分布と調律表を確認し、出力からPDF / HTML / LilyPond を書き出す。OMT2拡張チェックは近似で、本体（Factor）の判定が正。</li>
      </ol>
      <p className="pt-2 type-body text-[var(--color-text-secondary)]">
        Sonic Pi (sonic-pi.net/code.html) から取り入れたのは体験だけです:
        Run/Stop/Loop の即時実行、実行ログ、素材のワンタップ挿入、
        チュートリアルと例の同居、決定的な生成。正本は Factor DSL と
        純正律・楽譜出力で、Sonic Pi の言語や音源は使っていません。
      </p>
      <h3 className="font-serif-jp pt-4 font-bold">例 (作曲ノートから)</h3>
      <div className="grid gap-2 pt-2">
        {EXAMPLES.map((ex) => (
          <div
            key={ex.name}
            className="flex flex-wrap items-center gap-2 rounded-lg border border-[var(--color-border)] px-3 py-2"
          >
            <span className="font-bold">{ex.name}</span>
            <span className="type-body text-[var(--color-text-secondary)]">{ex.note}</span>
            <span className="ml-auto flex gap-1">
              <button type="button" className={btn} onClick={() => onApply(ex.dsl, ex.name)}>
                エディタへ
              </button>
              <button
                type="button"
                className={btn}
                onClick={() => onSaveVariant(ex.dsl, ex.name, ex.note)}
              >
                案として保存
              </button>
            </span>
          </div>
        ))}
      </div>
      <h3 className="font-serif-jp pt-4 font-bold">DSL早見表</h3>
      <div className="overflow-x-auto pt-2">
        <table className="w-full text-left type-body">
          <tbody>
            {rows.map(([code, desc]) => (
              <tr key={code} className="border-b border-[var(--color-border)]">
                <td className="font-dsl py-1.5 pr-3 whitespace-nowrap">{code}</td>
                <td className="py-1.5">{desc}</td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>
      <h3 className="font-serif-jp pt-4 font-bold">ABC記譜法 早見表</h3>
      <p className="pt-1 type-body text-[var(--color-text-secondary)]">
        「新規 (ABC)」でテンプレートから始められます。既存の .abc ファイルは
        ABC表示の「ABCファイルを開く」から読み込めます。正本はDSLで、
        ABCの編集はその場でDSLへ変換されます (解析できない間はDSLを保ちます)。
      </p>
      <div className="overflow-x-auto pt-2">
        <table className="w-full text-left type-body">
          <tbody>
            {(
              [
                ["X:1 / T:題名 / M:3/4 / L:1/4 / Q:1/4=56 / K:F", "ヘッダ。K: は K:Dmin, K:Bb, K:Ddor のような旋法も可"],
                ["A c c' C, C,,", "音名。大文字が中央のC付近、小文字で1オクターブ上、' と , で上下"],
                ["^F _B =B ^^F __B", "臨時記号。調号と小節内の効力 (同じ音は小節末まで) に従う"],
                ["A2 A/2 A3/2 A//", "音価は L: に対する倍率。L:1/4 なら A が四分音符"],
                ["[A,C,]2 / z / x / Z", "和音 / 休符 / 見えない休符 / 全小節休符"],
                ["| |: :| [1 [2 |]", "小節線・反復・括弧 (保持されるが再生では繰り返さない)"],
                ["(3ABA / (2:3:2AB / A>B / A<B", "連符と付点リズム"],
                ["A- A / (A B c)", "タイ / スラー"],
                ["!pp! !ped! !ped-end! . ~ H T", "強弱・ペダル・スタッカート・装飾"],
                ["V:1 clef=treble / [V:2] / %%score {1 2}", "複数声部。括弧 (1 2) は同一五線の2声部"],
                ["[K:G] [M:4/4] [L:1/8] [Q:1/4=60] [P:A]", "途中の転調・拍子・単位音価・テンポ・練習番号"],
                ["%%factor-tuning septimal", "調律表を保持するコメント (septimal / triadic / fifth-chain / meantone / equal。他ツールでは無視)"],
              ] as [string, string][]
            ).map(([code, desc]) => (
              <tr key={code} className="border-b border-[var(--color-border)]">
                <td className="font-dsl py-1.5 pr-3 whitespace-nowrap">{code}</td>
                <td className="py-1.5">{desc}</td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>
      <h3 className="font-serif-jp pt-4 font-bold">制限</h3>
      <ul className="list-disc pt-1 pl-5 type-body leading-relaxed text-[var(--color-text-secondary)]">
        <li>DSLは cmn 記法の部分集合です。外部ファイル読み込みや未対応の語はエラー表示します。</li>
        <li>ABC記譜法は ABC 2.1 の部分集合です。和音記号・装飾音・歌詞はDSLに対応物がないため警告を出して落とし、反復記号は保持しますが再生では繰り返しません。微分音と声部の重ね書き (&amp;) は未対応です。</li>
        <li>再生音は合成音 (ピアノ風) で、ペダルの共鳴や装飾音は簡略化しています。</li>
        <li>PDFは自前描画です。本格組版は LilyPond (.ly) 出力をお使いください。</li>
      </ul>
    </div>
  );
}
