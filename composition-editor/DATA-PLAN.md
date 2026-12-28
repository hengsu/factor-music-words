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

## Pushシミュレータタブ (2026-12-19 編集)
- 「実装をお願い」(利用者 2026-12-19)。設計文書 `PUSH-TAB-DESIGN.md` (factor-music-words/composition-editor/ から収録) の決定事項と「未決事項の確定（2026-12-19、推奨どおり）」15項目どおりに実装。外部ソースなし
- 支援パネル2番目のタブ「Push」。8×8パッド、スケール配置既定 (右=音階の次、上=完全四度、教会旋法対応) で純正律格子 (右=五度3/2、上=長三度5/4、原点は左から4列目・下から4段目) と半音階配置 (右=半音、上=四度、綴りは調律表優先) を切替可。主音色分け、音名+度数表示、範囲外 (ピアノ音域A0–C8・オクターブ表記外) 無効化、原点表示とオクターブ移動
- ステップ入力既定 (音価選択・付点トグル・休符・タイで伸ばす・Push取り消しは直前DSLスナップショット)。和音は指を全部離して確定 (重複除去・音高順整列)、pointerdown即発音、滑走グリッサンド。リアルタイム録音はカウントイン1小節+メトロノーム、クオンタイズ八分既定 (四分/十六分可)、音価は次の発音までの間隔、重なりは和音併合、遅延補正msは端末依存のため保存せず、停止時に一括確定
- 入力先は選択声部 (番号選択) の末尾。小節またぎはタイ分割し、タイは譜面弧・ABC・LilyPond・再生 (再発音なし) まで実装。DSL/ABC即反映、譜面・本文の末尾自動スクロール、「次は第X小節Y拍目」表示。DSL/ABCエラー中は無効化し、設定の調律を正とする
- ベロシティは強弱marks持続 (pp–ff、変わったときだけmark) + アクセント (その音だけ)。音源は既存Karplus-Strong、ペダルボタンは発音の伸びと pedal-start/end mark の両方に効く
- コンマ指数: Pitchに comma を追加し、DSLの comma-up/comma-down (和音内含む) で保持、調律比に (81/80)^指数を掛ける。格子点で調律表とのずれがコンマ指数で表せないものは警告色+残差表示し、最も近い指数で保持。ABCは !factor-comma:指数列! 装飾で保持
- 状態 (配置・方式・音価・付点・声部・オクターブ・強弱・クオンタイズ・入力有無) は settings へ保存 (サーバースキーマ拡張、既存プロジェクトのsettingsはそのまま読める)
- 純粋ロジックは client/src/push.ts に分離 (React/DOM/WebAudio非依存、standalone再利用可)。client/src/push.test.ts を bun test で実行し、配置・教会旋法・格子コンマ・追記・タイ分割・クオンタイズ・DSL/ABC往復不変条件をカバー
- ソース書き出しに push.ts / pushPanel.tsx / push.test.ts / PUSH-TAB-DESIGN.md を追加し再生成。exportSource の説明のファイル数を実数に合わせた

## 打楽器記譜 (2026-12-19 編集)
- 「打楽器記譜を作曲エディタにも実装してください」(利用者 2026-12-19)。設計は本体 `PERCUSSION-DESIGN.md` (収録コピーを同梱)、本体実装は `music.notation.percussion` + model の楽器表。外部ソースなし
- 楽器表56件は手写しせず、本体 `tools/sync-space-data.py` に percussion ダンプを追加して `generated/musicData.ts` へ生成 (GM番号順、ドリフト検査 --check 対象)。再生成で本体側の和声 finding 種別追加分も取り込んだ
- モデル: `NoteEv.percussion: PercussionHead[]` (本体 percussion-head 対応、音高との混在可)、`Staff.clef` に percussion / percussion-1。DSLは本名・短縮語の両著述、emitは本名、同時打ちは cmn-raw chord、位置上書き `snare 33 staff-position`、奏法 drum-roll/flam/drag (mark名は本体と同じ roll/flam/drag)、ティンパニは音高+`timpani` (instrument:timpani mark)
- 譜面: 5線 (既定位置・x/ダイヤ/通常符頭、打楽器記号は縦棒2本、調号なし) と1線 (中央1本、全頭部を線上)。ロールはトレモロ斜線、フラム/ドラッグは装飾打撃、開ハイハットは o
- 再生: サンプルなし合成 (膜=ピッチ降下正弦、ノイズ=RBJフィルタ+減衰、金属部分音、クラップ等のバースト)。56楽器すべてに音色があり GMなし (whip/anvil/brake-drum) も鳴る。フラム/ドラッグ/ロールの展開は本体MIDI実現と同じ (装飾は1/16拍刻み・主音遅延、ロールは32分刻み)。小節またぎタイ分割した打楽器は再発音しない (本体は tie 警告だがエディタ内では分割表現として使う)
- Push: 「ドラム」配置を追加 (56楽器を8×8全面、最上段は空き、下段がキット中心)。同時打ち・ステップ・リアルタイム録音・クオンタイズは既存機構に percussion を通した。打楽器段の追加ボタン (5線/1線) と、ドラム配置選択時の打楽器声部自動選択。設定 pushLayout に "drums" を追加 (サーバースキーマ拡張)
- 出力: LilyPondは DrumStaff+\\drummode (LilyPondに語がない楽器は注釈付き sn、1線は line-count 上書き。LilyPond 2.24.4でコンパイル確認)。ABCは !factor-percussion:…! 装飾+x と clef=percussion/percussion1 で保持し、本体ABCの "^kick"x も読める
- 検証: `client/src/percussion.test.ts` 22件 (楽器表・DSL/ABC往復・描画・LilyPond・再生展開・Push配置/追記/クオンタイズ) と既存 push.test.ts 21件が全通過。「夜の窓辺」と全例のDSL/ABC往復も不変を確認
- ソース書き出しに percussion.test.ts / PERCUSSION-DESIGN.md を追加し再生成 (39ファイル、exportSource説明も実数に合わせた)

## 「演奏パッド」への改名 (2026-12-20 編集)
- 「『演奏パッド』に改名する」(利用者 2026-12-20)。「Push」タブ名・画面内の表示文言 (見出し・ログ・aria-label・取り消しボタン)・ヘルプ・README・設計文書 (`PUSH-TAB-DESIGN.md`、`PERCUSSION-DESIGN.md`)・`space.json` の説明を「演奏パッド」にそろえた
- Ableton Push への言及は設計の背景として残し、機能名としては使わない。内部のファイル名・識別子 (`push.ts`、`pushPanel.tsx`、`pushLayout` 等の設定キー) は変更していないため、既存プロジェクトと機能に影響はない
- ソース書き出しアーカイブを再生成した (ファイル数は不変)

## ステータスバー常時表示 (2026-12-24 編集)
- 「作曲エディタにステータスバーを常時表示してください。現在の調（主音・調号）・調律表・音域（最低音〜最高音）・小節数・検証状態（検証OK／エラー件数）を小さな帯で常時表示すること。DSL/ABC編集・プロジェクト切替・調律変更に追随して更新されること。既存プロジェクトと機能を壊さないこと。iPadで邪魔にならない控えめな表示にすること」(利用者 2026-12-24)。外部ソースなし
- 配置は既存の sticky トランスポート帯の下段 (全幅1行、小さな文字) で、スクロール中も常時見える。表示項目は調 (主音+旋法名+調号 ♯n/♭n/調号なし、調号は譜面描画と同じ `keySignatureAlters`)・調律表 (設定の調律)・音域 (全声部の音高の最低〜最高、打楽器の頭部は含めず打楽器のみの場合はその旨)・小節数 (`barCount`)・検証状態 (解析エラーがあればその件数、なければ検証 validateScore の error 件数、0件なら検証OK+注意件数。和声チェックは含めず既存表示に別掲し、編集欄下の検証表示と定義を統一)
- 値は現在の Score・設定・解析結果から毎回導出するため、DSL/ABC編集・プロジェクト切替 (Editor 再マウント)・調律変更に自動で追随する。解析エラー中は調・音域・小節数が直前の正常な譜面の値になるため、その旨を注記する。保存形式・サーバーアクションは変更なし
- ソース書き出しアーカイブを再生成した (ファイル数は不変)

## ピアノロール表示 (2026-12-24 編集)
- 「作曲エディタにピアノロール表示を足してください。楽譜表示の切替（楽譜／ピアノロール）として追加すること。横軸は拍（小節・拍のグリッド線と小節番号）、縦軸は音高で、音域は曲の最低音〜最高音に余白を付けた自動範囲（最低1オクターブ）。声部ごとに色分けし、打楽器は下部の別レーンに楽器名で表示。再生中はプレイヘッドが動き、鳴っている音が強調されること。音符ブロックをタップするとその音が鳴ること（純正律の周波数で）。背景をドラッグすると再生位置のスクラブ（その位置から再生開始できる形）ができること。DSL/ABC編集・プロジェクト切替に追随。既存プロジェクトと機能を壊さないこと。iPadで横スクロールなしに収まること」(利用者 2026-12-24)。外部ソースなし。参考は取り込み済みスキル `~/workspace/custom-skills/gemjam-piano-roll-visualization/SKILL.md` (自動音域・0始まり拍と1始まり小節番号・プレイヘッド分離の原則) で、綴りと比が正本という立場は変えず semi は表示座標としてだけ使う
- 純粋ロジックは `client/src/pianoRoll.ts` (React/DOM/WebAudio非依存)。音域は最低音〜最高音に上下2半音の余白、最低1オクターブ、空・打楽器のみは C4–C5 既定。小節線位置は音符の bar/beatInBar から求めるため弱起でも実位置に合い、横軸は最終小節の終わりまで丸める。声部は段をまたいだ通し番号で色分けし凡例に出す。打楽器は楽器表順のレーンに楽器名付きで分け、ティンパニは音高側。検証は `client/src/pianoRoll.test.ts` 11件 (夜の窓辺28小節/84拍/音域34–79、弱起、打楽器デモ、吸着、強調判定)
- UIは `client/src/pianoRollPanel.tsx`。全曲を幅に収め横スクロールなし (縦のみ必要時スクロール)。音符・グリッドはメモ化した静的レイヤーで、再生中は rAF からプレイヘッド位置と鳴っている音の `data-active` 強調だけを DOM 更新する。音符タップは `freqFor` の純正律周波数で試聴 (打楽器はドラム合成、ティンパニは周波数付き)。背景ドラッグと再生位置スライダーでスクラブし、十六分音符へ吸着、再生中はその位置から鳴り直し、停止中は次の Run の開始位置になる (開始小節入力を触ると解除)。表示切替は settings.scoreView に保存 (サーバースキーマに任意項目を追加、既存プロジェクトはそのまま読める)
- 再生側は `Player` に拍単位の開始位置 (`startBeat`) と現在位置取得 (`positionBeats`) を追加。開始位置をまたぐ音は残りの長さで発音し、無音高打楽器は打ち直さない。ループは先頭へ戻る従来動作
- ソース書き出しに pianoRoll.ts / pianoRollPanel.tsx / pianoRoll.test.ts を追加し再生成 (42ファイル、exportSource説明も実数に合わせた)

## OMT2拡張チェック (2026-12-24 編集)
- 「作曲エディタのチェック欄に、OMT2拡張の成果を反映してください。…少なくとも次の3つをチェック欄に表示すること: (1) 非和声音の分類（経過音・刺繍音・倚音・掛留など、音と位置つき）、(2) 拍節的不協和（grouping/displacement、等間隔4音以上の層だけを対象に誤検出を避ける）、(3) 比分布の要約（よく現れる比とコンマ摩擦の量）。本体の判定と食い違う場合は本体が正で、エディタ側は近似である旨を明記すること。DSL/ABC編集・プロジェクト切替に追随し、既存プロジェクトと機能を壊さないこと。テストを追加すること」(利用者 2026-12-24)。外部ソースなし、本体 `music/notation/nonchord`・`metrical`・`ratio-distribution` の各 docs と実装を読んで移植
- 純粋ロジックは `client/src/omt2Check.ts` (React/DOM/WebAudio非依存)。非和声音は本体 `classify-nonchord` の運動分類と `accented-beat?` をそのまま移植し、タイ併合・和音声部の隣接判定・「最初に非和声音として聞こえた位置で一度だけ出す」も本体 `score-decorations` の形。ただし「どの和音の外か」は本体が roman の和音判定を使うのに対し、エディタは拍単位の窓で音級を長さ・強拍・バス根音・継続性で重み付けして推定した和音を使う近似で、推定和音名と解決比 (分数復元、できなければセント) を併記する。拍節的不協和は本体どおり等間隔4音以上の最長連なりだけを層とし、整数比の細分は協和として出さず、周期2拍以上の層は拍子とも比べる (有理数で厳密に計算、打楽器の打撃も発音に含む。反復展開・装飾音の区別がない点だけエディタのモデル差)。比分布は同時音の音級ペア比を長さで重み付けし、上位5成分とコンマ摩擦 (81/80)・その他 (分子分母128超) を出す。調律表が浮動小数点のため比は分数へ復元して数える近似で、meantone の無理数比が近い分数に寄ることがある
- チェック欄に「OMT2拡張チェック（近似）」として既存の和声チェックと調律表比較の間に表示し、本体が正である旨を明記。値は現在の Score と調律設定から毎回導出するため DSL/ABC編集・プロジェクト切替・調律変更に追随する (調律表比較の「現在」表示も調律設定に追随するよう合わせた)。保存形式・サーバーアクションは変更なし
- 検証は `client/src/omt2Check.test.ts` 33件 (運動分類の全種・強拍判定、経過音/刺繍音/逸音/倚音/掛留音/遅延音/先行音/保続音の実例、3対2グルーピング・転位・整数比細分の無報告・3音では層にならない・変化に富むリズムの無報告・オスティナート対拍子・打楽器層、長短三和音の同一分布・コンマ摩擦・meantone のその他、夜の窓辺での健全性)
- ソース書き出しに omt2Check.ts / omt2Check.test.ts を追加し再生成 (44ファイル、exportSource説明も実数に合わせた)

## デザイントークンの型の適用 (2026-12-25 編集)
- 「全部入れてください」(利用者 2026-12-25)。coing-one/muse-space のデザイン方式を蒸留した `space_design_tokens` スキルの型を、運用キット以下に続いて作曲エディタにも適用。外部ソースなし、内容・機能・保存形式は不変
- `client/src/theme.css` に意味トークンを定義し、深浅は `light-dark()` で一元化（ダーク用別ブロック廃止）。面は body→surface→card→popover の4段＋inset（従来 surface2）・paper（暗表示でも紙のまま）。状態色は info/success/warning/error/neutral の「塗り・muted・on-*」3点セット。字階は type-micro〜type-title の意味字型（@utility、従来の 9–20px を段として固定）、角丸 4/8/12/28、操作要素高さ 28/32/36、動きは fast 175ms/medium 410ms＋reduced-motion、フォーカス輪郭、和欧組版の既定（入力欄では切る）
- コンポーネント（App.tsx / pushPanel.tsx / pianoRollPanel.tsx）は意味トークン参照のみに置換。実行ログの端末色・小節ハイライト（accent-muted）・ピアノロール下地もトークン化。例外はピアノロールの声部色（データ側カテゴリ色、pianoRoll.ts）と書き出しHTML/PDF/SVG（単体ファイルなので生成側の値のまま）
- 色相は従来どおり（紙色・琥珀・青緑・赤）。明表示の琥珀（#b97a2e→#9c5f1e）と青緑（#2f7f72→#276e62）だけ、文字としてコントラスト 4.5:1 に届くよう一段濃くした。暗表示は従来値。演奏パッドは楽器なので min-h-11 のまま
- ソース書き出しアーカイブを再生成した (ファイル数は不変)

## 12平均律表 equal (2026-12-29 編集)
- 「Spaceにも反映してからアップする」(利用者 2026-12-29)。本体 factor-music-words に追加済みの12平均律表 `equal` を作曲エディタへ反映。外部ソースなし
- `client/src/generated/musicData.ts` は本体 `composition-editor/client/src/generated/musicData.ts` (tools/sync-space-data.py 出力) と同一にし、TUNING_TABLES に equal 表 (半音数 k に対して 2^(k/12) の有理近似、値は dsemi mod 12 のみで決まり異名同音は正確に一致、既存表と同じキー集合) を追加
- 調律選択肢の表示順は septimal / triadic / fifth-chain / meantone / equal。DSL の `equal-tuning` トークン、ABC の `%%factor-tuning equal` (コロン付き `%%factor-tuning: equal` も受理) に対応。ヘルプ文・README・PUSH-TAB-DESIGN.md の調律表列挙に equal を追加し、HTML/LilyPond 出力の「純正律」表記は equal 選択時に「12平均律」へ切り替える
- 保存形式・サーバーアクションは変更なし (settings.tuning は文字列のまま)。既存プロジェクト (夜の窓辺等) は従来の調律のまま読める。equal 選択時は再生・チェック (調律比較・比分布)・ステータスバーがそのまま動く
- 検証は `client/src/tuning.test.ts` 8件 (表示順・キー集合と dsemi 依存・100セント刻みと異名同音一致・周波数・DSL/ABC往復・再生イベント/調律比較/比分布・夜の窓辺不変) を追加し、エディタテスト全95件が通過
- ソース書き出しに tuning.test.ts を追加し再生成 (45ファイル、exportSource説明も実数に合わせた)
