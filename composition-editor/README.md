# 作曲エディタ (zuo-qu-edeita)

フレーズ提案・演奏パッド入力・手入力・展開支援・視聴・楽譜PDF/HTML出力を備えた作曲エディタ。
打楽器記譜にも対応します (下記「打楽器」)。
譜面表示は楽譜とピアノロール (横軸=拍・縦軸=音高、声部ごとに色分け、
打楽器は下部の楽器名レーン、音符タップで試聴、背景ドラッグで再生位置
スクラブ) を切り替えられます。
Muse の Web アーティファクト (Space) として動作する TypeScript アプリです。
正本は Factor DSL (cmn 記法の部分集合) で、ABC 記譜法でも作成・修正できます。
調律表 (septimal / triadic / fifth-chain / meantone の純正律と、
12平均律 equal) で再生し、和声チェックと
動機展開候補の提示を行います。チェック欄にはOMT2拡張の成果として
非和声音の分類 (経過音・刺繍音・倚音・掛留音など、音と位置つき)・
拍節的不協和 (grouping/displacement、等間隔4音以上の層だけが対象)・
比分布の要約 (よく現れる比とコンマ摩擦 81/80 の量) も表示します。
これらは本体 (Factor) の判定が正本で、エディタ側は近似です
(和音は拍単位で推定し、比は浮動小数点の調律表から分数へ復元)。トランスポート帯の下段にはステータスバーを
常時表示し、現在の調 (主音・調号)・調律表・音域・小節数・検証状態
(検証OK／エラー件数) が編集・プロジェクト切替・調律変更に追随します。
初期データとしてピアノ小品「夜の窓辺」
(28小節) を読み込めます。

## 構成

- `client/` — React クライアント
  - `client/src/App.tsx` — 画面全体 (提案・演奏パッド・展開・案比較・チェック・出力・ヘルプ)
  - `client/src/push.ts` — 演奏パッドの純粋ロジック (8×8配置・声部末尾追記・
    小節またぎタイ分割・クオンタイズ)。React/DOM/WebAudio非依存
  - `client/src/pushPanel.tsx` — 演奏パッドタブUI (支援パネル2番目)
  - `client/src/push.test.ts` — 純粋関数とDSL往復不変条件のテスト (`bun test`)
  - `client/src/percussion.test.ts` — 打楽器のDSL/ABC往復・配置・再生展開のテスト (`bun test`)
  - `client/src/pianoRoll.ts` — ピアノロールの純粋ロジック (自動音域・小節グリッド・
    声部色分け・打楽器レーン・スクラブ吸着)。React/DOM/WebAudio非依存
  - `client/src/pianoRollPanel.tsx` — ピアノロール表示UI (プレイヘッド・
    鳴っている音の強調・音符タップ試聴・背景ドラッグのスクラブ)
  - `client/src/pianoRoll.test.ts` — ピアノロール配置とスクラブのテスト (`bun test`)
  - `client/src/omt2Check.ts` — OMT2拡張チェックの純粋ロジック (非和声音分類・
    拍節的不協和・比分布)。React/DOM/WebAudio非依存
  - `client/src/omt2Check.test.ts` — 分類・層推定・比分布のテスト (`bun test`)
  - `client/src/tuning.test.ts` — 調律表 (12平均律 equal 含む) のテスト (`bun test`)
  - `client/src/music.ts` — Factor DSL パーサ、調律表、フレーズ生成、展開、和声チェック、LilyPond 出力
  - `client/src/abc.ts` — ABC 記譜法 (2.1 の部分集合) の読み書きと DSL との相互変換
  - `client/src/notation.ts` — 譜面レイアウト、SVG / PDF 描画
  - `client/src/audio.ts` — 純正律の物理モデル (Karplus-Strong 弦) 再生と WAV レンダリング。依存なしで周波数は正確な比のまま、ペダル中は弦が鳴り続け、離すとダンパーで減衰する
  - `client/src/sourceExport.ts` / `client/src/sourceArchive.ts` — ソースコード書き出し
    (`sourceArchive.ts` は生成物。下記参照)
- `server/` — サーバーアクション (`server/src/actions.ts`) と Drizzle スキーマ
  (`server/src/schema.ts`)。プロジェクト (題名・DSL・案・設定・ノート) を保存します
- `drizzle/` — DB マイグレーション SQL
- `space.json` — Muse Space のメタデータ
- `DATA-PLAN.md` — 設計・出典の記録
- `PUSH-TAB-DESIGN.md` — 演奏パッドタブの設計文書 (決定事項と確定15項目)
- `PERCUSSION-DESIGN.md` — 打楽器記譜の設計文書 (本体と共通)
- `tools/generate-source-archive.mjs` — ソース書き出し用アーカイブの再生成スクリプト

## ソースコード書き出しについて

出力タブの「ソースコードを書き出す」から、このアプリの実装コード一式を
ZIP でダウンロードできます。同じ内容は公開アクション `exportSource` でも
取得できます (ファイル名と、テキストまたは base64 の内容の一覧を返します)。収録するのは上記のソース・設定・マイグレーション・
README・設計文書・アイコンで、保存済みプロジェクト等の個人データ (`app.db`)、
`node_modules`、ビルド成果物は含みません。初期曲「夜の窓辺」の DSL は
コード内の初期データ (`client/src/nightPiece.ts`、`server/src/nightPiece.ts`)
として含まれます。

`client/src/sourceArchive.ts` は全収録ファイルの内容を埋め込んだ生成物です。
ソースを変更したら次で再生成してください。

```sh
bun tools/generate-source-archive.mjs   # node でも可
```

## 本体 (Factor) との同期

調律表・純正音程表・正確な和音パターン・展開の罰点係数・和声
finding の種別と重大度・音価・綴り定数・打楽器の楽器表は、Factor 本体
(`music/notation/` の各語彙) が正本です。`client/src/music.ts` は
手写しせず、本体から生成した `client/src/generated/musicData.ts`
を読みます。

```sh
python3 tools/sync-space-data.py           # リポジトリルートで再生成
python3 tools/sync-space-data.py --check   # ドリフトがあれば失敗
```

生成は Factor を実際に実行して定数をダンプするので、本体側の
定数を変えたら再生成し、`client/src/sourceArchive.ts` も
再生成してください (`run-tests.sh` がドリフトを検出します)。
同期対象はデータのみで、パーサ・和声チェック・展開の手口などの
アルゴリズムは移植版のままです。既定の調律が septimal であること、
調律表の表示順、短七・減・増三和音のテンプレートは Space 側の
選択・拡張で、本体にはありません。

## 打楽器

本体 `music.notation.percussion` と同じモデルです。楽器表56件
(ドラムキット+管弦楽打楽器、本名 `kick` と短縮語 `bd` の両著述、
emitは本名、GMドラムマップ番号、既定の譜面位置と符頭) は
`tools/sync-space-data.py` で本体から生成して同期します。

```factor
[ [ kick , hihat-closed , ] cmn-raw chord e ,
  hihat-closed e , snare e flam , hihat-open e , barline ,
  bd q , sd q drum-roll , crash h , ] voice
1array percussion-staff
```

- 段は `percussion-staff` (5線) と `percussion-1-staff` (1線)。
  譜面位置は `snare 33 staff-position` で上書きできます。
- ロール `drum-roll`、フラム `flam`、ドラッグ `drag`。
  ハイハットの開閉は別楽器 (`hihat-closed` / `hihat-open` /
  `hihat-pedal`)。ティンパニは `c2 q timpani` のように
  通常の音高+楽器指定です。
- 再生はサンプル埋め込みなしの合成音 (膜のピッチ降下+フィルタ付き
  ノイズ+金属部分音) で、GMに対応のない楽器 (whip 等) も鳴ります。
- 演奏パッドタブの「ドラム」配置は56楽器の全面配置で、同時打ち・
  ステップ入力・リアルタイム録音がそのまま使えます。
  打楽器段がなければボタンで追加できます。
- LilyPond出力は DrumStaff + `\drummode`。ABCでは
  `!factor-percussion:kick+hihat-closed!` 装飾+x で保持します
  (本体ABC出力の `"^kick"x` も読み取れます)。

## Muse の外で動かす (standalone)

`standalone/` に、Space 基盤 (`@hatch/space-sdk`) なしで動く外部実行版が
あります。Space 版のソース (`client/`、`server/`) は無変更で再利用し、
SDK 依存だけをビルド時の互換層で差し替えます。

```sh
cd composition-editor/standalone
bun install     # 公開パッケージのみ。/opt 配下の配布物は不要
bun run build   # dist/ に main.js / theme.css / index.html を生成
bun run start   # http://localhost:3000
```

- ポートは環境変数 `PORT`、データファイルは `DATA_FILE` で変更できます。
  既定の保存先は `standalone/data/composition-editor.db` (SQLite) です。
- サーバーは `Bun.serve` + `bun:sqlite` で、Space 版と同じアクション
  (`listProjects` / `getProject` / `createProject` / `saveProject` /
  `deleteProject` / `seedNightPiece` / `exportSource`) を
  `POST /actions` の `{action, args}` 形式で受けます。初回は「夜の窓辺」が
  自動で読み込まれます。
- 互換層は `standalone/src/shims/` (SafeAreaTopScrim、createActionClient、
  QueryClient、actionFields) と `standalone/build.mjs` のモジュール解決
  差し替えです。音楽エンジン (`music.ts` / `abc.ts` / `notation.ts` /
  `audio.ts` / `push.ts`) はもともと SDK 非依存です。

Space 版との差・制限:

- 認証はありません。ローカルまたは信頼できるネットワーク内での利用を
  前提とし、公開サーバーにそのまま置かないでください。
- `actionFields` の入力属性ヒント (maxLength 等) は付きません。検証は
  サーバー側で同じ上限を強制します。
- SafeArea のスクリム表示はありません (通常のブラウザでは不要なため)。
- Space 版のプロジェクトデータとは共有されません。移行は DSL / ABC /
  HTML 出力経由で行ってください。

## 開発・再現について (Space 版)

Space 版は Muse の Web アーティファクト基盤 (`@hatch/space-sdk`) の上で
動く前提です。ルートの `package.json` の `@hatch/space-sdk` は基盤側の
ローカル配布物 (`file:/opt/hatch/...`) を指しているため、Muse の外で
そのまま `bun install` しても解決できません。外部で動かす場合は上記の
`standalone/` を使ってください。その他の依存は React / TanStack Query /
Drizzle / Zod / Tailwind CSS です。

## ライセンス

未設定です。

Note: icon.webp is stored base64-encoded as icon.webp.b64 in this repository copy (decode with base64 -d).
