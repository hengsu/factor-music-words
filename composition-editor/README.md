# 作曲エディタ (zuo-qu-edeita)

フレーズ提案・手入力・展開支援・視聴・楽譜PDF/HTML出力を備えた作曲エディタ。
Muse の Web アーティファクト (Space) として動作する TypeScript アプリです。
正本は Factor DSL (cmn 記法の部分集合) で、ABC 記譜法でも作成・修正できます。
純正律 (septimal / triadic / fifth-chain / meantone) で再生し、和声チェックと
動機展開候補の提示を行います。初期データとしてピアノ小品「夜の窓辺」
(28小節) を読み込めます。

## 構成

- `client/` — React クライアント
  - `client/src/App.tsx` — 画面全体 (提案・展開・案比較・チェック・出力・ヘルプ)
  - `client/src/music.ts` — Factor DSL パーサ、調律表、フレーズ生成、展開、和声チェック、LilyPond 出力
  - `client/src/abc.ts` — ABC 記譜法 (2.1 の部分集合) の読み書きと DSL との相互変換
  - `client/src/notation.ts` — 譜面レイアウト、SVG / PDF 描画
  - `client/src/audio.ts` — 純正律の合成音再生と WAV レンダリング
  - `client/src/sourceExport.ts` / `client/src/sourceArchive.ts` — ソースコード書き出し
    (`sourceArchive.ts` は生成物。下記参照)
- `server/` — サーバーアクション (`server/src/actions.ts`) と Drizzle スキーマ
  (`server/src/schema.ts`)。プロジェクト (題名・DSL・案・設定・ノート) を保存します
- `drizzle/` — DB マイグレーション SQL
- `space.json` — Muse Space のメタデータ
- `DATA-PLAN.md` — 設計・出典の記録
- `tools/generate-source-archive.mjs` — ソース書き出し用アーカイブの再生成スクリプト

## ソースコード書き出しについて

出力タブの「ソースコードを書き出す」から、このアプリの実装コード一式を
ZIP でダウンロードできます。同じ内容は公開アクション `exportSource` でも
取得できます (ファイル名と、テキストまたは base64 の内容の一覧を返します)。収録するのは上記のソース・設定・マイグレーション・
README・アイコンで、保存済みプロジェクト等の個人データ (`app.db`)、
`node_modules`、ビルド成果物は含みません。初期曲「夜の窓辺」の DSL は
コード内の初期データ (`client/src/nightPiece.ts`、`server/src/nightPiece.ts`)
として含まれます。

`client/src/sourceArchive.ts` は全収録ファイルの内容を埋め込んだ生成物です。
ソースを変更したら次で再生成してください。

```sh
bun tools/generate-source-archive.mjs   # node でも可
```

## 開発・再現について

このコードは Muse の Web アーティファクト基盤 (`@hatch/space-sdk`) の上で
動く前提です。`package.json` の `@hatch/space-sdk` は基盤側のローカル配布物
(`file:/opt/hatch/...`) を指しているため、Muse の外でそのまま
`bun install` しても解決できません。Muse 上で Space として開くか、
SDK 部分を差し替えてください。その他の依存は React / TanStack Query /
Drizzle / Zod / Tailwind CSS です。

## ライセンス

未設定です。

Note: icon.webp is stored base64-encoded as icon.webp.b64 in this repository copy (decode with base64 -d).
