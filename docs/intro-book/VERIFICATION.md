# 検証記録

本書のコードはすべて実行し、出力は実出力を引用する。
法則は証明できたものとできなかったものを区別して記録する。

## 第1章 積むことから始める（2026-12-20）

環境：Factor 0.100 x86_64（Factor 実行ファイル）、
Lean は elan 経由の `lean`（PATH に追加して実行）。
作業場所：`work/ch1/`（t1〜t10.factor、chapter-demo/、intro-demo/、
quad-demo/）。

### Factor 断片

- 基本演算・有理数・浮動小数点・冪乗（§1.1）：t1/t6 で実行。
  `10 3 /` → `3+1/3`、`1/3 1/6 +` → `1/2`、
  `0.1 0.2 +` → `0.30000000000000004`、`2 64 ^` →
  `18446744073709551616` を逐語確認。
- 効果宣言の検査（§1.2）：`: bad ( x -- y ) dup ;` を実行し
  「Stack effect declaration is wrong / inferred ( x -- x x ) /
  declared ( x -- y )」を確認（t3）。
- コンビネータ（§1.3）：map/filter/reduce、bi/bi@/cleave、
  keep/dip、curry、twice、compose を t1/t2/t7 で実行し
  `.s` 表示まで逐語確認。
- 条件・再帰（§1.4）：abs/sign/gcd（1071 462 → 21）、
  fact（10 → 3628800）、fact-iter（20 → 2432902008176640000）を
  chapter-demo 通し実行で確認。
- 過程の形（§1.4）：`10000 sum-to` → `50005000`、
  `100000 sum-to` → `Data stack overflow`、
  `1000000 sum-iter` → `500000500000` を実測。
  溢れ時は巨大なトレース表示が続くため、章では冒頭の
  エラー名のみ引用。
- 語彙・see（§1.5）：`\ square see` の表示を t6 で確認
  （USING 不足時の再起動表示も実測し、章の記述の根拠とした）。
- 付録ファイル：chapter-demo を通し実行し、全出力一致を確認。

### 演習の裏付け

- 演習 1.1 cube：`2 cube` → 8、`3/2 cube` → `3+3/8`（t8）。
- 演習 1.2 max2 ヒント形：3 7 / 7 3 / 5 5 で 7/7/5（t8）。
- 演習 1.3：奇数の2乗列 `{ 1 9 25 }`（t9）。
- 演習 1.4 thrice（twice 経由）：`2 [ 1 + ] thrice` → 5（t9）。
- 演習 1.5：2乗和 30（t9）。
- 演習 1.6：反復形 fib 20 → 6765、100 → 354224848179261915075（t9）。
  再帰形 100 の非終了は未実測（指数時間は自明なため実行せず、
  章では「終わらない場合は中断してよい」と明記）。
- 演習 1.10：偶数×3 の列 `{ 6 12 18 24 30 }`、合計 90（t10）。
- 演習 1.9・1.11・1.12 は開放演習として未検証（主張なし）。

### 法則と証明（§1.6）

- intro-demo（リポジトリ直下想定、`-roots=$PWD:...` で実行）：
  `law_double` proved、`double-case` passed、unproved/errors 空。
  Lean が PATH に無いと差分ケースが
  「no Lean output for diff case」で落ちることも実測し、
  章に前提として明記した。
- 演習 1.8 quadruple：タクティクなしでは unproved
  （quad-demo で実測）、`"tactic"` 添付
  （`intro x` + `simp [quadruple, double, Rat.add_assoc]`）で
  proved・ケース合格（intro-demo 拡張で実測）。
- 証明主張は橋の proved 欄に基づく（橋は `#print axioms` で
  sorryAx が無いことを確認する仕様。証明コンパニオン参照）。

### 訂正・注意

- 当初案の `100 [1,b] 0 [ + ] reduce` は実測で
  「No word named '[1,b]'」となり、章から削除した。

### 読者テスト改稿（2026-12-20）

作業場所：`work/ch1-rev/`。

- §1.1 `.s` 例を `5 6 .s` に差し替え、実出力確認。有理数の正確さの
  範囲（小数・sqrt は浮動小数点）を明記。
- §1.3 `inline` 無し `twice` の実エラー
  「Cannot apply 'call' to an input parameter of a non-inline word」を
  実測して引用。`5 [ dup ] twice` が値を3つ残しエラーにならない
  ことも実測（引用の効果は宣言で検査されない）。
- `compose` 結果が `[ 1 + 2 * ]` であることを `.s` で確認し、
  `swap` の理由を明記。
- §1.4 末尾位置の境界：非自己の末尾呼び出し
  （`count-down`→`(count)`、1000000回）通過、`if` の後に `0 +` が
  残る `m` は 100000 で `Call stack overflow` を実測。
  なお `[ looks ] call` 形と `keep` 経由形も 100000 通ったため、
  例には採用しなかった。
- §1.5 `USING:` 不足時の表示を逐語引用（`sequences` 欠落で
  `map` 使用時）。エラー3種（No word named / Stack effect
  declaration is wrong / Data stack underflow）の冒頭行を実測。
- §1.6 再入報告の実出力（空報告と
  `"re-entrant verification skipped: ..."` が2組、最後に
  proved/passed/unproved/errors）を intro-demo 実行で確認。

## 第2章 データによる抽象（2026-12-20）

通し例は著者判断で音楽。作業場所：`work/ch2/`（music-demo/、
music-proof/、music-proof-tactic/）。

### Factor 断片

- 音符・主題・移調・逆行・総拍数・伸縮・連結・声部
  （§2.1–2.2）：実行し出力を逐語確認。主題総拍数 5、
  2倍伸縮 10、連結 10、声部総拍数 `{ 5 5 }`。
- 局所名 `note` が構成子を隠し効果不一致で拒否されることを
  実測し、局所名を `n` とした。
- map 融合 `{ 2 5 10 17 }`、音高列、filter、先頭・残り・長さ
  を実測。
- タプル `mnote`、アクセサ、型注釈スロットへの有理数代入の
  拒否（`Bad store to specialized slot`）、セッター
  `ratio<<`（値・オブジェクト順、破壊的）を実測。
- 総称ワード `span`（mnote 2、theme 5）、記号形式
  `{ A B A }` 展開、書き換え `rewrite-a`
  （`{ A }` → `{ A B }` → `{ A B B }`）を実測。
- 付録 music-demo を通し実行し全出力一致
  （総拍数 5、移調逆行、span 5、形式展開総拍数 6）。

### 演習の裏付け

- 2.1 invert：音高列 `{ 1 8/9 4/5 2/3 }`。2.4 repeat：総拍数 15。
  2.5 最長 2。その他は開放演習として主張なし。

### 法則と証明（§2.6）

- music-proof（リポジトリ直下想定、実 repo を語彙ルートに
  追加して実行）：`law_up_one`・`law_retro_retro` proved、
  `law_totalDur_seq` unproved、ケース2件 passed、
  errors は未解決ゴール診断1件。
- タクティク添付版（music-proof-tactic、実在 music の
  同法則のタクティク）：3法則すべて proved、ケース合格。
  演習 2.12 の裏付け。
- `C:`/`GENERIC:` を含む語彙では法則全件未証明・
  ケース全件不合格（malformed C: declaration）を実測し、
  検証用語彙を分ける判断の根拠とした。
- 構成子 `note` 経由の transpose-note では検証が止まり
  （word body must leave exactly one value）、実在 music と
  同じ `2array` 形で通ることを実測し章に明記。

### 読者テスト改稿（2026-12-20）

作業場所：`work/ch2-rev/`。

- 悪い例 `transpose-note-bad`：当初の `[ first ] [ second ] bi` 形は
  比への `first` で `Generic word nth does not define a method for the ratio class` となり動かないことを実測。動く壁破り形
  `over first * swap second 2array` に差し替え、出力
  `{ 1+7/8 2 }` を確認。
- スロット名と局所名の対応、実在 music との違い列挙。
  `theme dup seq`、`theme 3/2 up 4/3 up` = `theme 2 up` を実測。
- `C:` の中身（`boa`）、型注釈エラー3行全文、セッター効果
  `( value object -- )` を `see` で確認。記譜模型のタプル例は
  repo `music/notation/model/model.factor` から引用。
- 総称ワード：`{ 1 2 3 } span` が array メソッド経由で
  fixnum への `nth` で落ちること、効果不一致メソッドが
  `bad-method-effect` で拒否されることを実測。
- 記号：表示・等しさ（文字列とは不等）、`A` = `\ A`、
  `at` の欠落キー `f`、未知記号 `C` を含む展開で黙って
  消えることを実測。演習 2.11 は拡張形に変更。
- 橋：章の当初形（局所名 `n`、型対応なし）は
  `no Lean type for slot: n` で全件未証明になることを実測し、
  `n` の対応追加＋構成子経由形で proved 2・unproved 1・
  passed 2 を再確認（music-proof-final）。局所名 `note`＋
  構成子形は `word body must leave exactly one value` で
  止まることも実測。`errors` 全文は `print` で
  `error: unsolved goals` を確認。
- `Inhabited`：宣言なしでは `failed to synthesize instance of type class Inhabited Note`、宣言ありで空列 `head!` が
  panic 表示を伴い既定値 `⟨1, 1⟩` を返すことを Lean で実測。
- 付録に `rewrite-a` を追加し通し実行（総拍数 5、span 5、
  形式展開 6、書き換え `{ A B B }`）。`tnote` は除外を明記。

## 第3章 微分する（2026-12-20）

作業場所：`work/ch3/`（diff-demo/、dual-proof/、
run-proof.factor）。試作 `work/rad.factor`・
`work/tensor-test.factor` を再利用・再検証。

### Factor 断片

- 双対数（§3.1）：自前 dual で `3 dvar dup d*` →
  val 9 / der 6、`x*x+sin x`（x=3）→
  9.141120008059866 / 5.010007503399555。
  解析解と Python で照合一致。
- 算術総称ワード：`M: dual +` は
  「No suitable arithmetic method」で止まることを実測。
- math.dual（§3.2）：`math.derivatives` を先に読まないと
  `d*` が生成されないことを実測。順序を守ると
  `3 1 <dual> dup d* unpack-dual` → 6 / 9。
  extra/math/dual 本体と math.derivatives の
  DERIVATIVE: 表を確認。
- 逆向き微分（§3.3）：rad 試作を再実行し
  f=8.720584501801074、∂f/∂x=7.920340573300732、
  ∂f/∂y=2.880510859951098。解析解と照合一致。
  テープ長6（入力2＋演算4）を実測。
- テンソル（§3.5）：extra/tensors で >tensor、t+、
  matmul、ones、naturals、reshape を実測。
  読み込みは20秒台。ブロードキャスト無し
  （shape-mismatch）は企画時の実測を継承。
  自前 b+ は当初形が形を誤り（2map の切り捨て等）
  2回直して { { 11 12 13 } { 21 22 23 } } と
  { { 11 22 } { 13 24 } } を確認。
- 勾配降下（§3.6）：temper-grad（0.0）→
  損失187.30659599999998、勾配-109.488。
  temper-run 20回 → 3.220235293709434。
  解析解 109.488/34=3.220235294117647 と照合。
  temper-step 当初形は局所名とスタックの混同で
  効果宣言不一致となり修正（教材には未採用）。

### 法則と証明（§3.7）

- dual-proof：タプル宣言（型注釈スロット）→
  Lean 構造体 Dual の経路。配列模型＋前置き形は
  「no element type for: Dual」で止まることを実測し
  タプル経路に変更。型名は Dual（大文字）でないと
  全件未証明になることも実測。
- law_dmul_comm・law_dadd_zero はタクティク添付で
  proved、dmul-case passed、unproved/failed/errors 空
  （リポジトリ直下、-roots に repo と work/ch3）。
  タクティクは Lean 単体でも確認し、公理は
  propext / Classical.choice / Quot.sound のみ。
- 演習 3.13〜3.15 は法則演習として未検証
  （主張なし）。他の演習も開放演習として未検証。

### 読者テスト改稿（2026-12-20）

作業場所：`work/ch3-rev/`。

- 前向き定数：`2 dconst dup d*` → der 0、
  `3 dvar 2 dconst d+` → der 1、`d*` → der 2、
  `2 dconst dsin` → der -0.0 を実測（t1）。
- `unpack-dual` 効果 `( dual -- ordinary-part epsilon-part )`
  を `see` で確認。名前衝突：自語彙内定義は優先され
  自前タプルが作られること、第三語彙で両方 USING すると
  「The name '<dual>' resolves to more than one word」で
  止まることを実測（collide/collide3）。
- 逆向き：`backward` 2回で勾配が 2.0/3.0 → 4.0/6.0 に
  倍化、中間ノードへの backward で部分勾配
  1.920340573300732（x*x 経路欠落）、定数ノード
  13.686 の勾配 27.372 が計算され捨てられること、
  テープ長8（入力・定数含む）を実測（t2）。
  セッター `>>val` と `change-grad` がオブジェクトを
  返すことも確認。
- 分岐：reluish 型で x=2 → 勾配4.0、x=-2 → -1.0、
  x=0 → -1.0（else 枝）。入れ子 grad は例外にならず
  x*x+x の勾配が 7 でなく 1 になる誤りを実測（t4）。
- 学習率：収縮率 0.32、発散境界 2/34≈0.0588、
  lr 0.1 で20回後に発散、0.001 で 1.608 を計算確認。
  損失係数4は感度の目安として玩具と明記し直した。
- テンソル：b+ 結果の `>tensor` 変換
  t{ { 11.0 ... } } を実測。tensors 読み込みは
  スクリプト実行ごとに約24秒（t5、confirm）。
  付録確認出力を実形（各行表示）で再実行確認。
- 橋：`<dual>` 構築形でも両法則 proved・ケース passed
  を実測（dual-proof-ctor）。LEAN-TYPES の "dual" →
  Lean `Dual` 置換は lean.factor の
  (tuple-lean-name)/(substitute-tuple-types) で確認。
  法則文は置換が効かないことも章に明記。

## 第4章 モジュール性・オブジェクト・状態（2026-12-20）

作業場所：`work/ch4/`（t1.factor、tape.factor、
state-demo/、state-proof/、stateful-proof/、
run-state.factor、run-stateful.factor）。

### Factor 断片

- カウンタ：当初形 `value<< drop` は効果不一致で
  落ち、`change-value` 形に修正。a=1,2、b=1、a=3、
  `eq?`/`=` の対比（t/t/f）を実測（t1）。
- 奏者：`nth` の引数順は添字・列。a/b 独立、
  別名共有（p/q で位置2）、終端の
  `Sequence index out of bounds / index 2` を実測。
- 動的変数：tempo 120→内側90→120 を実測。
  テープ再設計：入れ子 grad1 で外側
  f=12.0・勾配7.0（解析解一致）を実測（tape.factor）。
  第3章の黙って誤る入れ子（7でなく1）の解消。
- 遅延列：lfrom/lfrom-by/lmap-lazy/ltake、
  需要駆動（表示3回）、theme-cycle 先頭8音、
  sieve 先頭10素数を実測。lcycle は存在せず
  添字写像で実装。
- 継続・amb：find-first（4／f）、all-ratios
  V{ 1 9/8 5/4 4/3 }（帯分数表示）、
  バックトラックで書き換えが巻き戻らないこと
  （セル値3）を実測。bag-of は効果宣言付き
  ワード経由で推論が通る（:: main 内直書きは
  推論失敗を実測し回避）。
- 付録 state-demo：章の付録コードブロックを
  抽出して通し実行し、確認出力10行と一致。

### 法則と証明（§4.6）

- stateful-proof：`change-pos` が unsupported、
  法則 unproved、errors に
  `untranslatable word: change-pos` を実測
  （リポジトリ直下、-roots に repo と work/ch4、
  lean は elan の bin を PATH に追加）。
- state-proof：law_step_pos（intro ⟨p,t⟩; rfl）、
  law_step_step_pos・law_tick_tick
  （simp only [step/tick, Rat.add_assoc]）が
  proved、step-case passed、他は空を実測。
  `+ 2` 形は ring_nf（Mathlib）・omega とも
  core で閉じず、法則文を `+ 1 + 1` 形にした。
- 演習 4.12〜4.14 は法則演習として未検証
  （主張なし）。他の演習も開放演習として未検証。

### 読者テスト改稿（2026-12-20）

作業場所：`work/ch4-rev/`。

- curry の捕捉の同一性：複製した引用を2回呼ぶと 1、2 と
  進むこと、`change-value` の効果
  `( object quot -- object )` を `see` で確認（t1）。
- リテラル書き換え：`V{ }` を返すワードは長さ 1→2、
  `clone` 版は 1→1 を実測（t2）。動的変数の持ち出し：
  90 の文脈で作った引用を外で呼ぶと 120 が返ることを実測。
- 遅延列の効果：`lfrom ( start -- lazy )`、
  `ltake ( n lazy -- list )`、`lmap-lazy`、`lazy-cons`、
  `car`/`cdr` を `see` で確認。メモ化：副作用回数は
  先頭3個を2回観測しても3回、先頭5個で5回。
  `lazy-cons` の残りは `cdr` 強制時に実行されることを
  表示の順序で実測（t3）。
- 継続：`callcc1 ( quot -- obj )`、
  `continue-with ( obj continuation -- * )` を `see` で確認。
  保存した継続の再入は回数を数える形で
  1/0、2/1、3/2、done を実測（t4。無制限の再入は
  終わらないことも確認し、章には採用しなかった）。
  `amb`/`must-be-true`/`bag-of` の効果と、
  `bag-of` が `V{ } clone` に push するため結果が
  ベクタになることを `see` で確認。
- PRIVATE の壁：別語彙から `<player>` は
  「No word named」で止まるが、`player-pos>>` アクセサは
  スロット名を知れば外から通ることを実測し、壁の強さを
  正直に明記した（player-demo/use-player）。
  終端エラーの文脈（remaining 0 の後の next-note、
  seq 表示付き）も実測。
- §4.6 再現材料：stateful-proof/state-proof の全文と
  実行ファイルを章に置き、報告は生の表示形で再実行確認
  （proved 3・passed 1／unsupported change-pos）。
  `pos` を integer にした形でも3法則 proved・ケース合格を
  実測し、章の模型を integer/rational に統一した
  （state-proof-int）。
- 付録：PRIVATE 化と reset-player の形を本文と一致させ、
  入れ子 grad1 の確認（7.0、12.0）を confirm に追加。
  付録コードを抽出して通し実行し、確認出力12行と一致。
  MAIN: の役割も明記。インラインコード跨ぎ0行、
  コードフェンス均衡。

## 第5章 言語的抽象（2026-12-20）

作業場所：`work/ch5/`。

- マクロ：`twice` で demo1=5、非リテラル適用は
  「Cannot apply 'twice' to an input parameter of a
  non-inline word」で拒否を実測（t1）。
- 構文拡張：`PHRASE:` を別語彙 phrase-syntax に置き、
  主題と総拍数5を実測。同ファイル使用は
  「A parsing word cannot be used in the same file
  it is defined in」で止まることを実測。
  悪いトークンは当初 `{ f 1 }` が黙って生まれ、
  検査追加後は解析時に「bad note token」で
  止まることを実測。
- 衛生性：hyg-a/hyg-b で使う側にも secret が
  あるのに結果105（定義側解決）を実測。
  局所名導入マクロは
  「:> cannot be used outside of [let, [|, or :: forms」
  で落ちることを実測。
- 評価器：{3 4 +}=V{7}、sq=25、fact=120、
  引用を捨てる形で V{42}、未知ワードは
  call f の no-method で止まることを実測。
  define をプリミティブにする当初の設計は
  名前トークン自体が評価されて止まり、
  特殊形式に変更した経緯を章に記録。
- amb 変種：amb はマクロで実行時列に使えず
  amb-lazy を採用。with-variable 内では解が
  1つしか集まらず、set-global＋スタック複製の
  保存・復元で4解 V{1}、V{1+1/8}、V{1+1/4}、
  V{1+1/3} を実測。
- コンパイラ素描：{3 4 + 5 *} → [ 3 4 + 5 * ]、35。
  {5 dup * 1 +} → 26。if/call/define は
  断片の外として明記。
- 法則と証明（§5.7）：eval-proof で
  law_add_top・law_mul_top proved、
  add-top-case・mul-top-case passed、他は空を
  実測（リポジトリ直下、-roots に repo と
  work/ch5、lean は elan の bin を PATH に追加）。
  過程で prefix・unclip が unsupported と
  名指しされ、first/rest/append 形に書き換えた。
  ケースは shape list 指定で合格。
  タクティクは show でゴールを書き下し
  Rat.add_comm／Rat.mul_comm で閉じる形を
  単体 Lean でも確認（標準公理のみ）。
- 付録：phrase-syntax と lang-demo の
  コードブロックを抽出して通し実行し、
  確認出力9行と一致。インラインコード跨ぎ0行、
  コードフェンス均衡。
- 演習 5.13〜5.15 は法則演習として未検証
  （主張なし）。他の演習も開放演習として未検証。

### 読者テスト改稿（2026-12-20）

作業場所：`work/ch5-rev/`。

- マクロ：効果宣言は解析・コンパイル段階の契約。
  `see` と `def>>` は展開前の形を表示すること、
  効果の合わない展開は定義時でなく実行時の
  コンパイル失敗（inferred ( -- x x x )）になることを実測。
- 構文：`split1` は後半・前半の順、`if*` は真の枝が
  値を残して始まること、`suffix!` は複数回・定義外でも
  使えること（TWO: で1・2、トップレベルで42）を実測。
  トークン範囲：-1・0・1.5・長さ0は通り、空は `{ }`、
  `1:2:3` は長さ `f` が黙って生まれること、エラー位置は
  行末を指し原因トークンでないことを実測。
- 衛生性：`[| tmp | ... ]` を生成するマクロは書け
  demo3=15。再定義は同一語彙で止まること。文字列から
  使用側で解決する構文 `ADD-NAMED:` では使う側の
  secret（1）が捕まり結果6（解決済み形は105）を実測。
- 評価器：トークン種類ごとの失敗（文字列はワード名、
  真偽値リテラルなし）、define の欠落・再定義・
  引用内 define、prim-if の真偽値以外・枝の型違い・
  スタック不足、run 失敗時に外側束縛が戻ること
  （V{ 777 }）を実測。DEFER: の前方宣言を明記。
- amb：`amb-lazy ( seq -- elt )`、保存・復元の追跡
  （99 共通で V{100}/V{101}）、run-amb の大域状態が
  残ること（解の後に { 9 } で前の解に積まれる形）、
  解なしは空ベクタ、候補空は Backtracking failure を実測。
- コンパイラ：未知名前は `f` になり黙って消えること、
  define 含みも同様、引用の段数保持（[ [ 3 4 + ] ]）、
  `infer` で ( -- x )、非対称一致
  （10 3 - で7、3 10 - で-7、swap 含みで1）を実測。
- 法則：push-on の向き対応、Lean 定義（source 欄抜粋）、
  show の役割、`"shape" "list"` 省略でケース不合格
  （proved は不変）、prefix/unclip の unsupported 報告
  逐語、減法の法則は正しい向きで proved・逆向きで
  unproved を実測（eval-noshape/eval-prefix/
  eval-unclip/eval-sub/eval-subbad、リポジトリ直下で実行。
  語彙ルートと cwd が repo でないと prelude が
  見つからないことも確認）。
- 付録：読み込み順と除外物（eval-proof、衛生性実験）を
  明記し、確認に非対称ケース2件と核の確認3件
  （衛生性105、bad note token、未知ワード）を追加。
  付録コードを抽出して通し実行し確認出力11行と一致。

## 第6章 機械を読む（2026-12-21）

作業場所：`work/ch6/`。

- ワードを読む：square/quad コードサイズ48/48、
  `+` 5344、総称 size-of 176・方法32、
  word-optimized? t、infer ( -- x ) を実測。
  逆アセンブラは libudis86.so が無く
  「Cannot resolve C library function」で
  止まることを実測し、章に明記。
- 効果推論：bad は inferred ( x -- x x ) /
  declared ( x -- y ) でコンパイル失敗、
  word-optimized? f。my-bi 非inlineは
  「Cannot apply 'keep' to an input parameter
  of a non-inline word」で拒否。
  inline 版 quad-i は64バイト（非inline 48）。
- 引用：リテラル eq? t、curry 同士 eq? f、
  curry 実行7。呼び出し3通りの中央値
  （ワード25204567／call 26683205／直接24810936 ns）。
- 末尾呼び出し：sum-to/sum-iter 100で5050、
  sum-iter 1000000で500000500000、
  sum-to 100000は Data stack overflow。
- 割り当てとGC：room. 抜粋（nursery 2,048KB、
  tenured 196,608KB、最適化53397 blocks等）。
  curry 100万回でGC 15回、整数加算100万回で0回。
  1000音フレーズ100回で phrase-up 3回／
  total-dur 1回（状態依存を章に明記）。
- 測定：bench-median（5回中央値、inline必須）。
  加算100万回 整数22515934／浮動小数点23659720／
  有理数65465017 ns。フレーズ100回
  phrase-up 8589244／total-dur 2795273 ns。
- FFIとイメージ：c-abs（FUNCTION-ALIAS）で
  -5→5、strlen "hello"→5。image-path、
  vm-version 0.100、x86.64、linux。
  save-image を一時ファイルへ実測
  （133,139,992バイト、確認後削除）。
- 法則と証明（§6.8）：alloc-proof で
  law_transpose_length・law_join_length proved、
  transpose-case・join-case passed、他は空を実測
  （リポジトリ直下、-roots に repo と work/ch6、
  lean は elan の bin を PATH に追加）。
  型対応 zs 欠落時は全件未証明・不合格、
  errors に no Lean type for slot: zs を実測。
- 付録：machine-demo と ffi-demo を通し実行し、
  確認出力13行と一致。時間・GC回数は
  確認出力に含めない。インラインコード跨ぎ0行、
  コードフェンス78件で均衡。
- 演習 6.15〜6.17 は法則演習として未検証
  （主張なし）。他の演習も開放演習として未検証。

### 読者テスト改稿（2026-12-21）

作業場所：`work/ch6-rev/`。

- infer の仮名：`( alpha -- beta )` 宣言でも
  `[ 3 square2 ] infer` は `( -- x )` を実測（t2）。
  `word-code` 効果 `( word -- start end )` を
  `see` で確認し、`swap -` の向きを明記。
  `M\ array size-of` が方法そのものを積むことを確認。
- 逆アセンブラ：有効化は libudis86 の導入が要る旨を
  記述のみ（導入せず）。読めるはずの内容は文書・実装
  （tools.disassembler）からの読みと明記し、総称ワードの
  データ誤読の注意も文書から引用。
- my-bi inline 成功形：3 use-bi で 6/4（上から表示）、
  use-bi 80バイト、my-bi word-optimized? f を実測（t2）。
  quad-i の差16バイトの勘定は差からの読みと明記。
- §6.3 測定：測定コードと条件を本文に置き、中央値を
  3回ずつ測り直して範囲（ワード約23.8〜26.0ms、
  call 約23.5〜32.5ms、直接約23.0〜23.7ms）を実測（t4）。
  初回と2回目の値（26003646／24565949）も確認。
- 溢れの区別：sum-to 100000 は Data stack overflow、
  第1章の m 100000 は Call stack overflow を
  未捕捉表示の冒頭で実測（t6a/t6b）。
  インラインキャッシュは呼び出し地点ごとの
  振り分け結果の記憶として定義。
- collect-gc-events は tools.memory 語彙
  （vocabulary>> で確認）。big-phrase 生成形を本文に置いた。
  fixnum 境界 576460752303423487、+1 で bignum、
  境界超え加算10万回で GC 3回を実測（t5）。
- total-dur 代替：reduce 版 total-dur2 は同じ1000、
  時間 2747791 対 1505368 ns、GC は両方0回を実測（t5）。
  phrase-up 測り直し GC 4回、total-dur 0回も記録。
- 数値測定の具体形を本文に置き、ウォームアップ1回後の
  測り直し（整数約21.4ms、浮動小数点約24.2ms、
  有理数約64.1ms、蓄積値 333333+1/3）を実測（t5）。
  bench-median の読み（replicate／sort／third）を明記。
- FFI：FUNCTION-ALIAS と FUNCTION: の違い、
  LIBRARY: の論理名と libc の解決（ライブラリ表に
  登録無しでも呼べること、strlen は libc 語彙）を
  実測・実装確認（t2/t3）。image-path は形だけに
  一般化し、イメージ互換性は同じ版・CPU・OS 前提と
  範囲を明記（異環境は未試行）。
- alloc-proof 実行形を本文に置き、リポジトリ直下から
  -roots に repo と work/ch6 を加えて再実行し、
  proved 2・passed 2・他は空を再確認。
  型対応は末尾 `'` を外して引く規則を橋の実装
  （(slot-type)）で確認し、ratios' と zs の違いを明記。
  長さから比例への前提、コードサイズ再現範囲、
  付録 USING: の語彙ごとの役割（vocabulary>> で裏付け、t8）、
  誤読防止の留保を拡充。
- 付録コード（total-dur2 追加）を抽出して通し実行し
  確認出力13行と一致。インラインコード跨ぎ0行、
  コードフェンス102件で均衡。

## 第7章 実在の語彙を通す（2026-12-21）

作業場所：`work/ch7/`（demo.factor、outlet.factor、
cost.factor、rest-verify.factor、law-demo/、
law-run.factor、event.factor、opt.factor、
confirm.factor）。リポジトリ
リポジトリは読み取り専用で
使用し、変更していない（作業ツリーの変更表示は
着手前からの既存分）。

### Factor 断片

- 形式（§7.2）：主題総拍数5、rondo 長さ20・
  総拍数25・音高列、ternary 12/15、binary 16/20、
  variations 12/15、ostinato 声部総拍数 `{ 6 5 }`、
  steps 長さ12と音高列を demo.factor で実測。
- 休符・カノン（§7.3）：`2 rest-note` → `{ f 2 }`、
  `rest-note?` → `t`、canon 3声部の音高列、
  delay-by の結果を実測。
- 検証（§7.3）：`music.forms` は dependencies
  `{ "music" }`、proved 13、unproved
  `{ "law_totalDur_up" }`、passed 15、failed 空、
  errors は未証明法則の unsolved goals 表示。
  `music.forms.rest` は全欄空で errors
  `{ "no Lean type for slot: ?" }`。
- 出口（§7.4）：`theme 440 freqs` →
  `{ 440.0 495.0 550.0 660.0 }`。記譜 DSL の
  小さい楽譜を `>lilypond`、`>abc`、`>sounding`、
  `score>midi-bytes`（165バイト）へ通し、
  出力を逐語確認（outlet.factor）。
  `abc>score` のイベント模型出力（event.factor）、
  `factor-phrase` の表と番号列 `{ 0 1 0 0 0 }`
  （opt.factor）も実測。
- 解析時ワードの不在（§7.4）：音楽語彙全体で
  `SYNTAX:`/`MACRO:`/`POSTPONE` の grep が
  0件であることを確認。
- 費用（§7.6）：1000音フレーズ、5回中央値、
  3回実行の範囲。rondo 約13,000〜15,000ns、
  steps 約1,050,000〜1,400,000ns、canon
  約350,000〜500,000ns、total-dur
  約23,000〜35,000ns。コードサイズ rondo 304、
  canon 608、steps 624（cost.factor）。
- 付録確認スクリプトを抽出して通し実行し、
  確認出力13行と一致。

### 法則と証明（§7.7）

- 実験用語彙 `law-demo`（リポジトリ外）から
  `music.forms` を使い、法則3件を宣言。
  タクティクなしでは3件とも unproved、
  `law_ternary_length` はタクティク
  `simp [ternary, seq, Nat.add_assoc]` 添付で
  proved。`law_binary_totalDur` は試した
  タクティクで閉じず未証明のまま記録。
  `law_canon_length` は canon が依存の外に
  あり名前が無い旨のエラーで unproved。
- `main` を検証対象語彙に入れると
  `exactly one output slot is supported` で
  止まることを実測し、章に明記した。
- 演習 7.12〜7.14 は上記実測が裏付け。
  その他の演習は開放演習として主張なし
  （7.5 の負の delay-by 等は予測して確かめる
  形であり、章では結果を主張していない）。

### 第7章改稿（2026-12-21、読者テスト反映）

- 整形を全面修正：章題行を第1〜6章の形にし、
  空白・改行の崩れと箇条書きの潰れを解消。
  演習16件を各節末尾へ配置し、§7.9 に対応表を置いた。
  871行→1415行（改行整形を含む）。
- 実測追加（work/ch7-rev/）：ostinato 境界
  （割り切れる場合 `{ 5 5 }`、旋律空 `{ 0 0 }`、
  バス総拍数0で Division by zero）、variations へ
  効果の合わない引用で
  `Quotation's stack effect does not match call site`。
- 費用を測り直し（cost2.factor、3回）：rondo
  13,139〜21,062ns／出力3008音、steps
  1,110,443〜1,400,268ns／出力10000音、canon
  341,972〜473,319ns／出力4003音、total-dur
  20,140〜21,302ns。出力規模で割った単価を併記。
  コードサイズ 304/608/624 再確認。
- 解析時ワード不在の数え方を固定：music/ 以下
  .factor 99件に SYNTAX:/MACRO:/POSTPONE の
  grep 一致0件。
- 状態4分類を実在へ対応付け：調律文脈
  current-tonic/current-tuning は動的変数
  （with-tonic/with-tuning が with-variable）。
  walk-state 定義と初期化を本文に引用。
  大域変数の主張範囲を「変換途中の状態」に限定。
- law-demo 再実行（-roots 区切りはコロン）：
  proved 14件（law_ternary_length 追加）、
  unproved 3件、passed 15件、failed 空を再確認。
- 付録確認スクリプトを拡張（射影・>phrase・ABC入力・
  factor-phrase・unsupported・errors 件数）し、
  章から抽出して通し実行、確認出力と完全一致。
  インラインコード跨ぎ0行、コードフェンス80件で均衡。
- repo は無変更（作業ツリーの変更表示は着手前からの
  既存分）、アップロードなし。

## 前付け（2026-12-21）

- `preface.md`、`contents.md`、`appendix.md` を
  作成。目次の章・節・演習配置は chapter1〜7 の
  見出しと演習行から機械的に数えて照合した
  （演習112件、法則演習21件。第7章は §7.9 の
  対応表と一致）。
- 第1章 §1.7 の通し例未定の記述を修正。
  音楽に決まり第2章から始まること、第3章では
  休むことを明記した。
- 環境の主張を実測で確認：Factor 0.100
  （`factor-0.100/factor --version`）と
  0.102（`factor/factor --version`）の両方が
  存在し、Lean 4.35.0。付録ファイルの実行形
  （語彙名とディレクトリの対応）を小さい
  定義ファイルで通し実行し、出力一致を確認。
- 付録の報告欄・エラー索引・音楽模型の地図は
  本文の実測箇所からの要約であり、新しい
  出力の主張は置いていない。

## Factor 0.102 前提への更新（2026-12-21）

- 初稿までの実測は Factor 0.100
  （旧版は別ディレクトリに保持）
  で行った。本節の再測は Factor 0.102
  （Factor 実行ファイル、
  `Factor 0.102 x86.64`）で行い、本文・序文・
  付録を 0.102 前提に更新した。旧実測の記録は
  歴史的記録として残し、パスが指す版は本節で
  明示する。
- 壊れていた箇所は1系統：`lists.lazy` の
  `ltake` の引数順が 0.100 の
  `( n list -- result )` から 0.102 の
  `( list n -- result )` へ入れ替わった。
  第4章 §4.4 の例6件と付録2件、効果表記、
  説明文を新しい順に書き換え、版差の実例として
  0.100 の形も注記した。書き換え後の形で
  実行し、本文の出力（主題循環の先頭8音、
  篩の先頭10素数など）と一致を確認した。
- 値の差し替え（いずれも 0.102 で再測）：
  第7章 §7.6 コードサイズ `rondo` 304（不変）、
  `canon` 608→688、`steps` 624→688。
  第6章 `vm-version` は `"0.102"`、
  `save-image` は 152,932,920 バイト
  （約153MB。一時ファイルへ保存し確認後に削除）、
  `room.` 抜粋は再測値へ差し替え（tenured
  占有 127,439 KB、コードヒープ 131,068 KB／
  占有 22,831 KB 等。値は状態で変わる）、
  逆アセンブラのエラーは
  `Library: DLL" libudis86.so.0"` に
  `DlError: none` の行が付く形。第3章の
  テンソル読み込みは小さい例で30.6秒、
  付録確認で29.6秒を実測し、「30秒前後、
  負荷次第で40秒台」と条件付きで書いた。
- 序文・付録 A.1・第1章の版表記を 0.102 前提に
  更新した。あわせて前付け読者テストの指摘を
  反映：序文に音楽模型の法則例と橋の輪郭、
  リポジトリの clone と置き場所の全体像、
  Factor の導入と版の選び方、第3章の位置づけの
  理由、演習の分量感、誤読防止の集約を追加。
  付録 A.4 にも橋の輪郭を置いた。
- 全章付録の確認コードを章から抽出して
  0.102 で通し実行し、本文の確認出力と照合した。
  第1章 `chapter-demo`、第2章 `music-demo`、
  第3章 `diff-demo`、第4章 `state-demo`
  （`ltake` 書き換え後）、第5章
  `phrase-syntax`＋`lang-demo`、第6章
  `ffi-demo`＋`machine-demo`（コードサイズ
  48／48／64／176 を含む）、第7章確認
  スクリプト（リポジトリ直下で
  `-roots=$PWD`、Lean 4.35.0 を PATH に入れて
  実行。検証報告 proved 13、unproved
  `{ "law_totalDur_up" }`、passed 15、
  failed／unsupported 空、errors 1件）すべて
  確認出力と一致。
- インラインコード跨ぎ0行、コードフェンス均衡を
  編集した全ファイルで確認。repo は読み取りと
  実行のみで無変更、アップロードなし。

## 2026-12-24 追補検証（Stage A–D 反映）

環境：Factor 0.102（`factor`）、
Lean（`lean`、PATH に追加）。
リポジトリ リポジトリ直下 から `-roots=$PWD` で実行。

- 第2章 `music-proof` デモを `Option Rat` 模型へ移行して再実行：
  proved 2（`law_up_one`、`law_retro_retro`）、
  unproved `{ "law_totalDur_seq" }`、passed 2、failed 0。
  エラー行は `factor-lean-check.lean:1040:93`。
  旧形（`pitch` スロットが `Rat`）では
  `output type mismatch in word: pitch (got Option Rat, want Rat)`
  で止まることを実測した。
- 第7章：`music.forms` proved 14 / unproved 0 / passed 15、
  `music.forms.rest` proved 13 / unproved 0 / passed 15
  （music 6/8＋rest 7/7）。行数は music 109、forms 127、rest 101。
  章末確認スクリプトの期待出力（14 / `{ }` / 15 / `{ }` / `{ }` / 0）
  と一致。
- law-demo：タクティク無し proved 14・unproved 3件、
  タクティク有り proved 15・unproved 2件、passed 15。
  出力0個の `main` は名指しで止まり、複数出力ワードは
  組として翻訳できることを実測した。
- 第6章追補（SEE）：下書きの数値をスポット確認した。
  非最適化 `map-sq-n` はリスナーで64バイト・`word-optimized?` は `f`。
  ファイル実行形では再コンパイルで最適化され848バイト・`t` になる
  ことを実測し、測定経路を本文に明記した。
  最適化版 `sq` 48、`poly` 96、`map-sq` 848、`sum-seq` 752。
- FFI 目録：183ファイル走査で FFI 宣言0件。
  deploy 実測（2026-12-24、別記録から引用）：最小構成
  1,972,848バイト、音楽核入り 1,994,608バイト、起動最小約7ミリ秒。
- forms/rest 再統合は2026-12-24に実施済み（次節）。

## forms/rest 再統合（2026-12-24）

- 再統合前（実測）：`music.forms` proved 14 / passed 15、
  テスト8件、127行。`music.forms.rest` proved 13 /
  passed 15、テスト4件、101行。いずれも未証明0。
- 再統合後（実測）：`music.forms` proved 21 / unproved 0 /
  passed 22（music 6/8＋forms 15/14）、テスト12件、201行。
  `music/forms/rest/` 削除、`(ratio^)` 複製解消。
- 固定入力（canon、rondo、delay-by、ostinato）の出力は
  前後で逐語一致。全掃引1737 unit tests、0 failing
  （総数不変、スイート1つ減）。
- §7.7 法則実験を再実測：タクティク無し proved 22・
  unproved 2件（ternary、binary）・passed 22。
  `law_canon_three` はタクティク無しで proved。
  ternary にタクティクを添えると proved 23。
  既存と同名 `law_canon_length` で内容が違う宣言は
  衝突として報告され全体が止まることも実測した。
- 本文更新：第7章 §7.1・§7.2・§7.3・§7.5・§7.6・§7.7・
  付録確認スクリプト、付録 A.4・A.9。分割の経緯は
  日付付きの歴史として残した。

## 読者テスト指摘の修正（2026-12-24）

環境：Factor 0.102、Lean 4.35.0（PATH に追加）。
リポジトリと作業場所の両方を `-roots` に渡して実行。

- 第7章 §7.7 の `law-demo` 実験を再統合後の状態で再実行。
  印刷コードの法則名を叙述と合わせて `law_canon_three` に
  直した（既存の `law_canon_length` と同名で内容が違う宣言は
  衝突になるため）。タクティクなし：proved 22件
  （既存21件＋`law_canon_three`）、unproved は
  `law_ternary_length` と `law_binary_totalDur`、passed 22件。
  `law_ternary_length` にタクティクを添えた印刷コードの形：
  proved 23件、unproved は `law_binary_totalDur` のみ、
  passed 22件、failed 空。叙述・コード・件数をこの実測に
  一致させた。
- 第7章 §7.8 の手順：休符に触るワードの置き場所を、
  現在の模型（音高 `Option Rat`）では同じ語彙でよいことを
  主文とし、`music.forms.rest` への分割は
  2026-12-20〜24 の歴史として注記する形に直した。
