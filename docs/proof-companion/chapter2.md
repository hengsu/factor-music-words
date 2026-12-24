# 第2章 列の証明：帰納法が入る

第1章では、補題1回で閉じる法則だけを見た。
列についての法則は、たいていそうはいかない。
「すべてのフレーズについて」と言うためには、
空のフレーズと、先頭に音符を1つ付けたフレーズの
2つの場合を示す帰納法が要る。
この章の主題はその帰納法である。
結論を先に言えば、列の法則への取り組みは3段階に分かれる。
標準補題にそのまま帰着して自動で閉じるもの、
帰納法のタクティクを書き添えれば証明できるもの、
そして主張の形自体が橋の模型と合わず、
述語の橋渡しから書く必要があるものである。
第三の段階も、最後はタクティクを書き添える形に帰着する。
違うのは仕事の場所である。第二の段階では証明だけが仕事だが、
第三の段階では、主張に使う述語の形を整えること自体が仕事になる。
第1章で長く未証明のまま残っていた法則にも触れる。
この章の初稿の時点では、証明できるのは名前を変えて
タクティクを添えた `seq-demo` 側の宣言であり、
`music` 語彙側の宣言は手つかずで、報告では未証明のまま残っていた。
2026-12-24 に `music` 側の宣言にもタクティクが添えられ、
現在は両方とも証明済みである（§2.3、§2.6）。
同じ主張が、タクティクの有無で証明済みにも未証明にもなる
という対照は、記録として残す。

注意は第1章と同じである。証明されるのは翻訳された
Lean 定義についての性質であり、翻訳の正しさは差分テストで
確かめる。型の宣言は主張であって、誰も保証しない。
純粋性は必要条件であって十分条件ではない。

## 2.1 列と型

第1章の復習から始める。フレーズは音符の配列であり、
Lean 側では `Phrase`、すなわち `List Note` に対応した。
列一般についても同じである。スロット名に
`List Rat` のような型を宣言すれば、そのスロットは
有理数のリストとして翻訳される。
要素の型は宣言が決める。`xs` という名前から
橋が要素型を当てることはない。

この章では、`music` 語彙を使う小さな語彙 `seq-demo` を
題材にする。定義は3つだけである。
なお、法則に現れる `seq`（2つのフレーズの連結）は
`music` 語彙のワードで、定義は `append` そのものである。

```factor
: seq ( phrase phrase -- phrase' ) append ;
```

Lean 側では `List.append`、すなわち `++` になる。

```lean
def seq (phrase1 : Phrase) (phrase2 : Phrase) : Phrase := (phrase1 ++ phrase2)
```

`seq-demo` 自身の定義は次の3つである。

```factor
! long-notes: keep notes of at least one beat.
: long-notes ( phrase -- phrase' ) [ dur 1 >= ] filter ;

! pitches: the pitch ratio of every note.
: pitches ( phrase -- freqs ) [ pitch ] map ;

! asc: sort numbers ascending.
: asc ( xs -- ys ) [ <=> ] sort-with ;
```

`long-notes` は長さ1拍以上の音符だけを残し（`filter` は
述語を満たす要素だけを残す）、`pitches` は各音符の
音高を取り出す。休符の音高は `f` である。`asc` は数値の列を昇順に並べ替える。
`<=>` は2値を比べて順序記号 `+lt+` / `+eq+` / `+gt+` の
いずれかを返すワードで、`sort-with` は比較の引用を受け取って
並べ替える。実際に動かすとこうなる。

```factor
{ { 1 1/2 } { 9/8 1 } { 5/4 2 } } long-notes .
! => { { 1+1/8 1 } { 1+1/4 2 } }
{ { 1 1 } { 9/8 1 } { 5/4 1 } } pitches .
! => { 1 1+1/8 1+1/4 }
{ 3 1 2 1 } asc .
! => { 1 1 2 3 }
```

型宣言は次の通りである。`phrase` や `freqs` は
`music` 語彙の宣言と同内容で、`xs` / `ys` が新しい。
`n` はこの章のワードには現れない。将来のワードのために
置いた宣言が残っているだけで、使われない宣言があっても
検証は通る。なお `seq-demo` には前置きファイルの宣言
（`LEAN-PRELUDE-FILE:`）が無い。`Note` や `Phrase` は
依存する `music` 語彙の前置きから、§2.5 で使う `SortedBy` や
後述の `ordOfLe` / `leOfCompare` は橋自身の前置きから来る。
依存語彙の前置きは取り込みの際にマージされる。

```factor
LEAN-TYPES: { { "phrase" "Phrase" } { "ratio" "Rat" } { "dur" "Rat" }
              { "freqs" "List (Option Rat)" } { "n" "Nat" }
              { "xs" "List Rat" } { "ys" "List Rat" } } ;
```

`freqs` が `List (Option Rat)` なのは、音高が `Option Rat` で
あるためである（第1章 §1.5）。休符を含むフレーズの `pitches` は
`none` を含む列になる。

翻訳結果はこうなる（実際の出力）。

```lean
def longNotes (phrase : Phrase) : Phrase := List.filter (fun n => decide ((dur n ≥ 1))) phrase

def pitches (phrase : Phrase) : List (Option Rat) := List.map (fun n => pitch n) phrase

def asc (xs : List Rat) : List Rat := List.mergeSort xs (leOfCompare (fun a b => ordOfLe (fun a1 b2 => decide ((a1 ≤ b2))) a b))
```

`filter` は `List.filter`、`map` は `List.map` になる。
述語 `dur 1 >=` は真偽値を返す関数
`fun n => decide ((dur n ≥ 1))` になる。`decide` は
「成り立つかどうか判定できる命題」を真偽値に変える仕組みである。
`asc` の翻訳は少し長い。`sort-with` は Lean の
`List.mergeSort`（マージソート）になり、列が先・比較関数が後の
引数順である。比較の引用は前置きの補助関数 `ordOfLe` と
`leOfCompare` を経て「以下かどうか」の真偽値関数に変換される。
定義は次の通りである（橋の前置きから原文のまま）。

```lean
def ordOfLe {α : Type} (le : α → α → Bool) (a b : α) : Ordering :=
  if le a b then if le b a then Ordering.eq else Ordering.lt
  else Ordering.gt

def leOfCompare {α : Type} (cmp : α → α → Ordering) (a b : α) : Bool :=
  match cmp a b with
  | Ordering.gt => false
  | _ => true
```

`ordOfLe` は「以下かどうか」の判定から三値の順序記号を作り
（両方向とも以下なら等しい）、`leOfCompare` は順序記号から
「以下かどうか」に戻す（`gt` でなければ以下）。
`<=>` の翻訳が前者、`mergeSort` が要求する比較関数の形への
変換が後者である。この往復が結局は元の判定そのものになることは
§2.5 で証明する。

列の操作は他にもある（`append`、`reverse`、`take` / `drop`、
`zip`、`group`、`find` など。正確な一覧は橋の HELP にある）。
この章では `map`、`filter`、連結、逆転、並べ替えに絞る。

## 2.2 自動で閉じる法則

まず、主張だけを宣言すれば橋の自動証明
（`rfl`、`decide`、`simp` の変種を試す小さな組）で
閉じる法則を見る。`simp` は、登録された書き換え補題の集まりで
式を簡単な形に直すタクティクである。
列については、Lean の標準ライブラリに
`simp` 用の補題が豊富に用意されている。
ただし、以下に挙げる6件は、標準補題の形に合うものを
選んで並べたものである。列の法則がだいたい自動で閉じる、
という意味ではない。§2.3 の map 融合と総長の法則、
§2.5 の整列性は、いずれも自動では閉じない。

```lean
∀ (a b : Phrase) (r : Rat), up (seq a b) r = seq (up a r) (up b r)
∀ (a b c : Phrase), seq (seq a b) c = seq a (seq b c)
∀ (a b : Phrase), retro (seq a b) = seq (retro b) (retro a)
∀ (p : Phrase) (r : Rat), (up p r).length = p.length
∀ (p : Phrase), longNotes (longNotes p) = longNotes p
∀ (xs : List Rat), (asc xs).length = xs.length
```

順に、移調は連結に分配する、連結は結合的である、
逆行は連結の順序を入れ替える、移調は長さを変えない、
長い音符の抽出は2回行っても1回と同じ（冪等性）、
並べ替えは長さを変えない、という法則である。
`(up p r).length` のドット記法は
`List.length (up p r)` の略記で、値の型から
名前空間が決まる。6件すべて、タクティクを添えずに
証明済みになった（§2.6）。

なぜ閉じるのか。翻訳後の定義を展開すれば、
それぞれ標準補題そのものになるからである。
移調の分配は `List.map_append`
（map は連結に分配する）、連結の結合律は
`List.append_assoc`、逆行と連結は `List.reverse_append`、
長さは `List.length_map` と `List.length_mergeSort`、
冪等性は `List.filter_filter`
（2回の filter は述語の「かつ」による1回の filter と等しい）
に帰着する。ここでは述語が両回とも同じなので「かつ」は
元の述語に戻る。その真偽値の簡単化も `simp` の補題が担う。
これらはすべて `simp` の補題として
登録されているので、自動証明が見つける。

大事なのは、自動で閉じるかどうかは法則の「難しさ」ではなく、
標準補題の形に合っているかどうかで決まる、ということである。

## 2.3 帰納法を書き添える

第1章の音符版の合成を、フレーズ全体に持ち上げる。

```lean
∀ (p : Phrase) (r s : Rat), up (up p r) s = up p (r * s)
```

これは自動では閉じない（宣言だけ置いて検証し、未証明に
残ることを確認した）。`map` の合成で1回に直しても
各音符の等式が残り、それは `simp` の補題ではないからである。
リストに対する帰納法とは、空リストの場合と、
先頭要素と残りのリストの場合を示す方法である。
後者では「残りについては法則が成り立つ」という
帰納法の仮定（`ih`）を使ってよい。

```lean
theorem law_up_fusion :
    ∀ (p : Phrase) (r s : Rat), up (up p r) s = up p (r * s) := by
  intro p r s
  induction p with
  | nil => rfl
  | cons n ns ih =>
      show transposeNote (transposeNote n r) s :: up (up ns r) s
        = transposeNote n (r * s) :: up ns (r * s)
      rw [ih]
      congr 1
      show (⟨ pitch n * r * s, dur n ⟩ : Note)
        = ⟨ pitch n * (r * s), dur n ⟩
      rw [Rat.mul_assoc]
```

`induction p with` が場合分けを作る。`nil` は空フレーズで、
両辺とも空になり `rfl` で閉じる。`cons` は
先頭の音符 `n` と残り `ns` の場合で、`ih` が帰納法の仮定である。
この時点のゴールは次の通りである。

```text
r s : Rat
n : Note
ns : List Note
ih : up (up ns r) s = up ns (r * s)
⊢ up (up (n :: ns) r) s = up (n :: ns) (r * s)
```

`n :: ns` は「先頭 n、残り ns」のリストである。
`show` で `up` の定義（map）を先頭について展開すると、
ゴールは「先頭同士の等式」と「残り同士の等式」を
`::` で繋いだ形になる。残り同士は `ih` そのものなので
`rw [ih]` で書き換えると、残りの部分は両辺で一致する。
あとは先頭同士の等式だけが残るが、ゴール全体はまだ
リストの等式の形をしている。`congr 1` は
「両辺が同じ構成子 `::` で作られているなら、
中身同士の等式に分解する」タクティクで、
一致済みの残りの部分は自動で消え、先頭同士の等式だけが
ゴールとして残る。それは第1章の音符版の証明
（結合律1回）に帰着する。

もう1件、第1章で長く未証明のまま残っていた法則に触れる。
「移調しても総長は変わらない」である。
ここで証明するのは同じ主張に対する証明の書き方であり、
宣言としては名前を変えた `seq-demo` 側の
`law_totalDur_up_ind` になる（§2.6）。
`music` 語彙側の `law_totalDur_up` は、初稿の時点では
タクティクなしのまま未証明に残っていた。
同じタクティクを `music` 側に添えれば証明済みになることは
当時から実測済みであり、2026-12-24 に実際に添えられた。
現在は `music` 側も証明済みである。

```lean
∀ (p : Phrase) (r : Rat), totalDur (up p r) = totalDur p
```

難所は `totalDur` が畳み込み（`List.foldl`）であることだ。
畳み込みは蓄積値を持ち回るので、先頭を1つ剥がしても
蓄積値が 0 ではなくなる。そこで、蓄積値を一般化した
補助命題を先に証明する。「蓄積値 t から始めた畳み込みは
t + 総長に等しい」という主張である。
これは第1章で `law_totalDur_seq` の証明に使われていた
のと同じ手口である。

```lean
theorem law_totalDur_up :
    ∀ (p : Phrase) (r : Rat), totalDur (up p r) = totalDur p := by
  intro p r
  have h : ∀ (q : Phrase) (t : Rat),
      List.foldl (fun acc n => acc + dur n) t q = t + totalDur q := by
    intro q t
    induction q generalizing t with
    | nil => simp [totalDur, Rat.add_zero]
    | cons n ns ih =>
        show List.foldl (fun acc n => acc + dur n) (t + dur n) ns
          = t + totalDur (n :: ns)
        rw [ih]
        show (t + dur n) + totalDur ns
          = t + List.foldl (fun acc n => acc + dur n) (0 + dur n) ns
        rw [ih, Rat.zero_add, Rat.add_assoc]
  induction p with
  | nil => rfl
  | cons n ns ih =>
      show totalDur (transposeNote n r :: up ns r) = totalDur (n :: ns)
      show List.foldl (fun acc n => acc + dur n) (0 + dur (transposeNote n r)) (up ns r)
        = List.foldl (fun acc n => acc + dur n) (0 + dur n) ns
      rw [h, h, ih]
      rfl
```

`have h : ... := by` は補助命題の宣言と証明である。
`by` の後ろがその証明で、その中でさらに `induction` を
使う入れ子になっている。補助命題の証明が終われば、
本体の証明に戻り、`h` を使えるようになる。
`simp [totalDur, Rat.add_zero]` の角括弧には、
展開してよい定義名（`totalDur`）と、追加で使う補題名
（`Rat.add_zero`）が混在して書ける。どちらも
「書き換えの材料」という点では同じ扱いである。
`induction q generalizing t` の `generalizing` は、
帰納法の仮定を「任意の蓄積値 t について」使える形に
保つ指定である。これを忘れると、仮定が特定の t に
固定されてしまい、証明が進まない。
帰納法でよくある躓きどころである。
補助命題があれば本体は短い。先頭を剥がし、
両辺に補助命題を適用し、帰納法の仮定 `ih` で
残りを潰す。`rw [h, h, ih]` の `h` が2回あるのは、
左辺の畳み込みと右辺の畳み込みに1回ずつ適用するためである。
移調した音符の長さは元の長さと
定義上同じなので、最後は `rfl` で閉じる。
なお、上のコードで定理名が `law_totalDur_up` なのは
証明の説明のための名前で、宣言として置くときは
衝突を避けて `law_totalDur_up_ind` と改名する（§2.6）。

この2件の証明は人間が書いたものである。
運用では、法則宣言の `"tactic"` 欄にこのタクティク列を
文字列として添える（§2.6）。自動で閉じる法則と
書き添える法則の区別は、宣言に `"tactic"` 欄が
あるかないかで読み取れる。

なお、公理検査も第1章と同じである。

```lean
#print axioms law_up_fusion
#print axioms law_totalDur_up
```

```text
'law_up_fusion' depends on axioms: [propext, Classical.choice, Quot.sound]
'law_totalDur_up' depends on axioms: [propext, Classical.choice, Quot.sound]
```

標準公理だけであり、`sorryAx` は無い。

## 2.4 構造的再帰：rondo

列を扱うワードは `map` や `filter` だけではない。
自分自身を呼ぶ再帰ワードもある。`music.forms` 語彙の
`rondo` は、リフレイン（繰り返しの主題）と
エピソードの列を受け取り、ABACA… の形に組み立てる。

```factor
:: rondo ( refrain episodes -- phrase )
    episodes empty? [ refrain ]
    [ refrain episodes first seq
      refrain episodes rest rondo seq ] if ;
```

エピソードが無ければリフレインだけ。
あれば「リフレイン、最初のエピソード、残りのエピソードに
対する rondo」を連結する。`empty?` は列が空かどうか、
`first` は先頭要素、`rest` は先頭を取り除いた残りである。
スロットの型は、`refrain` が `Phrase`、`episodes` が
`List Phrase`（フレーズの列）である。`music.forms` 語彙には
型宣言が置かれていないため、この対応は翻訳の際に
型環境として与えるものである。実際に動かすとこうなる。

```factor
{ { 1 1 } } { { { 9/8 1 } } { { 5/4 1 } } } rondo .
! => { { 1 1 } { 1+1/8 1 } { 1 1 } { 1+1/4 1 } { 1 1 } }
{ { 1 1 } } { } rondo .
! => { { 1 1 } }
```

橋はこの形を認識する。判定の条件は、
空かどうかで分岐し、再帰呼び出しが
「列の残り」に対して行われていることである。
これを構造的再帰と呼ぶ。再帰のたびに引数が
確実に小さくなるので、停止性が形から保証される。
翻訳結果は、パターンマッチによる定義になる
（`music` 語彙と `rondo` の定義を翻訳した実際の出力）。

```lean
def rondo (refrain : Phrase) (episodes : List Phrase) : Phrase :=
  match episodes with
  | [] => refrain
  | episodesHead :: episodes' => seq (seq refrain episodesHead) (rondo refrain episodes')
```

`match episodes with` は場合分けであり、Factor の分岐と
そのまま対応する。パターンの名前 `episodesHead` と
`episodes'` は橋が機械的に付けたもので、スロット名に
`Head` と `'`（プライム）を付けた形である。
再帰呼び出しが残り `episodes'` に対して
行われているため Lean も受け入れ、停止性の証明は要らない。

法則も帰納法で証明できる。例えば長さの法則である。
リフレインはエピソードの数より1回多く現れる。

```lean
theorem law_rondo_length :
    ∀ (r : Phrase) (es : List Phrase),
      (rondo r es).length
        = r.length * (es.length + 1) + (es.map List.length).sum := by
  intro r es
  induction es with
  | nil => simp [rondo, seq]
  | cons e es ih => simp [rondo, seq, ih, Nat.mul_succ, Nat.succ_mul]; omega
```

`omega` は自然数や整数の線形算術を解くタクティクである。
`simp` で長さの式を展開し、残りの算術を `omega` が閉じる。
式には `r.length * (es.length + 1)` という積が含まれるが、
`simp` の展開後は積の項 `r.length * es.length` が両辺に
同じ形で現れる。`omega` はその積を1つの未知数として扱い、
残りの線形の部分だけを解く。`(es.map List.length).sum` は
「各エピソードの長さの列の合計」で、ドット記法により
`List.sum (List.map List.length es)` のことである。
公理は標準公理のみである（検証記録参照）。

構造的再帰として認識される範囲を、もう少し正確に言っておく。
再帰呼び出しは複数あってもよい。ただし、どの呼び出しも
同じ1つの引数の「残り」（自然数なら前任、すなわち1引いたもの）
に対して行われなければならない。自然数への再帰も範囲内である
（第1章の表の通り）。一方、「残りの残り」への再帰は
範囲外で、名前を挙げて報告される（実測で確認した）。
再帰呼び出しが `map` や `filter` の引用の中にある場合も
範囲外である。

ただし、ここに境界があった。初稿の時点では、`music.forms`
語彙全体は検証対象にならなかった。第1章で見た `rest-note?`——
休符の音高が `f` であること——が模型に型付けできなかったためである。
依存語彙の取り込みは語彙単位であり、
範囲外のワードが1つあると、その語彙全体の翻訳が止まる。
実際に `rondo` を使う語彙を検証すると、
`unsupported` に `not`（`rest-note?` の本体）が現れ、
翻訳結果は空になった。`rondo` 自体は翻訳できるのに、
同じ語彙に住んでいるというだけで巻き添えになる。
これは純粋性が必要条件であって十分条件でないことの、
もう1つの現れである。
実務上の回避策は、検証したいワードを範囲外ワードの
無い語彙へ分けて置くことであり、実際に分割が実施された
（第7章）。2026-12-24 に音高の模型が `Option Rat` になってからは、
休符側も検証対象であり、分割はもはや検証のためには
必要ではない。同日に5ワードは `music.forms` へ再統合された。
それでも語彙単位の取り込み自体は残っており、
範囲外ワードを含む語彙では、今も全体が巻き添えになる。
語彙の分割はプログラムの構造にも効くので、
検証のためだけの小細工とは限らない。
相互再帰（2つのワードが互いを呼ぶ形）も範囲外で、
名前を挙げて報告される。

## 2.5 並べ替えと整列性

最後に、主張の形自体が問題になる例を見る。
`asc` について本当に言いたいのは長さではなく、
「結果が昇順に並んでいる」ことである。
これを法則として書くには、整列しているという
述語が要る。Lean の標準ライブラリには
`List.Sorted` という述語は無い（実測で確認した）。
橋の前置きが、代わりの述語 `SortedBy` を用意している。

```lean
def SortedBy {α : Type} (le : α → α → Bool) : List α → Prop
  | [] => True
  | [_] => True
  | a :: b :: rest => le a b = true ∧ SortedBy le (b :: rest)
```

空リストと単一要素は整列しており、
2要素以上では「先頭2つが順序通り、かつ残りも整列」
という再帰的な定義である。構文を少し説明する。
`{α : Type}` の波括弧は暗黙引数で、要素の型 α は
使う側の文脈から決まるため、明示しなくてよい。
戻り型 `Prop` は「命題」の型で、この定義は値を返すのではなく
主張の形を定めている。`[_]` は「要素1つのリスト」という
パターン、`∧` は「かつ」である。`le a b = true` と書くのは、
`le` が真偽値を返す関数だからで、命題としては
「判定結果が真であること」を主張している。
法則はこう書ける。

```lean
∀ (xs : List Rat), SortedBy (fun a b => decide (a ≤ b)) (asc xs)
```

主張だけを宣言して検証すると、これは未証明として残る。
自動証明は `mergeSort` の中身を展開できず、
整列性に届かない。ここまでは第1章の
`law_totalDur_up` と同じ構図である。違うのは次である。

標準ライブラリを調べると、実は
`List.pairwise_mergeSort` という補題がある。
「比較関数が推移的で全順序的であれば、
マージソートの結果は pairwise である」という内容である。
pairwise とは、列のどの2要素についても、
前に現れる方が後ろのもの以下である、という述語である。
つまり整列性の材料は標準ライブラリにある。
ただし述語の形が違う。補題が与えるのは `Pairwise` であり、
法則が主張するのは前置きの `SortedBy` である。
この2つを繋ぐ橋渡しと、比較関数の推移性・全順序性の
証明は、人間が書く必要がある。

```lean
theorem law_asc_sorted :
    ∀ (xs : List Rat), SortedBy (fun a b => decide (a ≤ b)) (asc xs) := by
  intro xs
  have hle : leOfCompare (fun a b : Rat => ordOfLe (fun a1 b2 : Rat => decide (a1 ≤ b2)) a b)
      = (fun a b : Rat => decide (a ≤ b)) := by
    funext a b
    by_cases h : a ≤ b <;> by_cases h2 : b ≤ a <;>
      simp [leOfCompare, ordOfLe, h, h2]
  have hpair : (asc xs).Pairwise (fun a b => decide (a ≤ b) = true) := by
    show (List.mergeSort xs _).Pairwise _
    rw [hle]
    exact List.pairwise_mergeSort
      (fun a b c hab hbc => by
        simp only [decide_eq_true_eq] at hab hbc ⊢
        exact Rat.le_trans hab hbc)
      (fun a b => by
        by_cases h : a ≤ b
        · simp [h]
        · have hba : b ≤ a := Std.le_of_not_ge h
          simp [hba])
      xs
  have hsorted : ∀ l : List Rat,
      l.Pairwise (fun a b => decide (a ≤ b) = true) →
      SortedBy (fun a b => decide (a ≤ b)) l := by
    intro l
    induction l with
    | nil => intro _; trivial
    | cons a l ih =>
        intro h
        cases l with
        | nil => trivial
        | cons b rest =>
            constructor
            · exact (List.pairwise_cons.mp h).1 b (by simp)
            · exact ih (List.pairwise_cons.mp h).2
  exact hsorted _ hpair
```

証明は3部からなる。第一に、`asc` の翻訳に現れる
比較関数の変換（`leOfCompare` と `ordOfLe`）が、
結局は「以下かどうか」の判定そのものであることを示す。
`funext` は「すべての入力で等しい関数同士は等しい」という
原理で、関数同士の等式を入力ごとの等式に帰着させる。
`by_cases h : a ≤ b` は場合分けで、成り立つ場合と
成り立たない場合の両方を示す。`<;>` は「続くタクティクを
生じたすべてのゴールに適用する」記号である。
第二に、標準補題 `List.pairwise_mergeSort` を適用する。
推移性（a ≤ b かつ b ≤ c なら a ≤ c）と
全順序性（a ≤ b か b ≤ a のどちらかは成り立つ）は、
有理数の順序の性質としてその場で証明する。
`simp only [...] at hab hbc ⊢` は、指定した補題だけを使って
仮定 `hab`、`hbc` とゴール `⊢` を書き換える指定である。
`decide_eq_true_eq` は `decide P = true` と命題 `P` 自体の
同値で、これにより `Pairwise` 側の
「`decide (a ≤ b) = true`」という形と、通常の `a ≤ b` を
行き来できる。形が違うのは、`Pairwise` が命題を取る述語
だからである。`Std.le_of_not_ge` は「a ≤ b でなければ
b ≤ a」という全順序性の補題である。
第三に、`Pairwise` から `SortedBy` への橋渡しを
帰納法で証明する。`constructor` は「かつ」の主張を
2つのゴールに分け、`trivial` は自明なゴールを閉じる。
`List.pairwise_cons.mp` は「先頭と残りの pairwise」を
分解する補題の、左から右への向き（`.mp`）である。
`(asc xs).Pairwise` はドット記法で
`List.Pairwise ... (asc xs)` のことである。
公理は標準公理のみである。

教訓は2つある。「自動で閉じない」は「証明できない」ではない。
材料が標準ライブラリのどこかにあるかは、調べてみなければ
分からない。そして主張の形は模型の述語に依存する。
`SortedBy` は橋の前置きの定義であり、その定義自体が主張の
一部である。定義を取り違えれば、証明が通っても意味が違う。

なお、任意の比較関数については整列性は言えない。
比較関数が推移的でなければ、並べ替えの結果が
その比較の意味で整列しているとは限らない。
`sort-with` に渡す引用が何を返すかは、
法則を書く側が引き受ける。橋は比較の引用を
翻訳するだけで、その性質は保証しない。

差分テストの側では、並べ替えの安定性——
等しいキーを持つ要素の元の順序が保たれること——が
ケースで確かめられている。橋のデモ語彙
`factor.lean.demo-sort` には、降順の比較関数、
重複キーでの安定性、空・単一要素、文字列の比較など
20件のケースがあり、すべて合格する（2026-12-24 の報告で確認した）。
安定性のケースは、組の列
`[⟨1, 10⟩, ⟨0, 20⟩, ⟨1, 11⟩, ⟨0, 21⟩]` を
第1要素で並べ替えるもので、キーが等しい組同士
（10 と 11、20 と 21）の順序が保たれることを見る。

2026-12-24 に、この節の橋渡しは橋の前置きへ移った。
`Pairwise` から `SortedBy` への変換は前置きの補題
`sortedBy_of_pairwise`、整列性そのものは `sortedBy_mergeSort`、
安定性は `filter_mergeSort_eq` と `filter_mergeSort_key_eq`
（等しいキーを持つ要素だけを取り出すと、並べ替えの前後で
列が一致する、という形）として置かれ、いずれも公理検査で
標準公理のみに依存することが確認されている。
前置きの定理は全部で24件である。
デモ語彙には、これらを使って数行のタクティクで書かれた
整列性と安定性の法則が入り、法則8件が証明済みである（実測）。
上の手書きの証明は、その材料がどこから来たかを示す記録として残す。
証明していない性質は、差分テストが有限個の入力で押さえる。
第1章の両輪が、ここでも働いている。

並べ替えの家族も広がった。`sort-keys` / `sort-values` と
その逆順形、`inv-sort-by` が翻訳できるようになった。
`natural-sort` は、実測と Factor のソース確認の結果、
「数値部分を数として比べる」ものではなく、`sort` の
非推奨の別名であることが分かった。文字列としては
`"a10"` が `"a2"` より前に来る辞書式順序であり、橋は
`sort` として翻訳する。名前から意味を推測せず、実測で
確かめるという第6章の規律が、ここでも効いた形である。

## 2.6 読者が回す

`seq-demo` 語彙の全体は次の通りである。
リポジトリ直下に `seq-demo/seq-demo.factor` として置く。
`USING:` の各語彙は、宣言ワードの `factor.lean.decl`、
`filter` / `map` の `sequences`、`>=` の `math`、
`<=>` の `math.order`、`sort-with` の `sorting`、
`dur` / `pitch` の `music` である。`kernel` は
基本ワード用に常に入れておくものである。
`"tactic"` 欄の中身は §2.3 と §2.5 の証明を
文字列にしたものである。なお `law_totalDur_up` という名前は
`music` 語彙側の宣言と内容が異なるため使えない。
同名で内容の違う法則宣言は衝突として報告される
（実際に試して確認した）ので、名前を変えてある。

```factor
USING: factor.lean.decl kernel math math.order music sequences sorting ;
IN: seq-demo

LEAN-TYPES: { { "phrase" "Phrase" } { "ratio" "Rat" } { "dur" "Rat" }
              { "freqs" "List (Option Rat)" } { "n" "Nat" }
              { "xs" "List Rat" } { "ys" "List Rat" } } ;

! long-notes: keep notes of at least one beat.
: long-notes ( phrase -- phrase' ) [ dur 1 >= ] filter ;

! pitches: the pitch ratio of every note.
: pitches ( phrase -- freqs ) [ pitch ] map ;

! asc: sort numbers ascending.
: asc ( xs -- ys ) [ <=> ] sort-with ;

LAWS: {
  H{ { "name" "law_up_seq" }
     { "statement" "∀ (a b : Phrase) (r : Rat), up (seq a b) r = seq (up a r) (up b r)" } }
  H{ { "name" "law_seq_assoc" }
     { "statement" "∀ (a b c : Phrase), seq (seq a b) c = seq a (seq b c)" } }
  H{ { "name" "law_retro_seq" }
     { "statement" "∀ (a b : Phrase), retro (seq a b) = seq (retro b) (retro a)" } }
  H{ { "name" "law_up_length" }
     { "statement" "∀ (p : Phrase) (r : Rat), (up p r).length = p.length" } }
  H{ { "name" "law_longNotes_idem" }
     { "statement" "∀ (p : Phrase), longNotes (longNotes p) = longNotes p" } }
  H{ { "name" "law_asc_length" }
     { "statement" "∀ (xs : List Rat), (asc xs).length = xs.length" } }
  H{ { "name" "law_up_fusion" }
     { "statement" "∀ (p : Phrase) (r s : Rat), up (up p r) s = up p (r * s)" }
     { "tactic" "intro p r s\n  induction p with\n  | nil => rfl\n  | cons n ns ih =>\n      show transposeNote (transposeNote n r) s :: up (up ns r) s\n        = transposeNote n (r * s) :: up ns (r * s)\n      rw [ih]\n      congr 1\n      show (⟨ Option.map (fun x => x * s) (Option.map (fun x => x * r) (pitch n)), dur n ⟩ : Note)\n        = ⟨ Option.map (fun x => x * (r * s)) (pitch n), dur n ⟩\n      cases hp : pitch n with\n      | none => rfl\n      | some q => simp [Rat.mul_assoc]" } }
  H{ { "name" "law_totalDur_up_ind" }
     { "statement" "∀ (p : Phrase) (r : Rat), totalDur (up p r) = totalDur p" }
     { "tactic" "intro p r\n  have h : ∀ (q : Phrase) (t : Rat),\n      List.foldl (fun acc n => acc + dur n) t q = t + totalDur q := by\n    intro q t\n    induction q generalizing t with\n    | nil => simp [totalDur, Rat.add_zero]\n    | cons n ns ih =>\n        show List.foldl (fun acc n => acc + dur n) (t + dur n) ns\n          = t + totalDur (n :: ns)\n        rw [ih]\n        show (t + dur n) + totalDur ns\n          = t + List.foldl (fun acc n => acc + dur n) (0 + dur n) ns\n        rw [ih, Rat.zero_add, Rat.add_assoc]\n  induction p with\n  | nil => rfl\n  | cons n ns ih =>\n      show totalDur (transposeNote n r :: up ns r) = totalDur (n :: ns)\n      show List.foldl (fun acc n => acc + dur n) (0 + dur (transposeNote n r)) (up ns r)\n        = List.foldl (fun acc n => acc + dur n) (0 + dur n) ns\n      rw [h, h, ih]\n      rfl" } }
  H{ { "name" "law_asc_sorted" }
     { "statement" "∀ (xs : List Rat), SortedBy (fun a b => decide (a ≤ b)) (asc xs)" }
     { "tactic" "intro xs\n  have hle : leOfCompare (fun a b : Rat => ordOfLe (fun a1 b2 : Rat => decide (a1 ≤ b2)) a b)\n      = (fun a b : Rat => decide (a ≤ b)) := by\n    funext a b\n    by_cases h : a ≤ b <;> by_cases h2 : b ≤ a <;>\n      simp [leOfCompare, ordOfLe, h, h2]\n  have hpair : (asc xs).Pairwise (fun a b => decide (a ≤ b) = true) := by\n    show (List.mergeSort xs _).Pairwise _\n    rw [hle]\n    exact List.pairwise_mergeSort\n      (fun a b c hab hbc => by\n        simp only [decide_eq_true_eq] at hab hbc ⊢\n        exact Rat.le_trans hab hbc)\n      (fun a b => by\n        by_cases h : a ≤ b\n        · simp [h]\n        · have hba : b ≤ a := Std.le_of_not_ge h\n          simp [hba])\n      xs\n  have hsorted : ∀ l : List Rat,\n      l.Pairwise (fun a b => decide (a ≤ b) = true) →\n      SortedBy (fun a b => decide (a ≤ b)) l := by\n    intro l\n    induction l with\n    | nil => intro _; trivial\n    | cons a l ih =>\n        intro h\n        cases l with\n        | nil => trivial\n        | cons b rest =>\n            constructor\n            · exact (List.pairwise_cons.mp h).1 b (by simp)\n            · exact ih (List.pairwise_cons.mp h).2\n  exact hsorted _ hpair" } }
} ;

CASES: {
  H{ { "name" "longNotes-case" }
     { "lean" "longNotes [⟨some 1, 1/2⟩, ⟨some (9/8), 1⟩, ⟨some (5/4), 2⟩]" }
     { "factor" [ { { 1 1/2 } { 9/8 1 } { 5/4 2 } } long-notes ] } }
  H{ { "name" "longNotes-empty" }
     { "lean" "longNotes []" }
     { "factor" [ { } long-notes ] } }
  H{ { "name" "pitches-single" }
     { "lean" "pitches [⟨some (3/2), 1⟩]" }
     { "shape" "list" }
     { "factor" [ { { 3/2 1 } } pitches ] } }
  H{ { "name" "asc-case" }
     { "lean" "asc [3, 1, 2, 1]" }
     { "factor" [ { 3 1 2 1 } asc ] } }
  H{ { "name" "asc-empty" }
     { "lean" "asc []" }
     { "factor" [ { } asc ] } }
} ;
```

検証は、リポジトリ直下をカレントディレクトリとして、
次の内容のファイル（例えば `run-seq-demo.factor`）を
実行する形が確実である（Lean が PATH 上にあること）。
第1章の `V:` 例と同じく、`-roots=$PWD` で
リポジトリ直下を語彙ルートとして渡す。

```factor
USING: factor.lean prettyprint assocs kernel ;
"seq-demo" verify-factor-vocab
dup "proved" of .
dup "unproved" of .
dup "passed" of .
dup "failed" of .
dup "unsupported" of .
"dependencies" of .
```

```sh
factor -roots=$PWD run-seq-demo.factor
```

依存する `music` 語彙は自動で取り込まれ、
その法則とケースも一緒に検証される。
型宣言もマージされる。同じスロットに同じ型を
宣言し直すのは問題ないが、依存語彙と違う型を
宣言すると衝突として報告され、黙って一方は選ばれない。
法則・ケースの同名衝突も同様である。

報告の要点は次の通りである（実際の出力）。

```text
proved:
{ "law_retro_retro" "law_transposeNote_one" "law_stretchNote_one"
  "law_totalDur_singleton" "law_totalDur_seq" "law_totalDur_up"
  "law_up_seq" "law_seq_assoc" "law_retro_seq" "law_up_length"
  "law_longNotes_idem" "law_asc_length" "law_up_fusion"
  "law_totalDur_up_ind" "law_asc_sorted" }
unproved:
{ }
passed:
{ "totalDur" "freqs" "freqsUp" "retroPitches" "augmentTotal"
  "seqTotal" "parTotals" "retroHead"
  "longNotes-case" "longNotes-empty" "pitches-single"
  "asc-case" "asc-empty" }
failed: { }
unsupported: { }
dependencies: { "music" }
```

`seq-demo` の法則9件はすべて証明済みである。
自動で閉じた6件と、タクティクを添えた3件である。
依存先 `music` の法則6件もすべて証明済みで、未証明は無い。
初稿の時点では `law_totalDur_up` が未証明に残っており、
同じ主張がタクティクの有無で証明済みにも未証明にもなることが
報告の上で見えていた。2026-12-24 に `music` 側へも
タクティクが添えられ、その対照は記録の中にだけ残る。
差分テストは空列と単一要素の境界ケースを含み、
すべて合格している。`dependencies` 欄は、
取り込まれた依存語彙の一覧である。ここでは `music` だけが
取り込まれたことが分かる。
報告には法則とケースの出所を示す `law-vocabs` / `case-vocabs`
欄も付くようになった（2026-12-24）。`law_totalDur_up` が
`music`、`law_totalDur_up_ind` が `seq-demo` と引けるので、
依存先の法則と自分の法則は報告の上でも見分けられる。
ケース宣言の `"shape" "list"` は、結果の表示形の指定である。
要素が2つの列は、橋の正準表示では組 `⟨a, b⟩` と
区別がつかなくなるため、「これは列として表示せよ」と
明示する欄である。`pitches-single` の結果は要素1つなので
実は区別がつくが、列であることを明示しておく書き方として
置いてある。他のケースは結果が列であることが表示から
明らかなので、この欄は無い。

## 2.7 この先

列の法則への取り組みは、標準補題に帰着するか、
帰納法で示すか、主張の形を整えてから材料を探すか、
の3段階だった。いずれも最後は、主張だけの宣言か、
タクティクを添えた宣言かに帰着する。
続く章では、コンビネータの法則
（`cleave` / `spread` / `bi` / `tri` と引用の写像）、
タプルから構造体への翻訳、そして部分性——
例外を投げ得るワードと全域な部分集合の境界——を扱う。
境界の外側は消えない。相互再帰、範囲外ワードを含む
語彙全体の巻き添え、比較関数の性質の保証は、
いずれも橋の外に残る。休符の境界は模型の移行で消えたが、
それは境界が無くなったのではなく、場合分けの義務が
音高を使う側へ移ったということである。範囲の内側では、
効果宣言と帰納法が、列についての主張を
機械で確かめる道具になる。
