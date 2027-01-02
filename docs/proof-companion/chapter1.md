# 第1章 最初の例：スタック効果が型になる

Factor プログラムについて、機械で証明できるだろうか。
この本の答えは、条件付きで「できる」である。
純粋計算の部分集合——入出力も破壊的変更も含まないワード——については、
定義が Lean 4 へ機械的に翻訳でき、その性質を定理として証明できる。
そして証明の型は、プログラマが既に書いているスタック効果宣言から来る。
ただし正確に言えば、証明されるのは翻訳された Lean 定義についての性質である。
翻訳自体が Factor の意味と合っているかは、有限個の入力で両側を実行して
比べる差分テストで確かめる。証明と差分テストの両輪が、この本の方法である。
なお、純粋であることは必要条件であって十分条件ではない。
翻訳できるのは純粋計算の中でも、橋が扱える形（構造的再帰など）に
限られる（§1.7）。また、型の宣言や模型自体の正しさは誰も保証しない。
その注意は §1.2 で述べる。

Haskell の入門書では、関数定義が等式に見えることが出発点になる。
Factor では順序が逆である。型——スタック効果——が先にあり、
証明はその内側で閉じる。BeautifulFactor（Factor の書き方の指針で、
全ワードへの効果宣言を要求する）の「全ワードに効果宣言を書く」
という習慣は、読みやすさのためだけではなく、証明可能性の前提でもある。
この章では、実在の音楽語彙から数ワードを取り、翻訳と証明を通して見る。
最後に、証明できないものも正直に示す。

読解の前提は Factor が書けることだけである。証明支援系の経験は要らない。
Lean の構文は、現れるたびに説明するよう努めたが、後半では説明なしに
現れる構文も残っている。実習の前提（環境の準備）は前書きにまとめた。

## 1.1 例：音符とフレーズ

題材は `factor-music-words` リポジトリの `music` 語彙である。
音符は `{ 音高比 長さ }` という2要素の配列で、長さは正確な有理数、
音高比は有理数か、休符を表す `f` である（§1.5）。
音高比は周波数比で、1 が主音、5/4 が純正長三度、3/2 が完全五度、
2 がオクターブを表す。フレーズは音符の配列である。

中心になる定義はこれだけである（ファイル `music/music.factor` から原文のまま）。

```factor
: note ( ratio dur -- note ) 2array ;
: pitch ( note -- ratio/f ) first ;
: dur ( note -- dur ) second ;

:: transpose-note ( note ratio -- note' )
    note pitch ratio * note dur 2array ;

! up: transpose a whole phrase by a frequency ratio.
: up ( phrase ratio -- phrase' ) [ transpose-note ] curry map ;

! retro: play a phrase backwards (retrograde).
: retro ( phrase -- phrase' ) reverse ;

: total-dur ( phrase -- dur ) 0 [ dur + ] reduce ;
```

`transpose-note` は音高比に比を掛ける。`up` はフレーズ全体を移調し、
`retro` は逆行（後ろから演奏）にする。`total-dur` は長さの合計である。
`::` は入力に名前を付けるローカル形式で、`transpose-note` は `note` を
2回使うためこちらで書かれている。他のワードはスタックのまま書けるので
通常の `:` である。`curry` は値を引用に固定し（`up` では移調比を固定して
各音符に適用する）、`reduce` は初期値から畳み込む。
実際に動かすとこうなる（`dup` はスタック頂上の複製、`.` は表示である）。
主音から始まる4音のフレーズを完全五度上げ、
逆行させ、総長を求めた結果である。

```factor
{ { 1 1 } { 9/8 1 } { 5/4 1 } { 1 1 } } dup 3/2 up .
! => { { 1+1/2 1 } { 1+11/16 1 } { 1+7/8 1 } { 1+1/2 1 } }
{ { 1 1 } { 9/8 1 } { 5/4 1 } { 1 1 } } retro .
! => { { 1 1 } { 1+1/4 1 } { 1+1/8 1 } { 1 1 } }
{ { 1 1 } { 9/8 1 } { 5/4 1 } { 1 1 } } total-dur .
! => 4
```

（Factor は有理数を帯分数で表示することがある。`1+1/2` は 3/2 である。）

ここで問いを立てる。移調は本当に「比を掛ける」だけだろうか。
1倍の移調は何も変えないか。2回の移調は、比の積による1回の移調と
同じか。逆行を2回行えば元に戻るか。どれも自明に見える。
しかし「自明に見える」ことと「機械が確かめた」ことは違う。
後者を得るのがこの本の主題である。

## 1.2 スタック効果が型になる

Lean 側で音符は構造体として表す。これは翻訳器が勝手に決めるのではなく、
語彙の作者が小さな前置きファイル `music/music-lean-prelude.lean` に書く。
語彙ファイル側の宣言 `LEAN-PRELUDE-FILE: "music-lean-prelude.lean" ;` が
このファイルを指し、翻訳器は宣言ファイルと同じディレクトリから読む。
`LEAN-PRELUDE-FILE:` や後述の `LEAN-TYPES:` は Factor 標準の構文ではなく、
橋が用意した宣言ワードであり、語彙ファイルの中に置く。

```lean
structure Note where
  pitch : Option Rat
  dur : Rat
deriving DecidableEq, BEq, Repr

instance : Inhabited Note := ⟨⟨some 1, 1⟩⟩

abbrev Phrase := List Note
```

`structure` は名前付きフィールドを持つ型の宣言である。
`Note` は `pitch` と `dur` の2フィールドを持つ。
`dur` は有理数（`Rat`）であり、`pitch` は `Option Rat`、
すなわち有理数か、値の不在を表す `none` のどちらかである。
Factor 側で休符の音高は `f` であり、模型では `none` に対応する
（2026-12-24 にこの模型へ移行した。それ以前は `pitch : Rat` で、
休符を含むワードは型付けできなかった。§1.5）。
`Phrase` は音符のリスト `List Note` の略記である。
`deriving` の行は表示（`Repr`）と等号判定（`DecidableEq`、`BEq`）の
仕組みを自動生成させるものである。差分テストの比較自体は、
結果を表示形の文字列にして比べる方式であり（§1.6）、
Lean 側の表示は `Repr` が担う。等号判定の方は、等号や所属判定を
含むワードの翻訳や、`decide` による証明で使う。
`Inhabited` の行は「既定の音符」を1つ与える宣言である。
本章のワードには要らないが、先頭取得のような「空でも値を返す」
翻訳が既定値を要求するため、前置きに置いてある。
Factor の配列が Lean のリストに対応するのは、順序付き列という
意味だけを取り出すためである。

次に、スタック効果のスロット名に Lean の型を対応付ける。
これも語彙ファイル自身の中に宣言として置く。以下は実ファイルの宣言
全体で、本章の例に現れないスロット（`factor`、`voices` など、同じ語彙の
他のワードが使うもの）も含まれている。

```factor
LEAN-TYPES: { { "ratio" "Rat" } { "ratio/f" "Option Rat" }
              { "dur" "Rat" } { "factor" "Rat" }
              { "base" "Rat" } { "note" "Note" } { "phrase" "Phrase" }
              { "voices" "List Phrase" } { "freq" "Option Rat" }
              { "freqs" "List (Option Rat)" } } ;
```

ここが本章の核心である。効果宣言 `( note ratio -- note' )` は、
スロット名が型で置き換えられた瞬間に、Lean の関数型
`Note → Rat → Note` になる。プログラマは新しい型注釈を
書き足したわけではない。既に書いていた効果宣言に、
スロット名の意味を一度だけ与えたのである。

| Factor の効果 | Lean の型 |
|---|---|
| `( ratio dur -- note )` | `Rat → Rat → Note` |
| `( note -- ratio/f )` | `Note → Option Rat` |
| `( note ratio -- note' )` | `Note → Rat → Note` |
| `( phrase ratio -- phrase' )` | `Phrase → Rat → Phrase` |
| `( phrase -- phrase' )` | `Phrase → Phrase` |

末尾のプライムは無視される。`note'` も `Note` である。
スロット名が型環境に無ければ、翻訳器は推測せずに
「no Lean type for slot: x」と報告して止まる。
型は宣言するものであって、当てさせるものではない。

ただし、宣言と模型の正しさ自体は誰も保証しない。
`ratio` も `dur` も `Rat` なので、対応を取り違えても型検査は黙っている。
（以下の取り違え実験は `pitch : Rat` だった模型での実測である。
現在の `Option Rat` 模型では、フィールド順を取り違えると
型そのものが合わず、型検査で止まる。取り違えが型検査を
すり抜けるかどうか自体が、模型の選び方で変わる。）
例えば前置きの `Note` のフィールド順を `dur`、`pitch` と
書き間違えた模型で実際に検証すると、翻訳は型検査を通り、
逆行の法則は証明でき、音高と長さが等しい値だけの差分テストケースも
合格する。一方、移調の法則2件は証明できずに残り、
音高と長さが異なる値のケースは差分テストで落ちた。
つまり取り違えを捕まえるかどうかは、選んだ法則とケース次第である。
名前の意味は橋には分からない。宣言は主張であり、その正しさは
非対称な値のケースと、意味を突く法則の選び方で守るしかない。

## 1.3 翻訳された定義

翻訳器（`factor.lean` 語彙）は、ワード本体を記号的に実行する。
スタック上の値の代わりに Lean の式を積み、ワードが式を
どう組み替えるかを追うのである。`music` 語彙に対する実際の出力から、
本章で使う部分をそのまま引く。

```lean
def note (ratio : Rat) (dur : Rat) : Note := ⟨ some ratio, dur ⟩

def pitch (note : Note) : Option Rat := Note.pitch note

def dur (note : Note) : Rat := Note.dur note

def transposeNote (note : Note) (ratio : Rat) : Note := ⟨ Option.map (fun x => (x * ratio)) (pitch note), dur note ⟩

def up (phrase : Phrase) (ratio : Rat) : Phrase := List.map (fun n => transposeNote n ratio) phrase

def retro (phrase : Phrase) : Phrase := List.reverse phrase

def totalDur (phrase : Phrase) : Rat := List.foldl (fun acc n => (acc + dur n)) 0 phrase
```

読み方は素直である。`def 名前 (引数 : 型) : 戻り型 := 本体`。
`⟨ a, b ⟩` は構造体 `Note` の値の構成である。
ワード名のハイフンは大文字化で消える（`transpose-note` → `transposeNote`）。
`curry map` は `List.map` とラムダ式 `fun n => ...` になり、
`reduce` は `List.foldl` になる。
`transposeNote` の `Option.map (fun x => x * ratio) (pitch note)` は、
音高が `some r` なら `some (r * ratio)`、`none`（休符）なら
`none` のまま、という意味である。Factor 側の `pitch ratio *` は、
`f` に数を掛けても `f` のままであるという Factor の真偽値の
使い方に乗っており、橋はそれを `Option.map` として模型化する。`dup` や `swap` のような
シャッフルワード（スタック上の値の複製・入れ替えだけを行うワード）は
記号スタック上で正確に処理されるので、出力には現れない。
数値リテラルの型は Lean が文脈から決める。`totalDur` の初期値 `0` は、
畳み込みの蓄積値が `dur` の戻り型 `Rat` であることから有理数の 0 になる。

注目すべきは、翻訳結果が「証明のための模型」ではなく、
そのまま実行もできる Lean プログラムだということである。
この二重性が後で効く。検証は3層ある。翻訳結果が型検査を通ること（L0）、
法則を定理として証明すること（L1）、Factor 側との差分テスト（L2）であり、
同じ翻訳結果を3層すべてに使う。

## 1.4 法則を述べ、証明する

この節の証明は、人間が書いたタクティク列である。翻訳器が自動生成した
ものではない。§1.6 で見るように、実際の運用では法則の主張だけを宣言し、
橋が小さなタクティクの組を自動で試す。自動で閉じない法則には、
この節のような手書きのタクティクを宣言に添えることもできる。
なお §1.6 の報告で `law_retro_retro` と `law_transposeNote_one` が
証明済みに入っている通り、この2件は自動でも閉じる。
3件目の `law_transposeNote_comp` は `music` 語彙には宣言されておらず、
本章だけの例である。

まず一番簡単な法則である。1倍の移調は何も変えない。

```lean
theorem law_transposeNote_one : ∀ (n : Note), transposeNote n 1 = n := by
  intro n
  show (⟨ Option.map (fun x => x * 1) (pitch n), dur n ⟩ : Note) = n
  simp only [Rat.mul_one, Option.map_id']
  cases n with
  | mk p d => rfl
```

`theorem` は定理の宣言で、`∀ (n : Note), ...` は
「すべての音符 n について」という主張である。
`:= by` 以降はタクティク——証明の手順——の列である。
証明そのものではなく、証明を組み立てるレシピを書く。
各行の直後で、残っている目標（ゴール）は次のようになる。

`intro n` の後。任意の音符を1つ固定した。

```text
n : Note
⊢ transposeNote n 1 = n
```

`⊢` の右が示すべき式である。`show` は目標を定義的に等しい形に
書き換える。等しくない形を書けば Lean が拒否するので、ここで
嘘はつけない。`transposeNote` の定義により、左辺は構成子で
組み立てた音符になる。ゴール表示の `{ pitch := ..., dur := ... }` は
§1.3 の `⟨ ..., ... ⟩` と同じ構成の、フィールド名付き表示である。

```text
n : Note
⊢ { pitch := Option.map (fun x => x * 1) (pitch n), dur := dur n } = n
```

`simp only [Rat.mul_one, Option.map_id']` は、有理数の補題
「a * 1 = a」と、「恒等関数の `Option.map` は何もしない」という
補題で書き換える。休符（`none`）の場合も、この書き換えで
場合分けなしに処理される。

```text
n : Note
⊢ { pitch := pitch n, dur := dur n } = n
```

残るのは「フィールドから組み直した構造体は元の構造体に等しい」
ことだけである。`cases n` で n をそのフィールド p と d に分解すれば
（`mk` は構造体 `Note` の構成子の名前である）、
両辺は文字通り同じ式になり、`rfl`（反射律）で閉じる。

次に移調の合成である。r 倍してから s 倍することは、r*s 倍と等しい。

```lean
theorem law_transposeNote_comp :
    ∀ (n : Note) (r s : Rat),
      transposeNote (transposeNote n r) s = transposeNote n (r * s) := by
  intro n r s
  show (⟨ Option.map (fun x => x * s) (Option.map (fun x => x * r) (pitch n)), dur n ⟩ : Note)
      = ⟨ Option.map (fun x => x * (r * s)) (pitch n), dur n ⟩
  cases hp : pitch n with
  | none => rfl
  | some p => simp [Rat.mul_assoc]
```

証明は、休符かどうかで場合分けして、音符の場合は結合律1回である。
`show` で両辺を展開すると、違いは括弧の位置だけになることが見える。
`cases hp : pitch n` は音高が `none` か `some p` かで分ける指定で、
休符の場合は両辺とも `none` で `rfl` が閉じる。
これが「定義を展開して、既知の補題で閉じる」という基本形である。

逆行の対合性は、リストの標準補題にそのまま帰着する。

```lean
theorem law_retro_retro : ∀ (p : Phrase), retro (retro p) = p := by
  intro p
  exact List.reverse_reverse p
```

証明が本当に証明であることは、依存する公理を調べれば分かる。
Lean には `sorry` という「後で証明する」と書いて誤魔化す手段があるが、
それを使うと `sorryAx` という公理への依存が残る。
`#print axioms` はそれを暴く。

```lean
#print axioms law_transposeNote_one
#print axioms law_transposeNote_comp
#print axioms law_retro_retro
```

```text
'law_transposeNote_one' depends on axioms: [propext, Classical.choice, Quot.sound]
'law_transposeNote_comp' depends on axioms: [propext, Classical.choice, Quot.sound]
'law_retro_retro' depends on axioms: [propext]
```

現れるのは Lean の標準公理だけである。`sorryAx` は無い。
つまり上の3法則は、すべての音符・すべてのフレーズについて、
例外なく成り立つことが機械的に確かめられた。
**ここで「すべての音符」とは、模型の型 `Note` の値すべてという意味である。**
Factor 側では要素数が
2でない配列や有理数でない要素を含む配列も作れてしまうが、それらは
音符として型付けされた値ではないので、証明の範囲には入らない。

## 1.5 証明できないもの

成功だけを見せる文書は信用できない。境界を2つ示す。

第一に、真だが自動では証明できない法則がある。
「移調しても総長は変わらない」は音楽的にも数学的にも正しい。

```lean
∀ (p : Phrase) (r : Rat), totalDur (up p r) = totalDur p
```

しかしこれはリストに対する帰納法を要する。翻訳器の自動証明は
小さなタクティクの組（`rfl`、`decide`、`simp` の変種）を試すだけであり、
この法則はその範囲を超える。長く、`music` 語彙の検証報告では、
この法則は証明済みではなく未証明として正直に残っていた。
証明したければ、帰納法のタクティクを宣言側に書き添える。
2026-12-24 に実際に書き添えられ、現在は証明済みである（次節）。
自動証明の範囲を超えることと、証明できないことは、やはり別である。
法則宣言の `"tactic"` 欄にタクティク列を文字列で書くのである。
実際、同じ語彙の `law_totalDur_seq`（連結したフレーズの総長は和）は、
帰納法を書き添えることで証明済みになっている。
（`H{ ... }` は連想配列、すなわちハッシュテーブルのリテラルである。）

```factor
  H{ { "name" "law_totalDur_seq" }
     { "statement" "∀ (a b : Phrase), totalDur (seq a b) = totalDur a + totalDur b" }
     { "tactic" "intro a b\n  have h : ∀ (p : Phrase) (s : Rat), ..." } }
```

（タクティク本文は長いので省略した。実ファイルには帰納法の証明全体が
文字列として入っている。）
自動化の限界と、証明可能性の限界は別物である。

第二に、型が付けられないものがあった。休符である。
`music.forms` 語彙では、休符は音高が `f` の音符として表される。

```factor
: rest-note ( dur -- note ) f swap 2array ;
: rest-note? ( note -- ? ) pitch not ;
```

`rest-note?` の効果 `( note -- ? )` の `?` は真偽値を表すスロットで、
`not` は `f` を真、それ以外を偽に変える。つまり「音高が `f` か」を
判定している。旧い模型では `pitch` フィールドが `Rat` であり、
`f` の居場所が無かった。休符を含むワードは翻訳できず、
名前を挙げて報告されていた。これは翻訳器の怠慢ではなく模型の選択である。

2026-12-24 に、模型の側が変わった。音高は `Option Rat` になり、
休符は `none`、`rest-note?` は「音高が `none` か」の判定として
翻訳される。移調の法則の形も変わったことは §1.4 で見た通りである。
休符に触れる5ワードは同日に `music.forms` へ再統合され、
現在は依存する `music` の分を含めて
法則21件が証明済み、ケース22件が合格する（実測。第7章 §7.8）。
内訳は `music` の法則6件・ケース8件と `music.forms` の
法則15件・ケース14件であり、21/22は休符に触れる5ワード
だけの数ではない。その5ワードの分は `music.forms` 側の
法則7件・ケース7件として15/14の中に含まれている。
ただし模型の移行には代償がある。音高を取り出す `pitch` の型が
`Option Rat` になり、音高を使う側はすべて `some` / `none` の
場合分けを引き受ける。`freq-of` の戻り値も `Option Rat` であり、
休符の周波数は `none` である。何を型に入れ、何を外に置くかは、
移行した後も設計判断として残る。型に入れた分だけ、
場合分けの義務が利用側へ移るのである。

ついでに小さな注意を1つ。同じ語彙の `freq-of` は、基準周波数 `base` に
音高比を掛けて実周波数を求めるワードである。

```factor
:: freq-of ( note base -- freq )
    note pitch dup [ base * >float ] when ;
```

Factor では最後に `>float` で浮動小数点に落とすが、翻訳では
有理数のまま恒等写像になる（休符では `none` のままである）。
橋は有理数モードで動いており、浮動小数点の意味論は扱わない。
したがって `freq` についての法則が証明できても、それは有理数としての
値についての主張であり、実際の浮動小数点の丸めについては何も言っていない。
この種の「写像の約束」は、知らずに使うと嘘になるので明記しておく。

## 1.6 読者が回す

検証は語彙ファイルの中に宣言として置く。`LEAN-TYPES:` に加え、
法則は `LAWS:`、差分テストのケースは `CASES:` に書く。
`music` 語彙の実際の宣言から抜粋する。

```factor
LAWS: {
  H{ { "name" "law_retro_retro" }
     { "statement" "∀ (p : Phrase), retro (retro p) = p" } }
  H{ { "name" "law_transposeNote_one" }
     { "statement" "∀ (n : Note), transposeNote n 1 = n" } }
  ...
  H{ { "name" "law_totalDur_up" }
     { "statement" "∀ (p : Phrase) (r : Rat), totalDur (up p r) = totalDur p" }
     { "tactic" "intro p r\n  have h : ..." } }
} ;
```

差分テストのケースも同じ形で、Lean 式と Factor の引用の組を書く。

```factor
CASES: {
  H{ { "name" "totalDur" }
     { "lean" "totalDur [⟨some 1, 1⟩, ⟨some (9/8), 1⟩, ⟨some (5/4), 1⟩, ⟨some 1, 1⟩]" }
     { "factor" [ { { 1 1 } { 9/8 1 } { 5/4 1 } { 1 1 } } total-dur ] } }
  ...
} ;
```

検証は語彙名だけで実行できる（Lean が PATH 上にあること）。
橋は語彙ルート（後述の `-roots` で指定する、リポジトリ直下）から
語彙名に対応するファイル（`music` なら `music/music.factor`）を引き、
宣言を読み直してから検証する。橋自体（`factor.lean` と
`factor.lean.decl` 語彙）はこのリポジトリの `factor/lean/` にある。

```factor
USING: factor.lean prettyprint assocs kernel ;
"music" verify-factor-vocab
```

報告は連想配列で返る。要点はこうである（実際の出力）。
報告は語彙ごとのもので、ここには本章で扱わないワードの法則
（`law_stretchNote_one` など）も含まれている。

```text
proved:
{ "law_retro_retro" "law_transposeNote_one" "law_stretchNote_one"
  "law_totalDur_singleton" "law_totalDur_seq" "law_totalDur_up" }
unproved:
{ }
passed:
{ "totalDur" "freqs" "freqsUp" "retroPitches" "augmentTotal"
  "seqTotal" "parTotals" "retroHead" }
failed: { }
unsupported: { }
```

`proved` は公理検査まで通った法則、`unproved` は証明できなかった法則である。
`unsupported` は翻訳できないワードの名前が入る欄で、ここでは空である。
範囲外のワードがあれば、黙って誤訳されず、名前を挙げてここに現れる。
`passed` は差分テスト（L2）のケースで、同じ入力を Factor と Lean の
両方で実行し、結果を正準表示形（有理数は `n/d`、音符は `⟨r, d⟩`、
休符は `⟨false, d⟩`、リストは `[a, b]`）の文字列にして比べる。
`some` は表示では剥がされ、`none` は `false` になる。
Factor 側の `f` と同じ表示に寄せるためである。Lean 側は `#eval` の表示を、
Factor 側は橋が同じ形に整形したものを用いる。
値の等号そのものではなく、表示の一致を見る方式である。
証明は「すべての入力について」を保証するが、翻訳自体が
Factor の意味と合っているかは保証しない。差分テストはその逆で、
有限個の入力しか見ないが、翻訳の取り違えを捕まえる。
2つは補完関係にある。

ワード1つだけを試したいときは、定義ワード `V:` が使える。
通常の `:` と同じ構文で定義し、`LAW:` と `CASE:` を直後に付ける。
定義から検証の呼び出しまで、1つのファイルに収まる。
リポジトリ直下に `scratch-demo/scratch-demo.factor` を置く例である。
Factor ではディレクトリ名とファイル名が語彙名に対応する決まりで、
`IN: scratch-demo` と置き場所が一致している。なお `CASE:` の
`(3 : Rat)` の型注釈は明示のためのもので、`double 3` と書いても
Lean が引数の型から有理数として解釈し、同じく合格する。

```factor
USING: factor.lean.decl factor.lean prettyprint assocs kernel math ;
IN: scratch-demo
LEAN-TYPES: { { "x" "Rat" } { "y" "Rat" } } ;
V: double ( x -- y ) dup + ;
LAW: H{ { "name" "law_double" }
        { "statement" "∀ (x : Rat), double x = x + x" } } ;
CASE: H{ { "name" "doubleThree" }
         { "lean" "double (3 : Rat)" }
         { "factor" [ 3 double ] } } ;
\ double verify-word
dup "proved" of . dup "passed" of . "errors" of .
```

リポジトリ直下で実行する（`factor` は Factor 0.100 の実行ファイル。
`-roots=$PWD` はカレントディレクトリを語彙ルートに追加する指定で、
これにより `music` や `factor.lean` などの語彙が名前で引ける）。

```sh
factor -roots=$PWD scratch-demo/scratch-demo.factor
```

出力はこうなる（実際の出力）。

```text
{ }
{ }
{
    "re-entrant verification skipped: verify-word on double is alr..."
}
{ }
{ }
{
    "re-entrant verification skipped: verify-word on double is alr..."
}
{ "law_double" }
{ "doubleThree" }
{ }
```

最後の3行が本物の報告で、`law_double` が証明済みに、
`doubleThree` が合格に入り、エラーはない。
（`dup "proved" of .` は、報告の連想配列から `"proved"` キーの値を
取り出して表示する、という意味である。）
前に並ぶ空の報告は、ファイルのトップレベルが検証中に再実行された
ものである。この例では2回現れる。検証が宣言を読み直すために
ファイルを再読み込みする際と、翻訳の段階で語彙として読み込む際の
2回である。どちらの再実行でも、トップレベルの `verify-word` 呼び出しは
同じ対象への再入として検出され、理由を `errors` に記して打ち切られる。
表示で省略されている文字列の全文は「re-entrant verification skipped:
verify-word on double is already in progress; this call was re-executed
by the outer call's reload, and the outer call's report is the result」
であり、`print` で表示すれば全文が出る。外側の呼び出しが
再読み込み後の宣言で検証を行うので、結果は正しい。
これは正常な動作であり、最後の報告が成功していればよい。
定義と検証が同じファイルに収まるのが要点である。
証明は後付けの儀式ではなく、定義時の習慣になりうる。

## 1.7 この先

本章で見たのは、列に対する `map` と `foldl`、構造体1つ、
そして補題1回で閉じる法則だけである。続く章では、
列の証明（map の融合、連結の結合律）、コンビネータの法則
（`cleave` / `spread` / `bi` / `tri` と引用の写像）、
タプルから構造体への翻訳、そして部分性——例外を投げ得るワードと
全域な部分集合の境界——を扱う。境界の外側は消えない。
ここでも冒頭の注意が効く。純粋性は必要条件であって十分条件ではなく、
範囲外の表にある相互再帰のように、純粋なワードでも
翻訳できないものがある。
現在の到達範囲を大まかにまとめると次の通りである。

| 範囲内 | 範囲外（名前を挙げて報告される） |
|---|---|
| 算術・比較、シャッフルワード | 入出力、FFI |
| 列の操作（map / reduce / filter / sort など） | 呼び出し側と共有する値への破壊的変更 |
| 連想リスト、文字列（コードポイント列として） | 浮動小数点の意味論 |
| 構造的再帰（リストの残り・自然数の前任への再帰） | 相互再帰、非構造的再帰 |
| タプルから構造体への翻訳 | 汎用ディスパッチ、タプル継承 |
| 条件分岐、コンビネータ、`::` ローカル | 例外の送出と捕捉（`throw` / `recover`） |
| 複数の値を返すワード（組として） | 変数の引用を渡す `bi` / `cleave` / `compose` |
| 自分で作った値への `set-nth`・セッター（制限付き） | `execute`、計算で作った関数値の実行 |

正確な一覧は橋の HELP（`factor.lean` 語彙のドキュメント）にある。
この表は2026-12-24 の到達範囲である。複数出力と破壊的変更の
制限付き翻訳については第3章 §3.5 と第4章 §4.5 で述べる。
範囲の内側では、効果宣言を書く習慣が、そのまま証明の入口になる。
