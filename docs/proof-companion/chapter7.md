# 第7章 実在の語彙を通す：`music.forms` の切り出し

ここまでの章では、小さなデモ語彙を中心に橋の到達範囲を見てきた。
成功例は、境界の内側に収まるよう設計された語彙である。
この章では順序を逆にする。
実在の語彙をそのまま検証にかけ、通らない理由を特定し、
通る部分を切り出して、法則とケースを維持するところまでを通す。

題材は `music.forms` である。
カノン、ロンド、三部形式、二部形式、変奏、オスティナート、
反復進行といった固定形式のフォーマッタを集めた語彙で、
第2章では `rondo` の構造的再帰を、第3章では `binary` と
`variations` のコンビネータを実例として引用した。
ただし語彙全体は検証対象にならない、と両章で述べた。
休符の音高が `f` であることが `Note` 模型に型付けできず、
依存語彙の取り込みが語彙単位であるため、
翻訳できるワードまで巻き添えになる、というのがその説明だった。

結論を先に言う。
`music.forms` の13ワードのうち8ワードは、宣言を与えれば
そのまま翻訳でき、法則8件が証明でき、差分テスト7件が合格する。
この「13分の8」は83行の1語彙での勘定であり、
一般の語彙で検証できる割合の目安ではない。
残る5ワードは休符の模型に触れるもので、
うち1ワードは翻訳の段階で止まり、残りは翻訳されても
Lean の型検査を通らない。
切り出しはまずスクラッチ上のコピーで行い、
判断材料を揃えたうえで、リポジトリの語彙自体を分割した。
休符に触れる5ワードは `music.forms.rest` へ移り、
宣言・法則・ケースは実物の `music.forms` に置かれている
（2026-12-20 に実施し、main `448458e` として公開。§7.8）。
検証は今はコピーではなく実物に対するものである。
さらに2026-12-24 に音高の模型が `Option Rat` になり、
休符側にも宣言・法則・ケースが置かれて、
実物に対して検証できるようになった。同日に再統合も実施され、
5ワードは `music.forms` へ戻り、`music.forms.rest` は削除された（§7.8）。
この章の前半は、境界があった時点の切り出しの記録として読んでほしい。

注意はこれまでの章と同じである。
証明されるのは翻訳された Lean 定義についての性質であり、
翻訳の正しさは差分テストで確かめる。
型の宣言は主張であって、誰も保証しない。
この章ではさらに、切り出しの段階では
コピーに対する検証は元の語彙に対する検証ではない、
という点が加わる。コピーが元と一致し続けることは、
誰も保証しない。その弱さが、最終的に分割を選んだ理由である。

## 7.1 出発点：そのまま検証する

まず、何も足さずに検証する。
実行はリポジトリ直下からで、Lean が PATH 上にあること、
`-roots=$PWD` でリポジトリ直下を語彙ルートに加えることは
第1章・第6章と同じである。

```factor
USING: factor.lean prettyprint assocs kernel sequences io ;
"music.forms" verify-factor-vocab
dup "dependencies" of .
dup "proved" of .
dup "unproved" of .
dup "passed" of .
dup "failed" of .
dup "unsupported" of .
"errors" of [ print ] each
```

実際の出力はこうである。

```text
{ "music" }
{ }
{ }
{ }
{ }
{ }
no Lean type for slot: ?
```

依存語彙として `music` が引き込まれている。
しかし証明済みも合格も空で、エラーは
「スロット `?` に Lean の型が無い」である。
`?` は `rest-note? ( note -- ? )` の出力スロット名である。
`music.forms` には型宣言が置かれていないため、
橋は最初のワードの出力スロットで止まる。
範囲外ワードの報告（`unsupported`）にすら届いていない。
宣言の無い語彙は、検証以前に型環境が空なのである。

では宣言を与えれば通るのか。
スクラッチの語彙ルート（例えば `~/my-root`）に
`forms-full/forms-full.factor` を置き、`forms.factor` の全文を写して、
`IN:` 行の語彙名だけを `forms-full` に変え、
`USING:` に `factor.lean.decl` を足し、
型宣言を末尾に足して検証した。
宣言の全文は次の通りである。
`music` 語彙の宣言（`note` は `Note`、`phrase` は `Phrase` など）は
依存語彙の取り込みで合流するので、ここには書かない。

```factor
LEAN-TYPES: { { "?" "Bool" } { "beats" "Rat" } { "n" "Nat" } { "k" "Nat" }
              { "delay" "Rat" } { "interval" "Rat" } { "refrain" "Phrase" }
              { "episodes" "List Phrase" } { "a" "Phrase" } { "b" "Phrase" }
              { "theme" "Phrase" } { "quots" "List (Phrase → Phrase)" }
              { "bass" "Phrase" } { "melody" "Phrase" } { "step" "Rat" }
              { "voice" "Phrase" } { "ratio^k" "Rat" } } ;
```

検証は `factor -roots=$HOME/my-root:$PWD` で起動し、
`"forms-full" verify-factor-vocab` を回す形である。
報告の要点はこうなった（実際の出力）。

```text
{ "music" }
{ "not" }
untranslatable: not on Rat (in vocabulary forms-full)
```

依存語彙、`unsupported`、エラーの順である。
第2章で述べた通り、`unsupported` に現れるのは
`rest-note?` ではなく、その本体の `not` である。
機構はこうである。
`rest-note?` の本体は `pitch not` で、
`pitch` は `music` の宣言により `Note → Rat` と型付けされる。
つまり `not` は有理数に適用されることになる。
Factor では、休符の音高 `f` に対して `not` が `t` を返し、
通常の音高（有理数）に対しては `f` を返す。
「`f` か値か」という Factor の真偽の使い方が、
ここでは休符判定そのものになっている。
しかし Lean の模型では音高は `Rat` であり、
`Rat` に対する `not` に対応する操作は無い。
橋はこれを黙って誤訳せず、
「`Rat` に対する `not` は翻訳不能」と名前を挙げて止まる。

では `rest-note?` だけを除けば通るのか。
同じコピーを `forms-norestq/forms-norestq.factor` とし、
語彙名を `forms-norestq` に変え、`rest-note?` の定義1行
（`: rest-note? ( note -- ? ) pitch not ;`）だけを消して検証した。
宣言は上の全文のままである。
今度は翻訳は最後まで進み、Lean の型検査で落ちた。
生成された定義とエラーはこうである（実際の出力、抜粋）。

```lean
def restNote (dur : Rat) : Note := ⟨ false, dur ⟩
```

```text
error: Application type mismatch: The argument
  false
has type
  Bool
but is expected to have type
  Rat
in the application
  Note.mk false
```

`rest-note` の本体 `f swap 2array` の `f` が、
Lean の `false`（`Bool`）に翻訳され、
`Note` の音高欄（`Rat`）に入れようとして型が合わない。
つまり境界は2層ある。
`rest-note?` は翻訳の段階で止まり、
`rest-note` は翻訳されても型検査を通らない。
`rest-note` を使う `delay-by`、それを使う
`(canon-voice)` と `canon` も、同じ理由で
Lean の検査の外にある。
休符に触れる5ワード——`rest-note`、`rest-note?`、
`delay-by`、`(canon-voice)`、`canon`——が境界の外側である。

もう1つの素朴な方法も試した。
スクラッチの語彙 `forms-use/forms-use.factor` から
実在の `music.forms` を `USING:` し、
`rondo` を呼ぶだけのワードを置く方法である。
ファイルの全文は次の通りである。

```factor
USING: factor.lean.decl kernel locals music music.forms sequences ;
IN: forms-use
LEAN-TYPES: { { "refrain" "Phrase" } { "episodes" "List Phrase" } } ;
:: my-rondo ( refrain episodes -- phrase ) refrain episodes rondo ;
```
依存語彙の取り込みは語彙単位なので、
`music.forms` 全体が翻訳対象になり、
宣言が無いため `no Lean type for slot: ?` で止まった。
実在のワードを呼ぶだけでは、巻き添えは避けられない。

## 7.2 棚卸し：何が入っているか

`music/forms/forms.factor` は83行、13ワードである。
内訳は次の通りである。

| ワード | 役割 | 休符に触れるか |
|---|---|---|
| `rest-note` | 休符を作る | 触れる |
| `rest-note?` | 休符かどうか | 触れる |
| `delay-by` | 休符を前置して遅らせる | 触れる |
| `rep` | フレーズの反復 | 触れない |
| `(ratio^)` | 比の冪（非公開） | 触れない |
| `(canon-voice)` | カノンの各声部（非公開） | 触れる |
| `canon` | カノン | 触れる |
| `rondo` | ロンド | 触れない |
| `ternary` | 三部形式 ABA | 触れない |
| `binary` | 二部形式 AABB | 触れない |
| `variations` | 変奏 | 触れない |
| `ostinato` | オスティナート | 触れない |
| `steps` | 反復進行 | 触れない |

入出力を行うワードは無い。
全ワードが純粋計算であり、それでも5ワードが境界の外にある。
純粋性が必要条件であって十分条件でないことの、
実在の語彙での現れである。
なお、同じリポジトリには楽譜模型の側に
`music.notation.forms`（1758行）もあり、
そちらはタプル中心の未宣言の模型である（第4章）。
この章の対象はフレーズ模型の `music.forms` の方である。

型宣言の下書きには型提案が使える。
ただし、この章の執筆中に橋の不具合を1つ見つけて直した。
経緯ごと示す（第3章 §3.5 の `apply-quot` と同じ形である）。
リポジトリ直下で次のファイルを実行すると、

```factor
USING: factor.lean io ;
"music.forms" propose-types print
```

当時は、外部ワード `pitch` の型が未知である旨の文字列を添えて、
列の範囲外アクセスで落ちた。エラー出力の冒頭は次の通りである
（当時の実際の出力）。

```text
Sequence index out of bounds
index 52
seq   "unknown word pitch; stack effect only, types unknown"
```

原因は型推論の外部ワード処理にあった。
未知の外部ワードに出会うと、橋は
「型は未知である」旨の注記文字列を作って
注記の一覧へ積むはずだったが、積む直前に
余分な `swap` があり、注記文字列と一覧が入れ替わって、
文字列の方へ要素を積もうとして落ちていた。
ファイル集合を明示する `propose-types-files` に
依存先まで含めて渡す形では落ちなかったのは、
`pitch` などが集合の内側に入って
外部ワード扱いにならなかったためであり、
不具合が隠れていただけである。
`swap` を除く修正の後は、単一語彙の形も提案を返し、
外部ワードごとに注記が付く（実際の出力、冒頭の抜粋）。

```text
! Type proposals from propose-types: review and edit before use.  Generated Lean is produced only from confirmed declarations, never from proposals directly.
! note: unknown word pitch; stack effect only, types unknown
! note: unknown word seq; stack effect only, types unknown
! note: unknown word up; stack effect only, types unknown
```

注記は呼び出し箇所ごとに付くため、同じ外部ワードの注記が
重複して並んでいた（この語彙では `seq` の注記が6回現れた）。
2026-12-24 に重複を除く処理が入り、注記は外部ワードごとに
1件になった。現在の `music.forms` 単一語彙の提案では、
注記は `pitch`、`seq`、`up`、`total-dur`、`par` の5件である
（2026-12-24 再統合後の実測）。
修正は2026年12月19日に公開リポジトリの main へ反映された
（`358693f`）。前書きの手順で取得した橋では、外部ワードを呼ぶ語彙に対する
単一語彙の `propose-types` も上の注記付きで提案を返す。
修正前の橋では、次に示すファイル集合の形が回避策であった。

ファイル集合の形は、修正後も推奨である。理由は変わった。
落ちるからではなく、依存先を含めると型の伝播が進むからである。
初稿の時点では、単一語彙の形で22スロット分の提案が出て、
外部ワードの注記が12件付いた。
依存先の `music` を含める形では26スロット分になり、
外部ワードの注記は無くなった（いずれも当時の実測）。
増えた4スロットは、依存先 `music` 側のスロットである
`base`、`factor`、`freq`、`freqs` であり、
`music.forms` 側のスロットが増えたわけではない。
現在は再統合後の語彙に対する提案であり、単一語彙で22スロット、
依存先を含むファイル集合で27スロットである（2026-12-24 実測）。
分母が4通り現れるのは、対象集合と時点が違うためである。

| 時点 | 対象集合 | スロット数 |
|---|---|---|
| 初稿（分割前） | `music.forms` 単一語彙（13ワード） | 22 |
| 初稿（分割前） | `music`＋`music.forms` ファイル集合 | 26 |
| 分割後（2026-12-20、§7.8） | `music`＋分割後の `music.forms`（8ワード）ファイル集合 | 21 |
| 再統合後（2026-12-24） | `music.forms` 単一語彙（13ワード） | 22 |
| 再統合後（2026-12-24） | `music`＋`music.forms` ファイル集合 | 27 |

単一語彙の22は分割前と再統合後で同じ13ワードに戻ったため同数であり、
ファイル集合が26から27へ増えたのは、`music` 側に `ratio/f` スロットが
加わったためである（2026-12-24 実測のスロット名一覧で確認）。
伝播の改善はむしろ型の方に現れる。単一語彙の形では
`phrase` や `theme` が `List Rat`、`melody` が証拠なしの
仮置き `Rat` であったものが、依存先を含めると
いずれも `List List Rat` になり、`episodes` は
`List Rat` から `List List List Rat` になる。

```factor
USING: factor.lean io ;
{ "music/music.factor" "music/forms/forms.factor" }
propose-types-files print
```

パスはリポジトリ直下からの相対パスである。
要点は2つある。
第一に、構造体由来のスロットは第6章で見た通り
`note` が `List Rat`、`phrase` が `List List Rat` のように
外れ、人間が `Note` / `Phrase` に直す必要がある。
第二に、休符の痕跡が提案にも現れる。
`ratio`、`dur`、`beats`、`interval`、`step` など
音高と合流するスロットには、証拠コメントの末尾に
次の注記が付いた（実際の出力、抜粋）。

```text
! AMBIGUOUS: f literal: f-or-value, check Option;
  not operand: Bool or Option (f-or-value)
```

「`f` リテラルがある。`Option` かどうか確認せよ。
`not` の被演算子である。`Bool` か `Option` か」という注記である。
型提案は宣言の代わりにはならないが、
境界がどこにあるかを証拠として指し示してはいる。
ただしこれは1つの事例で注記が当たったという話であり、
注記が無いことは `f` の混入が無いことの保証にはならない。
`?` スロットには `Bool` が提案された。
ただし前節の通り、`Bool` と宣言しても
`not on Rat` で止まる。提案が正しくても、
模型の側に受け皿が無ければ検証は通らない。

宣言の不足は、型だけではない。
法則もケースも `music.forms` には置かれていない。
テストは別ファイル `forms-tests.factor` に
単体テスト12件としてあり、ロンドの音高列や
カノンの遅延などを確かめている。
差分テストのケースは、この単体テストの入力を
非対称な値に置き換えて流用できる。

## 7.3 切り出しの設計

選択肢は3つあった。

第一に、リポジトリの語彙自体を分割すること。
休符に触れる5ワードを別語彙（例えば `music.forms.rest`）へ移し、
残りを宣言付きで検証可能にする。
これが本来の形である。
ただし、語彙名の変更は利用側の `USING:` に及び、
公開リポジトリの構造の判断になる。
この章ではまず切り出しで材料を揃え、
その後にこの第一の選択肢を実施した（§7.8）。

第二に、宣言だけを足すこと。
前節の通り、宣言を足しても `not on Rat` で止まる。
宣言は模型の不足を埋めない。

第三に、スクラッチにコピーを置き、境界の内側の
8ワードだけを取り出すこと。
この章ではこれを選んだ。
コピーは定義を逐語で写し、語彙名は `forms-carve` とした。
`music` 語彙への依存はそのまま残すので、
`music` の宣言・前置き・法則・ケースは
依存語彙の取り込みで合流する。
写したのは `rep`、`(ratio^)`、`rondo`、`ternary`、
`binary`、`variations`、`ostinato`、`steps` の8ワードで、
本体は1文字も変えていない。

この方法の弱さは最初に述べた通りである。
検証されるのはコピーであって、元の語彙ではない。
元の `rondo` が将来変わっても、コピーは古いまま
合格し続ける。コピーと元の一致は、
この章の手順では誰も保証しない。
それでも切り出しに意味があるのは、
「宣言を置けばこの8ワードは検証できる」という
事実を、リポジトリを変更せずに確定できるからである。
分割の判断に必要な材料は、ここで揃う。

休符の模型そのものを変える選択肢もある。
音高を `Option Rat` にすれば休符は `none` になり、
`rest-note?` は `none` かどうかの判定として型付けできる。
ただしそれは `music` 語彙全体の模型変更であり、
既存の法則・ケース・利用側のコードすべてに及ぶ。
後から測ったところ、これは宣言の差し替えでは済まなかった。
橋は `Note.pitch` の型を `Rat` と固定しており、
前置きだけを `Option Rat` に変えると既存の法則・ケースが後退し、
スロット宣言を変えても翻訳の段階で止まる。
`f` から `none` への翻訳、`not` の `isNone` 相当への翻訳、
Option の算術、表示形の正規化まで含む、
橋への Option 対応の追加が前提になる。
第4章で見た通り、模型の選択は人間の判断であり、
この選択肢は橋の将来課題として記録し、本章では踏み込まない。
音高に `0` のような番兵値を入れる方法は採らなかった。
Factor 側の `f` と Lean 側の `0` は表示が一致せず、
差分テストが落ちる。落ちないようにケースを書くことは、
模型のずれを隠すことになる。

## 7.4 宣言と法則とケース

切り出した語彙に置いた型宣言は次の通りである。
`music` 側の宣言と重なるスロットは書かない。

```factor
LEAN-TYPES: { { "n" "Nat" } { "k" "Nat" } { "ratio^k" "Rat" }
              { "refrain" "Phrase" } { "episodes" "List Phrase" }
              { "a" "Phrase" } { "b" "Phrase" } { "theme" "Phrase" }
              { "quots" "List (Phrase → Phrase)" }
              { "bass" "Phrase" } { "melody" "Phrase" }
              { "step" "Rat" } } ;
```

切り出した定義が呼ぶ `music` 側のワードは次の通りである。
`seq` は2フレーズの連結、`par` は2フレーズを声部として重ねること、
`up` はフレーズ全体の移調、`total-dur` は長さの合計、
`ceiling` は有理数の天井である。
これらの型宣言・前置き（`Note` / `Phrase` の模型）・法則・ケースは、
依存語彙 `music` の取り込みで供給される。
切り出し側で用意するのは、上の型宣言と、後述の法則・ケースだけである。
`n` と `k` が `Nat` であることは型提案の証拠
（反復回数、`iota` の要素）とも一致する。
`quots` は引用の列で、第3章の関数型スロットである。
出力スロットの `phrase'` や `voices` は宣言していない。
`voices` は `music` 側で宣言済みであり、
`phrase'` のようなプライム付きの出力名は、
橋が入力側の型から決める範囲で足りた（実測）。

法則は8件置いた。ワードごとに1件、
`rondo` だけ2件である。主張の Lean の命題と意味は次の通りである。

- `law_rondo_empty`：`∀ (r : Phrase), rondo r [] = r`。
  エピソードが無ければリフレインだけ。
- `law_rondo_length`：
  `∀ (r : Phrase) (es : List Phrase), (rondo r es).length = r.length * (es.length + 1) + (es.map List.length).sum`。
  長さは、リフレインの長さの（エピソード数＋1）倍と、
  各エピソードの長さの合計。
- `law_ternary_totalDur`：
  `∀ (a b : Phrase), totalDur (ternary a b) = totalDur a + totalDur b + totalDur a`。
  三部形式の総拍数は A の拍数＋B の拍数＋A の拍数。
- `law_binary_unfold`：
  `∀ (a b : Phrase), binary a b = seq (seq a a) (seq b b)`。
  AABB は AA と BB の連結。
- `law_rep_length`：
  `∀ (p : Phrase) (n : Nat), (rep p n).length = p.length * n`。
  反復の長さは元の長さの回数倍。
- `law_ostinato_voices`：
  `∀ (b m : Phrase), (ostinato b m).length = 2`。
  オスティナートは2声部。
- `law_steps_length`：
  `∀ (p : Phrase) (s : Rat) (n : Nat), (steps p s n).length = p.length * n`。
  反復進行の長さは元の長さの回数倍。
- `law_variations_length`：
  `∀ (t : Phrase) (qs : List (Phrase → Phrase)), (variations t qs).length = t.length + (qs.map (fun q => (q t).length)).sum`。
  変奏の長さは主題の長さと、各変奏の長さの合計。

まずタクティクなしで検証した。
証明できたのは `law_rondo_empty`、
`law_binary_unfold`、`law_ostinato_voices` の3件で、
残り5件は未証明に残った。
`law_rondo_length` は第2章で帰納法のタクティクを
添えて証明したものである。
残りの4件も、第6章 §6.2 の経路——報告の `output` で
未解決ゴールを確認し、生成された Lean 定義の複製でタクティクを試し、
閉じたものを `"tactic"` 欄へ戻す——で証明した。

`law_ternary_totalDur` は、依存語彙 `music` の
証明済み法則 `law_totalDur_seq` を使って閉じる。

```lean
intro a b
simp only [ternary]
rw [law_totalDur_seq, law_totalDur_seq, Rat.add_assoc]
```

依存先の法則が自分の法則の証明材料になる。
報告では依存先と自分の法則が見分けられないことは
第6章で述べたが、証明の側では名前で参照できる。

`law_rep_length` は回数についての帰納法である。

```lean
intro p n
induction n with
| zero => simp [rep]
| succ n ih =>
    simp [rep, List.replicate_succ, ih, Nat.mul_succ,
      Nat.add_comm, Nat.mul_comm]
```

`law_steps_length` は少し手間がかかった。
各反復は移調なので長さは変わらないが、
そのことを補題として切り出す必要があった。
補題 `h` と `h2` は、ゴールに残った `List.map` の形を見て、
「定数関数の map の合計」と「各要素の長さが一定であること」に
分解したものである。補題名を探したのではなく、
ゴールの形から必要な主張を切り出した。

```lean
intro p s n
have h : ∀ (l : List Nat),
    (List.map (fun _ => p.length) l).sum
      = p.length * l.length := by
  intro l
  induction l with
  | nil => simp
  | cons x xs ih => simp [ih, Nat.mul_succ, Nat.add_comm]
simp only [steps, List.length_flatten, List.map_map]
have h2 : (List.map (List.length ∘ fun x => up p (ratioPow s x))
      (List.range n))
    = List.map (fun _ => p.length) (List.range n) := by
  apply List.map_congr_left
  intro x _
  simp [up]
rw [h2, h]
simp
```

`law_variations_length` は `simp` の材料を
1つ足すことで閉じた。関数の合成 `∘` の展開である。

```lean
intro t qs
simp [variations, List.length_flatten, List.map_map,
  Function.comp_def]
```

なお `variations` の本体は `map` のラムダ式の中で
`call( a -- b )` する形であり、第3章 §3.5 の
引用型スロット直接呼び出しの不具合には当たらない。
この章の検証は、修正前の橋でも通る。
差分テストのケースは7件置いた。
単体テストの入力を基に、音高と長さが
取り違えで検出できる非対称な値に置き換えた。
例えばロンドのケースは、リフレインが
長さ2の主音1音、エピソードが長さ1の長2度と、
長さ3の長3度＋長さ1の完全5度である。

```factor
H{ { "name" "rondoPitches" }
   { "lean" "(rondo [⟨some 1, 2⟩] [[⟨some (9/8), 1⟩], [⟨some (5/4), 3⟩, ⟨some (3/2), 1⟩]]).map pitch" }
   { "factor" [ { { 1 2 } } { { { 9/8 1 } } { { 5/4 3 } { 3/2 1 } } } rondo [ pitch ] map ] } }
```

他は三部形式の長さ列、二部形式の音高列、
反復の総拍数、変奏（逆行とオクターブ上）の音高列、
オスティナートの声部ごとの総拍数、
反復進行（完全5度ずつ3回）の音高列である。

全体の報告はこうなった（実際の出力）。
検証時間は呼び出しの前後を `nano-count` で測って
約3.5秒である。

```text
{ "music" }
{
    "law_retro_retro"
    "law_transposeNote_one"
    "law_stretchNote_one"
    "law_totalDur_singleton"
    "law_totalDur_seq"
    "law_totalDur_up"
    "law_rondo_empty"
    "law_rondo_length"
    "law_ternary_totalDur"
    "law_binary_unfold"
    "law_rep_length"
    "law_ostinato_voices"
    "law_steps_length"
    "law_variations_length"
}
{ }
{
    "totalDur"
    "freqs"
    "freqsUp"
    "retroPitches"
    "augmentTotal"
    "seqTotal"
    "parTotals"
    "retroHead"
    "rondoPitches"
    "ternaryDurs"
    "binaryPitches"
    "repTotal"
    "variationsPitches"
    "ostinatoTotals"
    "stepsPitches"
}
{ }
{ }
```

依存語彙、証明済み、未証明、合格、不合格、範囲外の順である。
切り出した8ワードの法則8件はすべて証明済みに入り、
ケース7件はすべて合格した。依存先 `music` の法則6件も
証明済みで、未証明は無い。
初稿の時点では `law_totalDur_up` が未証明に残っており、
自分の法則と依存先の法則が混ざって報告されるため、
その1件を自分の未証明と読み違えないよう注意が要った。
2026-12-24 に `music` 側へタクティクが添えられ、
報告には出所を示す `law-vocabs` / `case-vocabs` 欄も付いた。
読み違えの余地は、両方の面で小さくなった。

## 7.5 保守：本体を変える

検証が習慣になるかどうかは、コードを変更したときに
報告がどう変わるかで決まる。2つの変更を試した。

第一に、本体の変更である。
`binary` の `[ 2 rep ] bi@ seq` を
`[ 3 rep ] bi@ seq` に変えた。
二部形式が AAABBB になる変更である。
報告では `law_binary_unfold` が未証明に移り、
エラーに未解決ゴールの報告が1件増えた。
一方、ケース `binaryPitches` は合格のままである。
差分テストは Factor 側と Lean 側の両方に
同じ変更が入るため、両側は一致し続ける。
本体の変更を捕まえるのは法則の方であり、
ケースは翻訳の取り違えを捕まえるものである。
この役割分担は第1章で述べた通りで、
実在の語彙でもそのまま現れた。
逆に言えば、法則を書いていないワードの
意味の変更は、報告のどこにも現れない。

第二に、宣言の陳腐化である。
`ternary` のスロット名 `a` を `x` に変え、
宣言はそのままにした。
報告はこう変わった（要点、実際の出力）。

```text
{ }
V{
    "law_rondo_empty"
    "law_rondo_length"
    "law_ternary_totalDur"
    ...
}
{ }
V{
    "rondoPitches"
    "ternaryDurs"
    ...
}
{ }
no Lean type for slot: x
```

証明済みと合格が空になり、自分の法則8件と
ケース7件が未証明・不合格の側に並び、
エラーは「スロット `x` に Lean の型が無い」である。
`V{ ... }` はベクタの表示であり、通常の `{ ... }`（配列）と
意味の違いはない。宣言の置き場の型が表示に漏れているだけである。
また、この報告では依存語彙 `music` の法則6件・ケース8件が
欄から消えている。`dependencies` 欄自体は `{ "music" }` のままだが、
翻訳の段階で止まると、報告は自分の語彙の宣言だけから組み立てられ、
依存先の法則・ケースは検証に進む前に落ちるためである（実測）。
前置き欄も空になり、翻訳欄は `f` になる。
宣言の陳腐化は、静かに通るのではなく、
検証全体を止める形で現れる。
ただし止まり方は語彙全体であり、
1スロットの名前変更が8ワード分の報告を消す。
依存語彙の取り込みが語彙単位であることと合わせて、
報告の粒度は語彙である、というのが現在の橋の性質である。

コピーの保守については、もう1つ正直に述べておく。
この章の切り出しは、元の語彙との一致を
機械的には確かめていない。
定義を逐語で写したことは作業の記録であって、
検査の結果ではない。
リポジトリ側で分割すれば、コピーは不要になり、
この問題は消える。実際、分割を実施したことで
この問題は消えた（§7.8）。分割するまでの切り出しは
「検証できることの証明」であって
「検証し続けていること」ではなかった。

## 7.6 勘定：何が検証できて、何が残るか

勘定をまとめる。

- 語彙全体：13ワード（公開11、非公開2）、83行。
  非公開は `<PRIVATE` の中にある `(ratio^)` と `(canon-voice)` の2件で、
  `delay-by` は公開ワードである（HELP 記事もある）。
- 切り出し：8ワード（公開7、非公開1）。
  ワード数では13分の8、公開ワードでは11分の7である。
  この割合はこの語彙での勘定であり、一般の目安ではない。
- 法則：8件、すべて証明済み（標準公理のみ）。
  うちタクティクなしで閉じたもの3件、
  タクティクを添えたもの5件（帰納法3件を含む）。
- ケース：7件、すべて合格。
- 検証時間：約3.5秒（依存語彙 `music` の
  法則6件・ケース8件を含む）。
- 宣言と法則とケースの分量：切り出しファイルは92行で、
  うち定義の写しが約30行、宣言・法則・ケースが残りである。

行数の3つの数字は対象が違う。83行は初稿時点の
`music/forms/forms.factor` 全体（13ワード、宣言・法則・ケースなし）、
92行は切り出しファイル（8ワードの定義の写しに宣言・法則8件・
ケース7件を足したもの）である。現在の再統合後の
`music/forms/forms.factor` は201行で、内訳は見出しコメントと
`USING:`/`IN:` が36行、型宣言14行、13ワードの定義と節コメントが
57行、法則15件とケース14件が94行である（2026-12-24 実測）。
ワードが減っても宣言と法則とケースを足せば行数は増える。

残る5ワードは休符の模型に触れるものである。
`canon` は音楽的にはこの語彙の目玉の1つであり、
それが検証の外にあることは、勘定として重い。
カノンの声部は遅延、すなわち休符の前置で作られるため、
休符の模型が決まらない限り検証には入らない。
——というのが初稿時点の勘定である。2026-12-24 に模型が
決まり、5ワードは検証の内側に入った（§7.8）。
楽譜模型の `music.notation.forms`（1758行）と
ABC 解析も、この章の範囲外のままである。
そちらはタプルの模型が未宣言であり（第4章）、
切り出し以前に模型の宣言が要る。

法則の強さについても勘定しておく。
証明した8件は、長さと総拍数と展開の法則である。
「ロンドのリフレインが正しい位置に現れる」
「変奏が主題の変奏である」といった
音楽的な意図そのものは、法則には入っていない。
長さの法則は構造の骨格を固定するが、
中身の正しさはケースの有限個の入力で見ているだけである。
どの法則を述べるかが保証の範囲を決めることは
第6章で述べた通りで、実在の語彙でも同じである。

## 7.7 読者が回す

切り出しファイルの全文を置く。
リポジトリ直下に `forms-carve/forms-carve.factor` として置き、
`music` 語彙が引ける状態で検証する。
定義部分は `music.forms` からの逐語の写しである。

```factor
USING: arrays combinators factor.lean.decl kernel locals math
    math.functions music sequences ;
IN: forms-carve

LEAN-TYPES: { { "n" "Nat" } { "k" "Nat" } { "ratio^k" "Rat" }
              { "refrain" "Phrase" } { "episodes" "List Phrase" }
              { "a" "Phrase" } { "b" "Phrase" } { "theme" "Phrase" }
              { "quots" "List (Phrase → Phrase)" }
              { "bass" "Phrase" } { "melody" "Phrase" }
              { "step" "Rat" } } ;

:: rep ( phrase n -- phrase' )
    n [ phrase ] replicate concat ;

<PRIVATE
: (ratio^) ( ratio k -- ratio^k )
    swap <array> 1 [ * ] reduce ;
PRIVATE>

:: rondo ( refrain episodes -- phrase )
    episodes empty? [ refrain ]
    [ refrain episodes first seq
      refrain episodes rest rondo seq ] if ;

:: ternary ( a b -- phrase )
    a b seq a seq ;

: binary ( a b -- phrase )
    [ 2 rep ] bi@ seq ;

:: variations ( theme quots -- phrase )
    theme 1array quots [ theme swap call( a -- b ) ] map append concat ;

:: ostinato ( bass melody -- voices )
    bass melody total-dur bass total-dur / ceiling rep melody par ;

:: steps ( phrase step n -- phrase' )
    n <iota> [ phrase swap step swap (ratio^) up ] map concat ;
```

法則とケースは §7.4 で述べた8件と7件である。
タクティクは文字列として添える。全文は次の通りである。

```factor
LAWS: {
  H{ { "name" "law_rondo_empty" }
     { "statement" "∀ (r : Phrase), rondo r [] = r" } }
  H{ { "name" "law_rondo_length" }
     { "statement" "∀ (r : Phrase) (es : List Phrase), (rondo r es).length = r.length * (es.length + 1) + (es.map List.length).sum" }
     { "tactic" "intro r es\n  induction es with\n  | nil => simp [rondo, seq]\n  | cons e es ih => simp [rondo, seq, ih, Nat.mul_succ, Nat.succ_mul]; omega" } }
  H{ { "name" "law_ternary_totalDur" }
     { "statement" "∀ (a b : Phrase), totalDur (ternary a b) = totalDur a + totalDur b + totalDur a" }
     { "tactic" "intro a b\n  simp only [ternary]\n  rw [law_totalDur_seq, law_totalDur_seq, Rat.add_assoc]" } }
  H{ { "name" "law_binary_unfold" }
     { "statement" "∀ (a b : Phrase), binary a b = seq (seq a a) (seq b b)" } }
  H{ { "name" "law_rep_length" }
     { "statement" "∀ (p : Phrase) (n : Nat), (rep p n).length = p.length * n" }
     { "tactic" "intro p n\n  induction n with\n  | zero => simp [rep]\n  | succ n ih => simp [rep, List.replicate_succ, ih, Nat.mul_succ, Nat.add_comm, Nat.mul_comm]" } }
  H{ { "name" "law_ostinato_voices" }
     { "statement" "∀ (b m : Phrase), (ostinato b m).length = 2" } }
  H{ { "name" "law_steps_length" }
     { "statement" "∀ (p : Phrase) (s : Rat) (n : Nat), (steps p s n).length = p.length * n" }
     { "tactic" "intro p s n\n  have h : ∀ (l : List Nat), (List.map (fun _ => p.length) l).sum = p.length * l.length := by\n    intro l\n    induction l with\n    | nil => simp\n    | cons x xs ih => simp [ih, Nat.mul_succ, Nat.add_comm]\n  simp only [steps, List.length_flatten, List.map_map]\n  have h2 : (List.map (List.length ∘ fun x => up p (ratioPow s x)) (List.range n))\n      = List.map (fun _ => p.length) (List.range n) := by\n    apply List.map_congr_left\n    intro x _\n    simp [up]\n  rw [h2, h]\n  simp" } }
  H{ { "name" "law_variations_length" }
     { "statement" "∀ (t : Phrase) (qs : List (Phrase → Phrase)), (variations t qs).length = t.length + (qs.map (fun q => (q t).length)).sum" }
     { "tactic" "intro t qs\n  simp [variations, List.length_flatten, List.map_map, Function.comp_def]" } }
} ;

CASES: {
  H{ { "name" "rondoPitches" }
     { "lean" "(rondo [⟨some 1, 2⟩] [[⟨some (9/8), 1⟩], [⟨some (5/4), 3⟩, ⟨some (3/2), 1⟩]]).map pitch" }
     { "factor" [ { { 1 2 } } { { { 9/8 1 } } { { 5/4 3 } { 3/2 1 } } } rondo [ pitch ] map ] } }
  H{ { "name" "ternaryDurs" }
     { "lean" "(ternary [⟨some 1, 2⟩, ⟨some (9/8), 1⟩] [⟨some (5/4), 3⟩]).map dur" }
     { "factor" [ { { 1 2 } { 9/8 1 } } { { 5/4 3 } } ternary [ dur ] map ] } }
  H{ { "name" "binaryPitches" }
     { "lean" "(binary [⟨some 1, 2⟩] [⟨some (9/8), 1⟩, ⟨some (5/4), 1⟩]).map pitch" }
     { "factor" [ { { 1 2 } } { { 9/8 1 } { 5/4 1 } } binary [ pitch ] map ] } }
  H{ { "name" "repTotal" }
     { "lean" "totalDur (rep [⟨some 1, 2⟩, ⟨some (9/8), 1⟩] 3)" }
     { "factor" [ { { 1 2 } { 9/8 1 } } 3 rep total-dur ] } }
  H{ { "name" "variationsPitches" }
     { "lean" "(variations [⟨some 1, 2⟩, ⟨some (5/4), 1⟩] [retro, fun p => up p 2]).map pitch" }
     { "factor" [ { { 1 2 } { 5/4 1 } } { [ retro ] [ 2 up ] } variations [ pitch ] map ] } }
  H{ { "name" "ostinatoTotals" }
     { "lean" "(ostinato [⟨some 1, 2⟩] [⟨some 1, 5⟩, ⟨some (9/8), 1⟩]).map totalDur" }
     { "shape" "list" }
     { "factor" [ { { 1 2 } } { { 1 5 } { 9/8 1 } } ostinato [ total-dur ] map ] } }
  H{ { "name" "stepsPitches" }
     { "lean" "(steps [⟨some 1, 2⟩, ⟨some (5/4), 1⟩] (3/2) 3).map pitch" }
     { "factor" [ { { 1 2 } { 5/4 1 } } 3/2 3 steps [ pitch ] map ] } }
} ;
```

検証は語彙名で行う。

```factor
USING: factor.lean prettyprint assocs kernel sequences io ;
"forms-carve" verify-factor-vocab
dup "proved" of .
dup "unproved" of .
dup "passed" of .
dup "failed" of .
dup "unsupported" of .
"errors" of [ print ] each
```

自分の語彙で同じことをするための手順を、
この事例から蒸留しておく。
これは83行の1語彙から得た手順であり、
大きな語彙やタプル中心の語彙で同じ費用で済むとは限らない。

1. まずそのまま検証し、報告を読む。
   宣言が無ければ、最初の未宣言スロットで止まる。
2. 型提案を、依存先を含めたファイル集合で回し、
   証拠コメントを読む。依存先を含めるのは、
   型の伝播が進んで提案の精度が上がるためである。
   `AMBIGUOUS` の注記は境界の候補である。
3. 宣言を足して再度検証し、`unsupported` と
   エラーの名前から、境界の外のワードを特定する。
   翻訳で止まるものと、型検査で落ちるものは区別する。
4. 境界の内側のワードを切り出す。
   リポジトリを分割できるならそれが本来の形であり、
   できない場合はコピーで確定し、分割の判断材料にする。
   本事例では判断材料が揃った後に分割を実施した。
5. 法則はワードごとに1件から始める。
   長さ・総量・展開の法則は書きやすく、
   本体の変更を捕まえる。
6. ケースは既存の単体テストの入力を流用し、
   取り違えが検出できる非対称な値にする。
7. 本体を1箇所変えて、報告の変化を確認する。
   法則が捕まえる変更と、捕まえない変更を区別する。
8. 勘定を記録する。何ワード中何ワードが検証でき、
   何がなぜ外にあるかを、成功例と同じ重さで残す。

## 7.8 その後：分割の実施

切り出しで判断材料が揃った後、第一の選択肢を実施した。
2026-12-20、`music.forms` は検証済みの8ワードと
宣言・法則8件・ケース7件を持ち、休符に触れる5ワード
（`rest-note`、`rest-note?`、`delay-by`、`(canon-voice)`、`canon`）は
新規語彙 `music.forms.rest` へ移った。docs とテストも分割し、
main `448458e` として公開されている。
`music.forms` を実際に import していたのはテスト1ファイルだけで、
破壊面は docs・テスト・README の言及に限られた。
分割の前後で `canon`、`rondo`、`delay-by`、`ostinato` の
固定入力に対する出力は逐語で一致し、全テスト掃引も同数で通った。

非公開の `(ratio^)` は、検証側の `steps` と rest 側の
`(canon-voice)` の両方が使う。公開化して rest 側が
`music.forms` を使う形もあったが、3行の純粋な補助ワードの
複製を選んだ。rest 側が検証済み語彙とその Lean 宣言依存を
引き込まず、独立していられるためである。
複製である旨は両側のコメントに明記してある。

実物の `music.forms` に対する検証は、依存先 `music` の分を含めて
proved 13件（music 5件＋forms 8件）、passed 15件、
未証明は依存先の `law_totalDur_up` のみ、
failed と unsupported は空であった（分割直後の実測）。
現在の報告は §7.8 の追記に置く。
§7.7 の切り出しファイルは、分割前の再現手順としてそのまま残す。
今はリポジトリ直下で `"music.forms" verify-factor-vocab` と
回すだけで、同じ報告が実物に対して得られる。
本体を変更すれば法則が捕まえる保守実験も、
コピーではなく日常の報告になった。

型提案の勘定も変わった。分割後の語彙集合では
21スロット（分母の推移は §7.2 の表）中10スロットが宣言と完全一致し、
外れ11件は構造体由来である（橋のテストに固定してある）。
休符ワードのスロットが rest 側へ移った分だけ分母が減っている。

残るのは `canon` を含む5ワードと、それを入れるための
`Option Rat` 模型である。§7.3 で述べた通り、それは宣言の
差し替えではなく橋への Option 対応の追加であり、
将来課題として記録してあった。分割は、その判断を
先送りしながら検証を実物に付ける形である。

2026-12-24 に、その将来課題が実施された。
音高の模型は `Option Rat` になり、`f` は `none`、
`rest-note?` の `not` は「`none` か」の判定、移調は
`Option.map` として翻訳される。`music.forms.rest` には
宣言と法則7件・ケース7件が置かれ、依存先 `music` の分を
含めて proved 13件（music 6件＋rest 7件）、passed 15件
（music 8件＋rest 7件）、未証明・不合格・範囲外は空である
（実測）。`music.forms` の側も proved 14件（music 6件＋
forms 8件）、passed 15件、未証明は空になった。
`law_totalDur_up` へのタクティク添付も同日に行われた。
休符の法則には、休符を移調しても休符のままであること、
遅延で総拍数が遅延分だけ増えること、カノンの声部数が
声部数に一致することなどが含まれる。
証明されるのは翻訳された定義についての性質であり、
ケースは有限個である、という留保は変わらない。

分割の後始末も同日に実施された。5ワードを `music.forms` へ
戻す再統合により語彙は1つに戻り、`(ratio^)` の複製は解消し、
`music.forms.rest` は削除された。利用側の `USING:` と
docs・テストの分割も戻してある。再統合後の `music.forms` は、
依存先 `music` の分を含めて proved 21件（music 6件＋
forms 15件）、passed 22件（music 8件＋forms 14件）、
未証明・不合格・範囲外は空である（実測）。固定入力に対する
`canon`、`rondo`、`delay-by`、`ostinato` の出力は再統合の
前後で逐語で一致した。境界が消えたことと、境界に合わせて
作った構造を戻すことは別の判断であり、後者は
利用側の参照を全数洗い直す作業として行われた。

実在の語彙を通す作業は、デモ語彙の作業と
道具の上では同じだった。違ったのは、
境界が模型の選択（休符をどう表すか）に
根を持っていたことと、切り出しの置き場所が
プログラムの構造の判断になったことである。
橋はその判断を代行しない。
判断に必要な材料——どこで止まるか、
何が通るか、費用はどれだけか——を
報告として出すところまでが、橋の仕事である。

本書を通して見てきたのは、その材料の読み方である。
スタック効果宣言に型の対応を与えれば証明はその内側で閉じること、
翻訳の正しさは差分テストで確かめること、
宣言と模型は主張であって誰も保証しないこと。
境界は成功例と同じ重さで報告され、
未証明と翻訳不能は成果物の一部として残る。
実在の語彙でも、デモでも、AI との協働でも、形は同じである。
候補を検査の内側に置き、判断を人間に残すこと。
それが、定義のそばで検証する習慣の実体である。
