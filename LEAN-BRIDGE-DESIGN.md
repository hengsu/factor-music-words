# 構想：Factor ワードを Lean に自動変換・検証するワード `factor.lean`

状態： Stage 1 実装済み（2026-12-02、`factor.lean` ボキャブラリ）。
music.factor の全13ワードが変換でき、生成 Lean は型検査を通り、
計算値が手書き版 MusicWords.lean と一致することを確認した。
Stage 2 実装済み（2026-12-03）：シャッフル語一式、比較・min/max/mod、
filter、length/rest/nth/cons/empty?、if/when/unless（両分岐を同じ
スタックで実行し、形の一致を要求。異なる値は ite 式になる）、
bi/bi@/cleave/compose、List 型を通じた要素型の伝播を追加。
合成ワード24個の生成定義を Lean で型検査＋#eval 全件一致で検証。
Stage 3 実装済み（2026-12-03）：L1 仕様検証。`lean-check`（Lean を
サブプロセス実行してエラー行を返す）と `verify-factor-word` /
`verify-factor-file`（定理生成＋戦術パレット＋#print axioms による
sorryAx 検査）を追加。music の法則6件で検証：パレットのみで3件
（retro_retro、transpose/stretch の単位法則）、仕様側の戦術で2件
（totalDur の singleton と append 法則）、残り1件（totalDur の up
不変性）は未証明として正直に報告された。
Stage 4 実装済み（2026-12-03）：L2 差分テスト。`diff-test-word` /
`diff-test-file` が同じ入力を Factor 原版と生成 Lean 定義の両方で
実行し、正準形（有理数は n/d、2要素の数配列は音符 ⟨r, d⟩、2要素
リストには "shape" ヒント）で比較する。music 8件＋Stage 2 合成
4件の全ケース一致。freqs のように >float を通るワードは Factor 側が
float になるため、10進表示経由の有理数として比較する（10進で
厳密な値のときだけ一致する、という正直な仕様）。
Stage 5 実装済み（2026-12-03）：music.forms / music.optimize の
部分集合へ拡張。replicate/concat/<iota>/<array>/member?/suffix/
index/not、真偽リテラル、1array、関数型ローカルへの call、
`call( a -- b )` 注釈の処理、private ボキャブラリのワードを本文の
パース経路に含める処理、複数ファイルを1つのワード表で変換する
`factor-files>lean` と `diff-test-files` を追加。分類結果：
forms は14語中11語が変換可能（rest-note? は休符表現（pitch に f）
のため対象外、rondo は再帰として設計どおり報告、ostinato は
有理数の天井が core Lean に無いため対象外）。ただし rest-note に
依存する delay-by/canon は生成 Lean が型検査を通らないため
Lean 検査対象からは外す。optimize は segments/factor-phrase が
使う group（core Lean に相当なし）と IO 系 emit ワードが対象外で、
(adjoin-distinct)/(distinct)/expand-phrase が変換可能。検証：
forms 部分集合6件＋optimize 2件の差分テストが全件一致し、
`factor-files>lean` の出力が結合ファイルの変換と一致することを確認。
以上で Stage 1–5 の全工程が完了した。
前提実験： `~/workspace/tools/lean-study/MusicWords.lean`（music ボキャブラリの
手作業による Lean 移植と法則証明）。本構想は、その手作業を自動化する道具の設計。

## 1. 目的と割り切り

- 入力： Factor ワード定義の**文字列**（例は §8）。
- 出力： 等価な Lean 定義＋検証レポート。
- 対象は Factor 全体ではない。動的型付け・総称ワード・継続・FFI・IO を含む
  ワードは変換不能として**検出して報告する**。「型付き部分集合」の中でのみ
  自動変換と検証を行う。これが成立する理由は、このプロジェクトの規約
  （BeautifulFactor）で全ワードにスタック効果宣言が必須であり、効果宣言が
  変換の骨格（入力の個数と出力の個数）を与えるからである。

## 2. 全体構成（パイプライン）

```
文字列
 → (1) 構文解析      Factor 自身のパーサ parse-lines（core/parser）で quotation 化
 → (2) 効果の取得    宣言されたスタック効果、無ければ stack-checker の infer
 → (3) 型付け        型環境（§5）でスタック各スロットに型を割り当てる
 → (4) 式生成        記号的スタック実行（§4）で Lean の式（AST）を組み立てる
 → (5) ファイル生成  型・前文（Note/Phrase 等の対応定義）付き .lean を書く
 → (6) 検証          io.launcher の run-process で lean を実行（§6）
 → (7) レポート      連想配列で結果を返す
```

各段は失敗を握り潰さず、どの段で・どのトークンで失敗したかをレポートに残す。

## 3. ワード API（案）

ボキャブラリ名は `factor.lean`（将来は music 専用でなく汎用にする）。

| ワード | 効果 | 役割 |
|---|---|---|
| `word-source>quotation` | `( string -- quot effect )` | parse-lines＋効果取得 |
| `factor>lean` | `( string type-env -- lean-string )` | 純粋変換（ファイル IO なし） |
| `factor>lean-file` | `( string type-env path -- )` | 変換して .lean ファイルへ |
| `lean-check` | `( lean-string -- errors )` | lean をサブプロセス実行し、エラー行を返す |
| `verify-factor-word` | `( string type-env spec -- report )` | 変換＋検証（§6）まで一括 |

`spec` は検証仕様（§6 の L1 で使う Lean 命題の文字列、省略可）。
`report` は連想配列：`{ "translation" ... "lean-errors" ... "proved" ...
"tests" ... "untranslatable" ... }`。

## 4. 変換の核：記号的スタック実行

スタックは「Lean 式の小さな AST（lit / var / app / lambda / if）」の列として
保持し、Factor のトークンを1つずつ「実行」してスタックを変形させる。

- **リテラル** → その Lean 表記を push（有理数 `9/8` → `(9/8 : Rat)` 等）。
- **既知ワード** → テンプレート表を引く。例：`+` は2つ pop して `(a + b)` を
  push、`append` は `List.append`、`reverse` は `List.reverse`、
  自ボキャブラリの既変換ワードはその Lean 名を関数として参照する。
- **シャッフル語**（dup drop swap over nip tuck rot -rot pick 2dup 等）→
  記号スタックの並べ替え・複製・削除。そのまま正確に処理でき、式は増えない。
- **quotation `[ ... ]`** → 中を「新しい入力変数を1つ受け取る」前提で再帰的に
  実行し、λ式にする（map/reduce 等の引数として使うため）。複数入力を取る
  quotation は効果から入力数が分かる。
- **コンビネータ** → 専用規則。`map` は quotation と seq を pop して
  `List.map f xs`、`reduce` は初期値と quotation から `List.foldl`、
  `curry` は部分適用、`if` は条件と2つの quotation を pop して `ite` にし、
  **両分岐を同じ初期スタックで実行して結果スタックの形が一致することを要求**
  する（不一致はエラー）。
- **`::` ローカル** → 入力バインドは Lean の引数名にそのまま使い、本文中の
  参照は変数参照として処理する（単純な形のみ。第1段階では「ローカルへの
  代入なし・スタック操作と混ざらない」ケースを対象）。
- **終了条件**： 本文を全部処理した時点で記号スタックの高さと型が宣言効果の
  出力と一致すること。一致しなければ変換エラー（これ自体が静的検査になる）。

生成される定義の形：

```
def <名前> (x1 : T1) (x2 : T2) : Tout := <最終スタックの式>
```

## 5. 型付け

スタック効果は個数しか与えないので、型は**型環境**で補う。

- 型環境は「スロット名 → Lean 型」の対応表。プロジェクト既定を用意する：
  music では `note → Note`、`phrase → Phrase`（= List Note）、
  `ratio / dur / base → Rat`、`voices → List Phrase`。
- テンプレート表の各項目は入出力の型も持ち、記号実行中に型検査する。
  不一致は Lean に投げる前に Factor 側で報告できる。
- 第2段階の拡張： `map`/`reduce` の使用箇所から `List α` の α を伝播させる
  単純な単一化を入れ、型環境の手書きを減らす。

## 6. 「検証」の3層

検証を1つの意味に限定せず、強さの違う3層に分ける。

- **L0 整合性検証**： 生成した Lean が型検査を通ること。Factor ワードが
  型付き部分集合の中で整合している（スタック効果と型が両立する）ことの
  証明になる。最小ラインの「検証」。
- **L1 性質検証**： ユーザーが仕様（Lean 命題）を添える。例：
  `totalDur (seqP a b) = totalDur a + totalDur b`。ツールは定理文を生成し、
  戦術パレット（`rfl` → `decide`（Nat 等のみ有効）→ `simp` → 帰納法の
  骨格生成）を順に試して、成功／失敗を報告する。失敗時は `sorry` 付きの
  雛形ファイルを残し、`#print axioms` で `sorryAx` の混入を検出する。
  **正直な限界**： 一般の性質の自動証明はできない。実用線は「定理文の
  自動生成＋単純なものの自動証明＋残りは手作業の出発点を用意すること」。
- **L2 差分テスト（differential testing）**： テスト入力を Factor 側の
  元ワードと Lean 側の生成定義（#eval）の両方で実行し、出力を比較する。
  入力はユーザーの具体例＋型ごとの生成器（Rat の小さい分数、Phrase の
  短いランダム列など）。変換器自体が未検証のプログラムである以上、
  変換の正しさの担保は主にここが担う。

## 7. 対象部分集合（第1段階）

- リテラル： 整数・有理数・真理値、配列 `{ }`（→ List）、quotation `[ ]`。
- 算術・比較： `+ - * / mod < <= > >= =`、`min max`。
- シーケンス： `map each reduce filter append reverse length nth first
  rest cons empty?` 等の頻出語。
- コンビネータ： `call if when unless curry compose dip keep bi cleave`。
- シャッフル： 主要なもの一式。
- ローカル： `::` の単純形。
- 対象外（検出して報告）： 再帰（構造的再帰は第2段階）、総称ワードと
  メソッド、IO と FFI、継続、動的変数、エラー処理。
  `>float` のような型変換は原則対象外だが、`freq-of` のために
  「有理数のまま」モード（変換を恒等として扱う指定）を型環境側に用意する。

## 8. 実例：music.factor を通す

入力（文字列）：

```factor
: total-dur ( phrase -- dur ) 0 [ dur + ] reduce ;
```

記号スタックの変化（型環境： phrase → Phrase）：

1. 入力 `p : Phrase` を push
2. `0` → `0 : Rat` を push
3. `[ dur + ]` → λ式 `fun acc n => acc + n.dur` を push
   （n : Note の dur 参照はプロジェクト定義の射影として解決）
4. `reduce` → `List.foldl (fun acc n => acc + n.dur) 0 p` が残る
5. 出力は1つで効果と一致 → 定義を生成

生成 Lean（今回の手書き版 MusicWords.lean の定義と一致する形）：

```lean
def totalDur (p : Phrase) : Rat := p.foldl (fun acc n => acc + n.dur) 0
```

同様に `seq`（append）、`par`（List Phrase を返す）、`up` / `augment`
（curry＋map）、`retro`（reverse）、`freqs`（curry＋map）は第1段階の
部分集合で変換できる見込み。一方 `examples/` の `main` は IO を含むため
対象外として報告されるのが正しい動作になる。

## 9. 変換の正しさへの担保

変換器は未検証のプログラムであり、その前提で設計する。

- 担保の主役は L2 差分テストと L0 型検査。
- 変換規則表は小さく保ち、人が全件レビューできる規模にする。
- 代替案も記録しておく： 変換器の核を Lean 側に置き（Factor は文字列の
  受け渡しと整形だけ）、変換規則自体を Lean で書いて性質を証明する案。
  実装は重くなるが「検証する道具自体の検証」に近づく。第1段階は Factor 側
  実装で始め、必要なら移行する。

## 10. ロードマップと規模感

| 段階 | 内容 | 規模感 |
|---|---|---|
| Stage 1 | パーサ接続＋記号スタック実行＋テンプレート表。music.factor の全ワード変換が目標 | Factor 側 600–900 行＋テスト |
| Stage 2 | if/keep/bi 等の拡充、`::` ローカル、型伝播 | 300–500 行 |
| Stage 3 | L1 仕様検証（定理生成＋戦術パレット＋公理検査） | 200–400 行 |
| Stage 4 | L2 差分テスト（生成器＋両側実行＋比較） | 300–500 行 |
| Stage 5 | music.forms / music.optimize の部分集合へ拡張 | 対象ワード次第 |

## 11. リスク・未決事項

- `parse-lines` は実行可能な quotation を返すため、未知ワードや USING の
  扱いに注意が要る（変換専用の語彙環境で解析する）。
- 有理数リテラルやワード名の表記変換（ハイフン → Lean 名の規則、
  例： `total-dur → totalDur`）を名前対応表で管理する。
- 再帰ワードの停止性： Lean は停止性証明を要求する。リストに対する
  構造的再帰のパターンだけ自動対応し、それ以外は「手作業が必要」と
  報告する。
- lean の起動は1回数秒かかる。検証はファイル単位にまとめて1回で済ます。
- 生成コードの可読性： 人が読んで直せる形（インデント、名前の保持）を
  保つ。生成物は「使い捨て」ではなくプロジェクトの資産として残す前提。
