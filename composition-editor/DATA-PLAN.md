# Data Plan

## Context provenance
- 「フレーズの提案も手入力も出来て、展開の支援もしてくれるエディタ環境で、その都度、視聴出来る機能があって、最終的に、楽譜PDFとHTMLを出力できると良い」(利用者 2026-12-16 01:17 JST; 本Spaceの中核ワークフロー)
- 「Sonic Pi のコードページ https://sonic-pi.net/code.html も参考にすること。ライブコーディング型の即時フィードバック（コードを書いてすぐ鳴らす、実行・停止、ループ、サンプル／シンセの手軽な呼び出し、チュートリアルと例の同居）の体験を取り入れること。ただし正本は Factor DSL と純正律・楽譜出力」(利用者 2026-12-16 01:34 JST)
- `~/workspace/factor-music-words/examples/night-piece.factor` 全文読了: 「夜の窓辺」28小節、3/4、♩=56、F major→D minor→A'→coda、septimal調律、cmn記法 (a4 q pp slur-start , / [ a2 , c3 , ] cmn-raw chord e , / barline , 等)。初期データはこの正本からセクションを展開したDSLテキストとして埋め込む
- `examples/night-piece-notebook.md` 読了: 動機3案・中間部2案・variant切替・和声チェック・調律表比較 (septimal平均偏差1.41セント等) の作曲ノート形式。HTML出力と案比較UIのモデル
- `music/notation/tuning/tuning.factor` 読了: triadic/septimal/fifth-chain/meantone の自然音比と上書き表 (septimal: Eb 7/6, F# 7/5, Gb 10/7, Bb 7/4 等)、主音錨方式。純正律再生・調律比較はこの表をTypeScriptに移植
- `music/notation/develop/develop-docs.factor` 読了: develop-candidates の手口一覧 (音階移調-3..+4、厳密四度/五度、反転、逆行、逆行反転、拡大x2/縮小/2、付点リズム、反復進行、模倣、断片、装飾) と罰点式 penalty = ji-mean-cents + 2*range-excess + mean-leap + 10*(1-contour) + 4*|beats/original-1| - 5*exact-fraction。展開支援はこの式で順位付け
- `music/notation/harmony/harmony-docs.factor` 読了: finding種別 (parallel-fifth/octave=error、direct/crossing/overlap/未解決導音・七度/増音程=warning、spacing/comma-placement=info)。和声チェックはこの分類で実装
- https://sonic-pi.net/code.html を browser.open で確認: 「write code: compose, perform」、live_loop、実行/停止、スコープとログ、チュートリアルと例の同居、決定的ランダム。取り入れるのは体験のみ (Run/Stop/Loop、実行ログ、素材挿入、例とヘルプの同居、決定的生成) で言語・音源は導入しない

## Tested sources
### ローカル Factor 音楽体系 (読み取りのみ)
**Used by**: 初期データ埋め込み、DSLパーサ/調律表/展開/和声チェックの仕様移植
**Test command**: `cat examples/night-piece.factor` / `sed -n '80,220p' music/notation/tuning/tuning.factor` / develop・harmony docs の HELP 抽出
**Sample output**: septimal自然音 {1, 10/9, 5/4, 4/3, 3/2, 5/3, 15/8}、上書き 7/6{2,3} 7/5{3,6} 10/7{4,6} 7/4{6,10}; 夜の窓辺 a-right 先頭 `[ a4 q pp slur-start 1/4 56 metronome "A" rehearsal-mark , c5 h , barline , ...`
**Processing**: DSLテキストを正本として保存し、TypeScript製パーサ (cmn部分集合: 音名+音価 q/h/e/w/s と付点、和音 cmn-raw chord、barline、強弱・スラー・ペダル等の演奏記号、voice/treble-staff/bass-staff/piano-staff/<score>/>>tonic/>>mode/>>time/with-tonic/septimal-tuning 等) で解釈。未知トークンは位置付きエラー表示

## Long-term data behavior
- **Refresh policy**: 外部データなし。作業状態 (プロジェクト: 題名・DSL・案リスト・設定・ノート) をDBに自動保存し再訪時に復元。「夜の窓辺」は初回シード+いつでも再読込ボタン
- **Growth**: プロジェクト複数保存可 (新規/複製/削除)。案 (variant) はプロジェクト内リスト
- **Ordering**: プロジェクトは更新順、案は作成順、展開候補は罰点順
- **Time semantics**: 保存時刻のみ表示 (viewer-local)

## Rejected approaches
- **Tried**: サーバーアクションから Factor / LilyPond バイナリ (~/workspace/tools/) を実行する案
  **Why rejected**: 公開先ランタイムでパス保証がなく、利用者入力DSLの任意コード実行になる。代わりにDSL部分集合エンジンをTS移植し、LilyPondは .ly ソース生成+ダウンロード、PDFはベクタ描画で生成する (制限として明記)。HTML出力は作曲ノート形式でSVG譜例+WAV音声を埋め込む
- **Tried**: フレーズ提案にモデル推論を使う案
  **Why rejected**: 検証可能性と決定的再現 (Sonic Pi参考点) を優先し、編成・雰囲気・調・拍子・小節数から決定的生成器で3案提示する。生成案は必ず自前パーサで検証を通す

## ABC記譜法対応 (2026-12-16 編集)
- 「SpaceでABC記譜法でも作成修正が出来ると嬉しい」(利用者 2026-12-16)。正本は従来どおり Factor DSL で、ABC は Score を介した相互変換のもう一つの表記として実装 (`client/src/abc.ts`、外部ソースなし、ABC 2.1 の部分集合を自前実装)
- 対応: ヘッダ X/T/M/L/Q/K/V、教会旋法、調号と小節内臨時記号、和音・休符・全小節休符、連符、付点リズム、タイ・スラー、強弱・装飾・ペダル、反復と括弧 (保持のみ)、複数声部と %%score、インラインフィールド、.abc 読込/書出。調律は %%factor-tuning コメントで保持
- DSL側の拡張: 分数音価 q*2/3 (連符の保存)、Narray 語 (3段以上の五線)、repeat-start/end・volta:N 記号、scoreToDsl のテンポ埋め込み
- 検証: 「夜の窓辺」と全例で DSL→ABC→DSL の音高・音価・小節・記号・メタ情報の往復一致をスクリプトで確認。民謡風ABC (弱起・反復・連符・装飾音・和音記号)、SATB 2段4声、臨時記号の効力、エラー検出も確認

## ソースコード書き出し (2026-12-16 編集)
- 「作曲エディタSpaceのコードをGitHubに置きたいので、Space自身のソースコード一式をダウンロードできる書き出し機能を追加」(利用者 2026-12-16)。出力タブに「ソースコードを書き出す」を追加し、実装コード一式をZIPでダウンロードできるようにした
- 方式: `tools/generate-source-archive.mjs` が収録ファイル (client/server/drizzle/設定/README/アイコン等) を読み、`client/src/sourceArchive.ts` に埋め込む生成物を作る。生成物自身も収録するため自己再構成可能な形にした。ZIPは `client/src/sourceExport.ts` が無圧縮 (store) で組み立てる。個別ファイルのダウンロードも可能
- 個人データの除外: 保存済みプロジェクト (`app.db`)、`node_modules`、ビルド成果物、監査出力は含めない。初期曲「夜の窓辺」のDSLはコード内の初期データとして含まれる。ソース変更時は生成スクリプトの再実行が必要 (READMEに明記)

## exportSource アクション (2026-12-16 編集)
- GitHubへのアップロード代行のため、ソースコード書き出しと同じ内容 (全32ファイル、個人データなし) を公開アクション `exportSource` で取得できるようにした。ZIPダウンロード機能はそのまま
- 方式: `server/src/actions.ts` が ZIP と同じ埋め込みアーカイブ `client/src/sourceArchive.ts` の `SOURCE_FILES` を import し、`{ file_count, files: [{ path, text? , base64? }] }` を返す。単一の正本を共有するため ZIP と内容が食い違わない。`server/tsconfig.json` は rootDir を `..` にし同ファイルを include した
