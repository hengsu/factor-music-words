import { integer, sqliteTable, text } from "drizzle-orm/sqlite-core";

// One composition project: the Factor DSL text is canonical; variants are
// saved candidate scores (JSON list of {id,name,note,dsl}), settings holds
// editor preferences (tempo override, tuning, loop) as JSON.
export const projects = sqliteTable("projects", {
  id: integer("id").primaryKey({ autoIncrement: true }),
  title: text("title").notNull(),
  dsl: text("dsl").notNull(),
  variants: text("variants").notNull().default("[]"),
  settings: text("settings").notNull().default("{}"),
  notes: text("notes").notNull().default(""),
  createdAt: integer("created_at", { mode: "timestamp_ms" })
    .notNull()
    .$defaultFn(() => new Date()),
  updatedAt: integer("updated_at", { mode: "timestamp_ms" })
    .notNull()
    .$defaultFn(() => new Date()),
});
