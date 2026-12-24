import {
defineAction,
z,
type ActionsModule,
} from "@hatch/space-sdk";
import { desc, eq } from "drizzle-orm";
import * as schema from "./schema";
import { NIGHT_PIECE_DSL } from "./nightPiece";
// ソースコード書き出し (ZIP ダウンロード) と同じ埋め込みアーカイブを正本として共有する。
// 保存済みプロジェクト等の個人データは含まれていない。
import { SOURCE_FILES } from "../../client/src/sourceArchive";

const variantSchema = z.object({
  id: z.string().max(64),
  name: z.string().max(200),
  note: z.string().max(2000),
  dsl: z.string().max(200_000),
});

const settingsSchema = z.object({
  tempo: z.number().min(20).max(240).optional(),
  tuning: z.string().max(32).optional(),
  loop: z.boolean().optional(),
  volume: z.number().min(0).max(1).optional(),
  notation: z.string().max(16).optional(),
  // 楽譜表示の切替 (楽譜 / ピアノロール)
  scoreView: z.enum(["score", "piano-roll"]).optional(),
  // 演奏パッドの状態 (遅延補正値は端末依存のため保存しない)
  pushLayout: z.enum(["scale", "lattice", "chromatic", "drums"]).optional(),
  pushMode: z.enum(["step", "realtime"]).optional(),
  pushDuration: z.enum(["w", "h", "q", "e", "s"]).optional(),
  pushDotted: z.boolean().optional(),
  pushVoice: z.string().max(16).optional(),
  pushOctave: z.number().int().min(-3).max(3).optional(),
  pushDynamic: z.enum(["pp", "p", "mp", "mf", "f", "ff"]).optional(),
  pushQuantize: z.enum(["q", "e", "s"]).optional(),
  pushRecord: z.boolean().optional(),
});

const projectSchema = z.object({
  id: z.number(),
  title: z.string(),
  dsl: z.string(),
  variants: z.array(variantSchema),
  settings: settingsSchema,
  notes: z.string(),
  updated_at: z.string(),
});

type ProjectRow = typeof schema.projects.$inferSelect;

function toProject(row: ProjectRow): z.infer<typeof projectSchema> {
  let variants: z.infer<typeof variantSchema>[] = [];
  let settings: z.infer<typeof settingsSchema> = {};
  try {
    variants = z.array(variantSchema).parse(JSON.parse(row.variants));
  } catch {
    variants = [];
  }
  try {
    settings = settingsSchema.parse(JSON.parse(row.settings));
  } catch {
    settings = {};
  }
  return {
    id: row.id,
    title: row.title,
    dsl: row.dsl,
    variants,
    settings,
    notes: row.notes,
    updated_at: row.updatedAt.toISOString(),
  };
}

const NIGHT_NOTES = [
  "ピアノ小品、静かな夜。全28小節。形式は A（8小節、ヘ長調）— B（8小節、ニ短調）— A'（8小節、変奏された再現）— 結尾（4小節）。3/4拍子、四分音符=56、pp基調。",
  "調律はヘ長調の主音に錨を置く septimal 表を採用（平均偏差1.41セント、triadic 1.48）。差は第14小節のロ自然音のみ。",
  "正本: factor-music-words/examples/night-piece.factor と作曲ノート night-piece-notebook.md。",
].join("\n");

export const Actions = {
  listProjects: defineAction({
    description: "Lists composition projects, most recently edited first.",
    request: z.object({}),
    response: z.object({
      projects: z.array(
        z.object({
          id: z.number(),
          title: z.string(),
          updated_at: z.string(),
        }),
      ),
    }),
    async handler(ctx) {
      const db = ctx.db<typeof schema>();
      const rows = await db
        .select()
        .from(schema.projects)
        .orderBy(desc(schema.projects.updatedAt));
      return {
        projects: rows.map((r) => ({
          id: r.id,
          title: r.title,
          updated_at: r.updatedAt.toISOString(),
        })),
      };
    },
  }),

  getProject: defineAction({
    description: "Returns one composition project with its DSL, variants and notes.",
    request: z.object({ id: z.number().int().positive() }),
    response: z.object({ project: projectSchema.nullable() }),
    async handler(ctx, args) {
      const db = ctx.db<typeof schema>();
      const rows = await db
        .select()
        .from(schema.projects)
        .where(eq(schema.projects.id, args.id))
        .limit(1);
      const row = rows[0];
      return { project: row ? toProject(row) : null };
    },
  }),

  createProject: defineAction({
    description: "Creates a new composition project from a title and Factor DSL text.",
    request: z.object({
      title: z.string().trim().min(1).max(200),
      dsl: z.string().max(200_000),
      notes: z.string().max(50_000).default(""),
    }),
    response: z.object({ project: projectSchema }),
    async handler(ctx, args) {
      const db = ctx.db<typeof schema>();
      const [row] = await db
        .insert(schema.projects)
        .values({ title: args.title, dsl: args.dsl, notes: args.notes })
        .returning();
      if (!row) throw new Error("プロジェクトを作成できませんでした");
      ctx.invalidateQueries();
      return { project: toProject(row) };
    },
  }),

  saveProject: defineAction({
    description: "Saves the editor state (title, DSL, variants, settings, notes) of a project.",
    request: z.object({
      id: z.number().int().positive(),
      title: z.string().trim().min(1).max(200),
      dsl: z.string().max(200_000),
      variants: z.array(variantSchema).max(200),
      settings: settingsSchema,
      notes: z.string().max(50_000),
    }),
    response: z.object({ ok: z.literal(true), updated_at: z.string() }),
    async handler(ctx, args): Promise<{ ok: true; updated_at: string }> {
      const db = ctx.db<typeof schema>();
      const now = new Date();
      await db
        .update(schema.projects)
        .set({
          title: args.title,
          dsl: args.dsl,
          variants: JSON.stringify(args.variants),
          settings: JSON.stringify(args.settings),
          notes: args.notes,
          updatedAt: now,
        })
        .where(eq(schema.projects.id, args.id));
      ctx.invalidateQueries();
      return { ok: true, updated_at: now.toISOString() };
    },
  }),

  deleteProject: defineAction({
    description: "Deletes a composition project permanently.",
    request: z.object({ id: z.number().int().positive() }),
    response: z.object({ ok: z.literal(true) }),
    async handler(ctx, args): Promise<{ ok: true }> {
      const db = ctx.db<typeof schema>();
      await db
        .delete(schema.projects)
        .where(eq(schema.projects.id, args.id));
      ctx.invalidateQueries();
      return { ok: true };
    },
  }),

  seedNightPiece: defineAction({
    description:
      "Inserts the finished piano piece 夜の窓辺 (28 bars, septimal tuning) as a project if it is not present yet.",
    request: z.object({}),
    response: z.object({ id: z.number(), created: z.boolean() }),
    async handler(ctx) {
      const db = ctx.db<typeof schema>();
      const rows = await db.select().from(schema.projects);
      const existing = rows.find((r) => r.title === "夜の窓辺");
      if (existing) return { id: existing.id, created: false };
      const [row] = await db
        .insert(schema.projects)
        .values({
          title: "夜の窓辺",
          dsl: NIGHT_PIECE_DSL,
          notes: NIGHT_NOTES,
          settings: JSON.stringify({ tempo: 56, tuning: "septimal", loop: false, volume: 0.8 }),
        })
        .returning();
      if (!row) throw new Error("初期データを読み込めませんでした");
      ctx.invalidateQueries();
      return { id: row.id, created: true };
    },
  }),

  exportSource: defineAction({
    description:
      "Returns the full source code export (44 files, no personal data) as a list of file paths with text or base64 contents, identical to the source ZIP download.",
    request: z.object({}),
    response: z.object({
      file_count: z.number(),
      files: z.array(
        z.object({
          path: z.string(),
          text: z.string().optional(),
          base64: z.string().optional(),
        }),
      ),
    }),
    async handler() {
      return {
        file_count: SOURCE_FILES.length,
        files: SOURCE_FILES.map((entry) =>
          entry.text !== undefined
            ? { path: entry.path, text: entry.text }
            : { path: entry.path, base64: entry.base64 ?? "" },
        ),
      };
    },
  }),
} satisfies ActionsModule;
