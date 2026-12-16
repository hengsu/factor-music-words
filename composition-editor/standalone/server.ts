// Standalone server for the composition editor: Bun.serve + bun:sqlite.
// Implements the same action surface as server/src/actions.ts (Space) over
// POST /actions with body {action, args}, and serves the built client.
// No @hatch/space-sdk, no drizzle: plain SQL against the same projects table.
import { Database } from "bun:sqlite";
import { mkdirSync } from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { NIGHT_PIECE_DSL } from "../server/src/nightPiece";
import { SOURCE_FILES } from "../client/src/sourceArchive";

const here = path.dirname(fileURLToPath(import.meta.url));
const port = Number(process.env.PORT ?? 3000);
const dataFile =
  process.env.DATA_FILE ?? path.join(here, "data", "composition-editor.db");
mkdirSync(path.dirname(dataFile), { recursive: true });

const db = new Database(dataFile, { create: true });
db.exec(`
CREATE TABLE IF NOT EXISTS projects (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  title TEXT NOT NULL,
  dsl TEXT NOT NULL,
  variants TEXT NOT NULL DEFAULT '[]',
  settings TEXT NOT NULL DEFAULT '{}',
  notes TEXT NOT NULL DEFAULT '',
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL
);
`);

interface ProjectRow {
  id: number;
  title: string;
  dsl: string;
  variants: string;
  settings: string;
  notes: string;
  created_at: number;
  updated_at: number;
}

function toProject(row: ProjectRow) {
  let variants: unknown = [];
  let settings: unknown = {};
  try {
    variants = JSON.parse(row.variants);
  } catch {}
  try {
    settings = JSON.parse(row.settings);
  } catch {}
  return {
    id: row.id,
    title: row.title,
    dsl: row.dsl,
    variants: Array.isArray(variants) ? variants : [],
    settings:
      settings && typeof settings === "object" ? settings : {},
    notes: row.notes,
    updated_at: new Date(row.updated_at).toISOString(),
  };
}

function str(v: unknown, max: number, name: string): string {
  if (typeof v !== "string" || v.length > max)
    throw new Error(`${name} が不正です`);
  return v;
}
function title(v: unknown): string {
  const t = str(v, 200, "title").trim();
  if (!t) throw new Error("title が空です");
  return t;
}
function posId(v: unknown): number {
  if (typeof v !== "number" || !Number.isInteger(v) || v <= 0)
    throw new Error("id が不正です");
  return v;
}

const NIGHT_NOTES = [
  "ピアノ小品、静かな夜。全28小節。形式は A（8小節、ヘ長調）— B（8小節、ニ短調）— A'（8小節、変奏された再現）— 結尾（4小節）。3/4拍子、四分音符=56、pp基調。",
  "調律はヘ長調の主音に錨を置く septimal 表を採用（平均偏差1.41セント、triadic 1.48）。差は第14小節のロ自然音のみ。",
  "正本: factor-music-words/examples/night-piece.factor と作曲ノート night-piece-notebook.md。",
].join("\n");

function insertProject(
  t: string,
  dsl: string,
  notes: string,
  settings = "{}",
): ProjectRow {
  const now = Date.now();
  const row = db
    .query(
      `INSERT INTO projects (title, dsl, notes, settings, created_at, updated_at)
       VALUES (?, ?, ?, ?, ?, ?) RETURNING *`,
    )
    .get(t, dsl, notes, settings, now, now) as ProjectRow | null;
  if (!row) throw new Error("プロジェクトを作成できませんでした");
  return row;
}

const actions: Record<string, (args: Record<string, unknown>) => unknown> = {
  listProjects() {
    const rows = db
      .query("SELECT * FROM projects ORDER BY updated_at DESC")
      .all() as ProjectRow[];
    return {
      projects: rows.map((r) => ({
        id: r.id,
        title: r.title,
        updated_at: new Date(r.updated_at).toISOString(),
      })),
    };
  },
  getProject(args) {
    const row = db
      .query("SELECT * FROM projects WHERE id = ?")
      .get(posId(args.id)) as ProjectRow | null;
    return { project: row ? toProject(row) : null };
  },
  createProject(args) {
    const row = insertProject(
      title(args.title),
      str(args.dsl, 200_000, "dsl"),
      args.notes === undefined ? "" : str(args.notes, 50_000, "notes"),
    );
    return { project: toProject(row) };
  },
  saveProject(args) {
    const id = posId(args.id);
    const variants = args.variants;
    if (!Array.isArray(variants) || variants.length > 200)
      throw new Error("variants が不正です");
    for (const v of variants) {
      if (!v || typeof v !== "object") throw new Error("variants が不正です");
      const o = v as Record<string, unknown>;
      str(o.id, 64, "variant.id");
      str(o.name, 200, "variant.name");
      str(o.note, 2000, "variant.note");
      str(o.dsl, 200_000, "variant.dsl");
    }
    const settings = args.settings;
    if (!settings || typeof settings !== "object" || Array.isArray(settings))
      throw new Error("settings が不正です");
    const now = Date.now();
    db.query(
      `UPDATE projects SET title = ?, dsl = ?, variants = ?, settings = ?,
       notes = ?, updated_at = ? WHERE id = ?`,
    ).run(
      title(args.title),
      str(args.dsl, 200_000, "dsl"),
      JSON.stringify(variants),
      JSON.stringify(settings),
      str(args.notes, 50_000, "notes"),
      now,
      id,
    );
    return { ok: true, updated_at: new Date(now).toISOString() };
  },
  deleteProject(args) {
    db.query("DELETE FROM projects WHERE id = ?").run(posId(args.id));
    return { ok: true };
  },
  seedNightPiece() {
    const rows = db.query("SELECT * FROM projects").all() as ProjectRow[];
    const existing = rows.find((r) => r.title === "夜の窓辺");
    if (existing) return { id: existing.id, created: false };
    const row = insertProject(
      "夜の窓辺",
      NIGHT_PIECE_DSL,
      NIGHT_NOTES,
      JSON.stringify({ tempo: 56, tuning: "septimal", loop: false, volume: 0.8 }),
    );
    return { id: row.id, created: true };
  },
  exportSource() {
    return {
      file_count: SOURCE_FILES.length,
      files: SOURCE_FILES.map((entry) =>
        entry.text !== undefined
          ? { path: entry.path, text: entry.text }
          : { path: entry.path, base64: entry.base64 ?? "" },
      ),
    };
  },
};

const dist = path.join(here, "dist");

const server = Bun.serve({
  port,
  async fetch(req) {
    const url = new URL(req.url);
    if (url.pathname === "/actions" && req.method === "POST") {
      try {
        const body = (await req.json()) as {
          action?: string;
          args?: Record<string, unknown>;
        };
        const fn = body.action ? actions[body.action] : undefined;
        if (!fn)
          return Response.json(
            { error: `unknown action: ${body.action}` },
            { status: 404 },
          );
        return Response.json(fn(body.args ?? {}));
      } catch (e) {
        return Response.json(
          { error: e instanceof Error ? e.message : String(e) },
          { status: 400 },
        );
      }
    }
    const rel = url.pathname === "/" ? "index.html" : url.pathname.slice(1);
    const file = Bun.file(path.join(dist, rel));
    if (await file.exists()) return new Response(file);
    // SPA fallback
    return new Response(Bun.file(path.join(dist, "index.html")));
  },
});

console.log(
  `composition editor (standalone) http://localhost:${server.port} data=${dataFile}`,
);
