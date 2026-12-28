// client/src/sourceArchive.ts を再生成する。
//
// 出力タブの「ソースコードを書き出す」は、ビルド時点の実装コード一式を
// クライアントに埋め込んで ZIP でダウンロードさせる。その埋め込みデータが
// sourceArchive.ts で、このスクリプトが収録ファイルを読んで生成する。
// sourceArchive.ts 自身の内容も収録するため、生成物は自分のテキストを
// HEAD + JSON + TAIL_TEMPLATE から再構成できる形 (クワイン) になっている。
//
// 収録するのは実装コード・設定・マイグレーション・README・アイコンのみ。
// 保存済みプロジェクト等の個人データ (app.db)、node_modules、ビルド成果物、
// 監査出力は含めない。
//
// 使い方: bun tools/generate-source-archive.mjs   (node でも可)

import { readFileSync, writeFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

const root = join(dirname(fileURLToPath(import.meta.url)), "..");

const SELF_PATH = "client/src/sourceArchive.ts";

const FILE_PATHS = [
  "AGENTS.md",
  "DATA-PLAN.md",
  "PERCUSSION-DESIGN.md",
  "PUSH-TAB-DESIGN.md",
  "README.md",
  "bun.lock",
  "bunfig.toml",
  "client/build.mjs",
  "client/index.html",
  "client/src/App.tsx",
  "client/src/abc.ts",
  "client/src/api.ts",
  "client/src/audio.ts",
  "client/src/globals.d.ts",
  "client/src/main.tsx",
  "client/src/music.ts",
  "client/src/generated/musicData.ts",
  "client/src/nightPiece.ts",
  "client/src/notation.ts",
  "client/src/omt2Check.ts",
  "client/src/omt2Check.test.ts",
  "client/src/percussion.test.ts",
  "client/src/pianoRoll.ts",
  "client/src/pianoRoll.test.ts",
  "client/src/pianoRollPanel.tsx",
  "client/src/push.ts",
  "client/src/push.test.ts",
  "client/src/pushPanel.tsx",
  "client/src/sourceExport.ts",
  "client/src/theme.css",
  "client/src/tuning.test.ts",
  "client/tsconfig.json",
  "drizzle/0001_initial.sql",
  "drizzle/0002_projects_table.sql",
  "drizzle/meta/_journal.json",
  "icon.webp",
  "package.json",
  "server/src/actions.ts",
  "server/src/nightPiece.ts",
  "server/src/schema.ts",
  "server/tsconfig.json",
  "space.json",
  "tools/generate-source-archive.mjs",
  "tsconfig.base.json",
];

const HEAD = `// このファイルは生成物です。tools/generate-source-archive.mjs で再生成してください。
// 出力タブの「ソースコードを書き出す」が使う、実装コード一式の埋め込みです。
// 保存済みプロジェクト等の個人データは含みません。
export type SourceFileEntry = {
  path: string;
  text?: string;
  base64?: string;
};

const FILES: SourceFileEntry[] = `;

const TAIL_TEMPLATE = `;

const SELF_PATH = "client/src/sourceArchive.ts";
const HEAD = @@HEAD@@;
const TAIL_TEMPLATE = @@TAIL@@;

function selfSource(): string {
  const headToken = "@@" + "HEAD" + "@@";
  const tailToken = "@@" + "TAIL" + "@@";
  return (
    HEAD +
    JSON.stringify(FILES, null, 2) +
    TAIL_TEMPLATE.split(headToken)
      .join(JSON.stringify(HEAD))
      .split(tailToken)
      .join(JSON.stringify(TAIL_TEMPLATE))
  );
}

export const SOURCE_FILES: SourceFileEntry[] = [
  ...FILES,
  { path: SELF_PATH, text: selfSource() },
].sort((a, b) => (a.path < b.path ? -1 : a.path > b.path ? 1 : 0));
`;

function readEntry(path) {
  const bytes = readFileSync(join(root, path));
  const text = bytes.toString("utf8");
  // UTF-8 として往復できるものだけ text で持ち、それ以外 (icon.webp 等) は base64。
  if (Buffer.from(text, "utf8").equals(bytes)) {
    return { path, text };
  }
  return { path, base64: bytes.toString("base64") };
}

const files = FILE_PATHS.map(readEntry).sort((a, b) =>
  a.path < b.path ? -1 : a.path > b.path ? 1 : 0,
);

const tail = TAIL_TEMPLATE.split("@@HEAD@@")
  .join(JSON.stringify(HEAD))
  .split("@@TAIL@@")
  .join(JSON.stringify(TAIL_TEMPLATE));

const output = HEAD + JSON.stringify(files, null, 2) + tail;
writeFileSync(join(root, SELF_PATH), output, "utf8");

let total = 0;
for (const f of files) {
  const size = f.text
    ? Buffer.byteLength(f.text, "utf8")
    : Buffer.from(f.base64, "base64").length;
  total += size;
  console.log(`${String(size).padStart(8)}  ${f.path}`);
}
console.log(
  `${String(Buffer.byteLength(output, "utf8")).padStart(8)}  ${SELF_PATH} (生成物自身)`,
);
console.log(
  `収録 ${files.length + 1} ファイル、合計 ${total + Buffer.byteLength(output, "utf8")} バイト`,
);
