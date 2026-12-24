# 第3章 コンビネータ：引用の写像

Factor では、引用 `[ ... ]` が値である。スタックに積み、配列に入れ、別のワードへ渡し、後
で `call` して実行できる。高階関数の章で問うべきは、この引用が Lean 側で何になるかである。
結論を先に言えば、答えは1つではない。引用の行き先は3通りある。第一に、その場で展開されて
消えるもの。第二に、Lean のラムダ式 `fun x => ...` になるもの。第三に、型宣言で与えられ
た関数型の変数として残るもの。どれになるかは、引用を受け取るコンビネータで決まる。この区
別が見えれば、リテラルとして書かれた引用についての法則はたいてい「両辺が同じ式になる」こ
との確認に帰着する（§3.2）。ただし、任意の引用についての一般の法則——例えば「`bi` と
`cleave` は常に対等である」——がそのまま証明できるわけではない。関数型の変数を使って述べ
られる法則は、§3.4 で見る特定の形のものに限られ、`bi` /`cleave` / `compose` に変数の引用
を渡す形は現在の橋では翻訳できない（§3.5 で実測を示す）。

注意は第1章・第2章と同じである。証明されるのは翻訳された Lean 定義についての性質であり、
翻訳の正しさは差分テストで確かめる。型の宣言は主張であって、誰も保証しない。純粋性は必要
条件であって十分条件ではない。本章の終わりでは、引用まわりで実際に踏んだ境界を示す。執筆
中に見つけて直した橋の不具合も1つ、経緯ごと正直に示す。

## 3.1 引用の3つの行き先

まず、用語を揃える。コンビネータとは、引用を受け取って実行の仕方を決めるワードである。本
章で扱うのは次のものである。`dip` は頂上の値を脇に置いて、その下に対して引用を実行し、脇
の値を戻す。`keep` は頂上に対して引用を実行し、元の値も残す。`bi` は同じ値に2つの引用を
それぞれ適用する。`bi@` は同じ引用を2つの値にそれぞれ適用する。`cleave` は引用の配列を受
け取り、同じ値にすべて適用する（`bi` の一般化である）。`curry` は値を引用の先頭に固定し、
新しい引用を作る。`compose` は2つの引用を繋いで1つの引用にする。`call` は引用を実行する。
名前の付け方には規則がある。無印（`bi`、`tri`）は同じ値に複数の引用を適用し、`@` 付き（`bi@`、
`tri@`）は同じ引用を複数の値に適用し、`*` 付き（`bi*`、`tri*`）は複数の値に別々の引用を
対応させて適用する。`cleave` は `bi` の、`spread` は `bi*` の、それぞれ引用を配列で渡す
版である。例えば `1 2 { [ 1 + ] [ 2 * ] } spread` は、値 `1` に `[ 1 + ]` を、値 `2` に
`[ 2 * ]` を適用して `2` と `4` を残す（実測）。`tri` / `tri@` / `tri*` はこれらの3つ版
である。

題材は、`music` 語彙を使う小さな語彙 `comb-demo` である。まず数値の例で、実行の様子を見
る。

```factor
: dip-sum ( x y -- z ) [ 1 + ] dip + ;
: keep-sum ( x -- z ) [ 1 + ] keep + ;
: bi-sum ( x -- z ) [ 1 + ] [ 2 * ] bi + ;
: cleave-sum ( x -- z ) { [ 1 + ] [ 2 * ] } cleave + ;
: biat-sum ( x y -- z ) [ 1 + ] bi@ + ;
: compose-sum ( x -- z ) [ 1 + ] [ 2 * ] compose call ;
: sequential-sum ( x -- z ) 1 + 2 * ;
: curry-sum ( x y -- z ) [ + ] curry call ;
```

```factor
10 3 dip-sum .      ! => 14
10 keep-sum .       ! => 21
10 bi-sum .         ! => 31
10 cleave-sum .     ! => 31
10 20 biat-sum .    ! => 32
10 compose-sum .    ! => 22
10 3 curry-sum .    ! => 13
```

`dip-sum` では、`[ 1 + ] dip` が `y` を脇に置いて `x` に 1 を足し、`y` を戻すので、残る
のは `x + 1` と `y` で、和は 14 である。`keep-sum` は `x + 1` と元の `x` を足して 21。
`bi-sum` と `cleave-sum` はどちらも `(10 + 1) + (10 * 2)` で 31 になる。この一致は偶然で
はなく、後で法則として証明する。

型宣言は第2章と同じ形で、スロット名に Lean の型を対応付ける。引用型のスロットについては§
3.4 で扱う。ここでは `x` / `y` / `z` が `Rat` であることだけが要る。

翻訳結果はこうなる（実際の出力）。

```lean
def dipSum (x : Rat) (y : Rat) : Rat := ((x + 1) + y)

def keepSum (x : Rat) : Rat := ((x + 1) + x)

def biSum (x : Rat) : Rat := ((x + 1) + (x * 2))

def cleaveSum (x : Rat) : Rat := ((x + 1) + (x * 2))

def biatSum (x : Rat) (y : Rat) : Rat := ((x + 1) + (y + 1))

def composeSum (x : Rat) : Rat := ((x + 1) * 2)

def sequentialSum (x : Rat) : Rat := ((x + 1) * 2)

def currySum (x : Rat) (y : Rat) : Rat := (x + y)
```

引用はどこにも残っていない。これが第一の行き先である。橋は記号スタック上でワード本体を実
行するので、リテラルとして書かれた引用は、コンビネータがそれを実行する時点で、その場で展
開できる。`dip` は「脇に置く」操作だが、記号スタック上では単に下の式を書き換えることであ
り、`bi` は同じ式を2つの引用でそれぞれ書き換えることである。`compose` は引用同士を繋いだ
新しい引用を作るが、直後の `call` がそれを展開する。`curry` で固定された値も、展開の時点
で式に埋め込まれる。結果として、ラムダ式は現れない。

第二の行き先は、第1章・第2章で既に見たものである。`map`、`filter`、`reduce`、`sort-with`
のような「列の要素ごとに引用を実行する」コンビネータでは、引用は要素を束縛するラムダ式に
なる。`up` の翻訳を思い出してほしい。

```lean
def up (phrase : Phrase) (ratio : Rat) : Phrase := List.map (fun n => transposeNote n ratio) phrase
```

`[ transpose-note ] curry map` の引用は、`curry` で固定された `ratio` を取り込んだ形でラ
ムダ式になっている。要素が何であるかは実行時まで決まらないので、展開では済まず、関数とし
て残すしかない。ここが第一の行き先との分かれ目である。「引用の中身が翻訳時にすべて決まっ
ているか」ではなく、「引用が、まだ存在しない値に対して実行されるか」が分かれ目である。
`dip` の引用は既にある式に対して実行されるので展開でき、`map` の引用は将来の要素に対して
実行されるのでラムダ式になる。

第三の行き先は、引用そのものが入力として渡される場合である。その場合は引用の中身が翻訳時
に存在しないので、関数型の変数として残る。§3.4 で扱う。

## 3.2 展開されるコンビネータの法則

第一の行き先では、法則の証明は短い。両辺が同じ Lean 式に展開されるからである。
`comb-demo` に宣言した法則は次の通りで、いずれもタクティクを添えずに証明済みになった（§
3.6）。

```lean
∀ (x y : Rat), dipSum x y = (x + 1) + y
∀ (x : Rat), keepSum x = (x + 1) + x
∀ (x : Rat), biSum x = cleaveSum x
∀ (x y : Rat), biatSum x y = (x + 1) + (y + 1)
∀ (x : Rat), composeSum x = sequentialSum x
∀ (x y : Rat), currySum x y = x + y
```

中でも `bi` と `cleave` の一致は、コンビネータ同士の関係を述べた法則である。証明は、定義
を展開すれば両辺が `((x + 1) + (x * 2))` になること、そのものである。人間が書くならこう
なる。

```lean
theorem law_bi_cleave :
    ∀ (x : Rat), biSum x = cleaveSum x := by
  intro x
  rfl
```

`rfl` は反射律で、両辺が定義的に等しいときに閉じる。公理は標準公理のみである（検証記録参
照）。ただし、この短さには留保が付く。証明されているのは、展開された式同士の一致である。
「`bi` と `cleave` が一般に同じ働きをする」という主張ではない。引用がリテラルで書かれて
いるこの例では、橋が両方を同じ式に展開した、というのが正確な言い方である。一般の述語——任
意の引用についての法則——は、第三の行き先、関数型の変数を使って述べる必要がある。それは §
3.4 の仕事である。ここで分かれ目になるのは、配列がリテラルかどうかではなく、引用そのもの
がリテラルかどうかである。`cleave-sum` の `{ [ 1 + ] [ 2 * ] }` は引用リテラルの配列なの
で展開されるが、変数の引用を入れた配列 `{ fq gq }` を `cleave` に渡す形は、現在の橋では
翻訳できない（§3.5）。

`compose` についても同じである。`compose-sum` と、引用を使わずに書いた `sequential-sum`
は、同じ式に展開される。合成の結合律も、リテラルの範囲では同様に閉じる。

```factor
: compose3a ( x -- z ) [ 1 + ] [ 2 * ] compose [ 3 + ] compose call ;
: compose3b ( x -- z ) [ 1 + ] [ 2 * ] [ 3 + ] compose compose call ;
```

```lean
def compose3a (x : Rat) : Rat := (((x + 1) * 2) + 3)

def compose3b (x : Rat) : Rat := (((x + 1) * 2) + 3)
```

法則 `∀ (x : Rat), compose3a x = compose3b x` もタクティクなしで証明済みである。括弧の付
け方が違っても、展開結果は同じである。

`curry` の例も見ておく。`curry-sum` の実行時、スタックは `x` の上に `y` が載った状態であ
る。`[ + ] curry` は頂上の `y` を固定して `[ y + ]` という引用を作る。固定された値は引用
の先頭に置かれるので、`call` の時点では `x` が下に残っており、`x y +` の順に実行される。
`+` は交換可能なので順序は結果に現れないが、`[ - ] curry` なら `10 3` に対して
`10 - 3 = 7` になることで順序が確認できる（実測）。展開結果は `(x + y)` で、固定された値
が式の中に埋め込まれていることが分かる。音楽の例では、`up` の
`[ transpose-note ] curry map` がこれに当たる。ただし `up` では直後に `map` が来るため、
引用は展開されずラムダ式になった（§3.1）。同じ `curry` でも、次に来るコンビネータで行き
先が変わるのである。`curry` した引用をその場で `call` する形も書ける。

```factor
:: up-curry ( phrase ratio -- phrase' )
    phrase ratio [ up ] curry call ;
```

```lean
def upCurry (phrase : Phrase) (ratio : Rat) : Phrase := up phrase ratio
```

法則 `∀ (p : Phrase) (r : Rat), upCurry p r = up p r` もタクティクなしで証明済みである。

## 3.3 実例：binary と variations

実在のコードでコンビネータの使い方を見る。`music.forms` 語彙の `binary` は AABB 形式のフ
ォーマッタで、`bi@` を使う。

```factor
: binary ( a b -- phrase )
    [ 2 rep ] bi@ seq ;
```

`rep` はフレーズを指定回数繰り返すワードである。`[ 2 rep ] bi@` は同じ引用を `a` と `b`
の両方に適用し、`seq` で連結する。ただし `music.forms` 語彙全体は、第2章で見た通り
`rest-note?` のために検証対象にならない。そこで `comb-demo` には、同じ形を写した
`binary-demo` と `rep-demo` を置いた。

```factor
:: rep-demo ( phrase n -- phrase' )
    n [ phrase ] replicate concat ;

: binary-demo ( a b -- phrase )
    [ 2 rep-demo ] bi@ seq ;
```

```lean
def repDemo (phrase : Phrase) (n : Nat) : Phrase := List.flatten (List.replicate n phrase)

def binaryDemo (a : Phrase) (b : Phrase) : Phrase := seq (repDemo a 2) (repDemo b 2)
```

法則は「AABB は AA と BB の連結」である。

```lean
∀ (a b : Phrase), binaryDemo a b = seq (seq a a) (seq b b)
```

これもタクティクなしで証明済みである。`repDemo a 2` が `seq a a` に展開されることは
`replicate` と `concat` の標準補題の範囲であり、自動証明が届く。実行例と差分テストのケー
スは §3.6 にある。

もう1つの実例が `variations` である。主題と、変奏の引用の列を受け取る。

```factor
:: variations ( theme quots -- phrase )
    theme 1array quots [ theme swap call( a -- b ) ] map append concat ;
```

ここでは引用が値として渡されてくる。`quots` は引用の配列であり、各要素は主題を受け取って
フレーズを返す。本体の読み方を確認しておく。`theme 1array` は主題だけを含む配列
`[ theme ]`、つまり「フレーズの列」である。`quots [ theme swap call( a -- b ) ] map` は
各引用に主題を適用した結果の列で、これもフレーズの列である。`append` はこの2つの列同士を
連結し、`concat` はフレーズの列を1つのフレーズに平坦化する。連結と平坦化は別の操作なので、
両方が要る。翻訳結果（§3.4）では `List.flatten ([ theme ] ++ List.map ...)` となり、
`append` が `++` に、`concat` が `List.flatten` に対応する。`call( a -- b )` は、引用の
効果が「1つ受け取って1つ返す」ことの注釈である。`a` と `b` は注釈の中のスロット名で、任
意の名前でよい。`comb-demo` の型宣言にある `"a"` /`"b"`（`binary-demo` のスロット用）と
は無関係であり、注釈を `call( p -- q )` と書き換えても翻訳結果は変わらないことを実測で確
認した。Factor のコンパイラはこの注釈を使ってスタック効果を検査する。注釈が実際の効果と
食い違えば、Factor 側でコンパイルが失敗する（実測で確認した）。橋の側では、この注釈自体
は翻訳の材料にはならない。翻訳を決めるのは型宣言である。次節で見る。

`comb-demo` には同じ形の `variations-demo` を置いた。翻訳結果はこうである。

```lean
def variationsDemo (theme : Phrase) (quots : List (Phrase → Phrase)) : Phrase := List.flatten (([ theme ] ++ List.map (fun x => x theme) quots))
```

## 3.4 引用型のスロット

引用が入力として渡される場合、型宣言に関数型を書く。`comb-demo` の宣言から抜粋する。

```factor
LEAN-TYPES: { { "phrase" "Phrase" } { "theme" "Phrase" }
              { "quot" "Phrase → Phrase" }
              { "quots" "List (Phrase → Phrase)" } } ;
```

`Phrase → Phrase` は「フレーズを受け取ってフレーズを返す関数」の型である。`quots` はその
列である。効果宣言 `( theme quots -- phrase )` のスロット名が型で置き換えられると、Lean
の型は `Phrase → List (Phrase → Phrase) → Phrase` になる。第1章の核心——効果宣言が型にな
る——は、引用型のスロットでもそのまま成り立つ。ただし、ここでも宣言は主張である。`quots`
の要素が本当にフレーズからフレーズへの関数であることは、宣言した側が引き受ける。型宣言を
書き忘れれば、橋は推測せず「no Lean type for slot: quot」と報告して止まる（実測で確認し
た）。

翻訳結果の `fun x => x theme` が、第三の行き先の姿である。`x` は引用型の変数で、
`x theme` はその適用である。引用の中身は存在しないので、適用の形だけが残る。法則は、この
変数についての主張として述べられる。

```lean
∀ (theme : Phrase), variationsDemo theme [] = theme
∀ (theme : Phrase) (q : Phrase → Phrase),
  variationsDemo theme [q] = seq theme (q theme)
```

どちらもタクティクなしで証明済みである。後者を人間の手で段階的に証明すると、ラムダ式の扱
いが見える。

```lean
theorem law_variations_one :
    ∀ (theme : Phrase) (q : Phrase → Phrase),
      variationsDemo theme [q] = seq theme (q theme) := by
  intro theme q
  show List.flatten ([ theme ] ++ List.map (fun x => x theme) [q])
    = seq theme (q theme)
  simp [seq]
```

`show` で定義を展開した時点のゴールは次の通りである。

```text
theme : Phrase
q : Phrase → Phrase
⊢ ([theme] ++ List.map (fun x => x theme) [q]).flatten = seq theme (q theme)
```

`List.map (fun x => x theme) [q]` は、要素1つの列への map である。ラムダ式を実際の引数に
適用する計算をβ簡約と呼ぶ。ここでは `(fun x => x theme) q` が `q theme` になることがそれ
に当たる。`simp [seq]` はこの β簡約と、列の連結・平坦化の簡単化をまとめて行い、ゴールを
閉じる。公理は `propext` のみである（検証記録参照）。

なお、ここで証明したのは `quots` が空列と単一要素の場合だけである。任意の長さの `quots`
についての法則も述べることはできる。例えば長さの法則
`(variationsDemo theme quots).length = theme.length + (quots.map (fun q => (q theme).length)).sum`
は、主張だけの宣言では自動証明に届かなかったが（実測）、`intro theme quots` の後に
`simp only [variationsDemo, List.length_flatten, List.map_append, List.sum_append, List.map_cons, List.map_nil, List.sum_cons, List.sum_nil, Nat.add_zero, List.map_map, Function.comp_def]`
というタクティクを添えれば証明でき、公理は `propext` のみである（実測）。連結についての
法則は本章では示さない。

もう1つ、η変換に触れる例を置く。引用を1つ受け取って主題に適用するだけのワードは、素直に
は直接 `call` する形で書ける（§3.5）。ここではあえて `map` 経由の形を置く。η変換と、部分
的な `head!` が翻訳に紛れ込む様子を見るための教材である。

```factor
:: apply-via-map ( phrase quot -- phrase )
    phrase 1array [ quot call( a -- b ) ] map first ;
```

```lean
def applyViaMap (phrase : Phrase) (quot : Phrase → Phrase) : Phrase := List.head! (List.map (fun x => quot x) ([ phrase ]))
```

翻訳結果に現れる `List.head!` の `!` は、部分的な操作であることの印である。`head!` は列
の先頭を返すが、空列に対しては例外ではなく、型の既定値（`Inhabited` の `default`）を返す。
音符の既定値は `⟨some 1, 1⟩` と定義されているので、`List.head! ([] : List Note)` は `⟨some 1, 1⟩`
になる（実測）。一方、Factor の `first` は空列で例外を投げる（実測）。この定義では対象が
`[ phrase ]` という単一要素の列なので空列の場合には到達せず、対応は保たれる。しかし翻訳
の段階で既に部分的な操作が入り込んでいることは、部分性を扱う章への伏線として覚えておいて
ほしい。`fun x => quot x` は「引数をそのまま `quot` に渡す関数」で、`quot` そのものと等
しい。この同一視を η変換と呼ぶ。法則は次の通りである。

```lean
∀ (p : Phrase) (q : Phrase → Phrase), applyViaMap p q = q p
```

これはタクティクなしでは証明済みにならなかった（実測で確認した）。理由も実測で特定できる。
橋の自動証明（パレット）は
`first | rfl | decide | simp [定義名...] | simp [定義名..., Rat.zero_add, Rat.add_zero]`
という候補列で、`intro` を含まない。この法則文に対して `rfl` は、ゴールが `∀` で始まって
等式の形をしていないため使えない。`decide` は `∀` についての決定可能性を合成できない。
`simp [applyViaMap]` は定義を展開して
`∀ (p : Phrase) (q : Phrase → Phrase), [q p].head! = q p` まで進むが、`head!` を消す補題
が適用されずに止まる。`intro p q` してからでも `simp [applyViaMap]` は同じ所で止まること
を確認した。タクティクを添えれば短い。

```lean
theorem law_applyViaMap :
    ∀ (p : Phrase) (q : Phrase → Phrase),
      applyViaMap p q = q p := by
  intro p q
  rfl
```

`List.map (fun x => quot x) [phrase]` はβ簡約で `[quot phrase]` になり、先頭取得で
`quot phrase` が残る。すべて定義的な計算なので `rfl` で閉じ、公理には依存しない。
`comb-demo` の宣言にはこのタクティクを添えてあり、証明済みになっている（§3.6）。自動で閉
じるかどうかは、法則の難しさではなく形で決まる、という第2章の教訓がここでも効く。

最後に、`dip` がラムダ式の中で働く実例を見る。`music.forms` の `canon` は、カノンの各声
部を `map` で作る際に、次の形を使う。

```factor
n <iota> [ [ phrase delay interval ] dip (canon-voice) ] map ;
```

`canon` の引数は、主題 `phrase`、声部ごとの遅延量 `delay`（拍数）、声部ごとの移調比
`interval`、声部数 `n` である。`n <iota>` は `{ 0 1 ... n-1 }` という声部番号の列を作り、
`map` が番号ごとに声部を作る。非公開ワード `(canon-voice)` は
`( phrase delay interval k -- voice )` という効果で、主題を `interval` の `k` 乗で移調し、
`k * delay` 拍だけ遅らせる。`map` の引用の中で、`[ phrase delay interval ] dip` が声部番
号 `k` の下に主題・遅延・音程を差し込む。引用 `[ phrase delay interval ]` はローカル変数
を捕捉しているのではない。実行されるとローカルの値をスタックに積む引用であり、`dip` がそ
れを `k` の下で実行する。値の受け渡しを引用の実行として書く、Factor の常套句である。
`comb-demo` には簡略版を置いた。

```factor
:: voice-demo ( phrase ratio k -- phrase )
    phrase ratio up ;

:: voices-demo ( phrase ratio n -- voices )
    n <iota> [ [ phrase ratio ] dip voice-demo ] map ;
```

```lean
def voiceDemo (phrase : Phrase) (ratio : Rat) (k : Nat) : Phrase := up phrase ratio

def voicesDemo (phrase : Phrase) (ratio : Rat) (n : Nat) : List Phrase := List.map (fun x => voiceDemo phrase ratio x) (List.range n)
```

`dip` の差し込みは翻訳時に解消され、ラムダ式 `fun x => voiceDemo phrase ratio x` が残る。
ローカルの `phrase` と `ratio` は、ラムダ式の外側の変数として取り込まれている。法則
`∀ (p : Phrase) (r : Rat) (n : Nat),(voicesDemo p r n).length = n` もタクティクなしで証
明済みである。なお `voice-demo` は声部番号 `k` を使わない簡略版であり、実際のカノンのよ
うに番号で移調量を変える計算は含んでいない。それでも `k` が引数として残るのは、効果宣言
`( phrase ratio k -- phrase )` に `k` があり、`(canon-voice)` の形を写しているためである。
`k` の型を `Nat` と宣言する根拠は、`<iota>` の要素が自然数であり、翻訳では
`List.range n` の要素（`Nat`）がそのまま渡ることにある。`voices-demo` との対応では、
`ratio` が固定の移調比に当たり、`delay` と番号による変化は省略されている。

## 3.5 境界：翻訳できないコンビネータと、直した橋の不具合

対応範囲を正確に言っておく。橋がテンプレートを持つコンビネータは、`map` /`reduce` /
`filter` / `curry` / `call` /`dip` / `keep` / `bi` / `bi@` /`cleave` / `compose` と、条
件分岐の `if` / `when` / `unless` である（橋の HELP と照合した）。
2026-12-24 に、`tri` / `tri@` / `tri*`、`bi*`、リテラル引用の
`spread`、`2dip` / `3dip` のテンプレートも加わった。
初稿の時点ではこれらは範囲外であり、例えば `tri` を使う語彙を
検証すると、報告は次のようになっていた（当時の実際の出力の要点）。

```text
unsupported: { "tri" }
errors: { "untranslatable word: tri (in vocabulary comb-bad)" }
```

黙って誤訳されるのではなく、名前と理由が返る。ただし、範囲外のワードが1つあるとその語彙
全体の翻訳が止まるのは第2章と同じで、他のワードも巻き添えになる。
この性質は今も変わらない。

現在は、デモ語彙 `factor.lean.demo-combinators` で
`tri` 系・`bi*`・リテラル `spread`・`2dip` / `3dip` の
法則7件が証明済み、非対称なケース7件が合格する（実測）。
書き換えによる回避策も、記録として残しておく。
`tri` は引用3つの `cleave` に、`bi*` とリテラルの `spread` は
`dip` の形に、`2dip` / `3dip` は `dip` の入れ子に書き換えられる。
実コードの形のまま検証できるようになったことが、今回の変化である。
残る範囲外は `execute`（ワードオブジェクトの実行。原理的に範囲外）と、
変数の列に対する `spread` である。

```factor
: tri-sum ( x -- z ) { [ 1 + ] [ 2 * ] [ 3 + ] } cleave + + ;
: bistar-sum ( x y -- z ) [ 1 + ] dip 2 * + ;
: twodip-sum ( x y z -- w ) [ [ 1 + ] dip ] dip + + ;
```

これらは翻訳でき、`triSum x = (x + 1) + ((x * 2) + (x + 3))` などの法則も主張だけの宣言
で証明済みになった（実測）。`tri@` も `[ [ 1 + ] bi@ ] dip 1 +` の形に書き換えて翻訳でき
ることを確認した。リテラルの引用で書かれている限り、書き換えが回避策になる。

一方、`execute` は事情が違う。`call` が引用（callable）を受け取り、注釈や型宣言から効果
が分かるのに対して、`execute` はワードオブジェクトを受け取る（効果宣言は `( word -- )`）。
実行されるワードの本体も型も橋には渡らないので、翻訳の材料が原理的に存在しない。変数の列
に対する `spread` も現在の橋では翻訳できない。`zip` して `map` の中で取り出した引用を
`call` する形は「計算で作った関数値の実行」として報告される（実測、後述）。これらの形は
書き換えでは済まないので、検証したいワードを範囲外ワードの無い語彙へ分けて置くのが回避策
である。

次に、引用型のスロットまわりで、どの形が通り、どの形が落ちるかを示す。結論を先に言えば、
`map` のラムダ式の中で `call` する形（`variations-demo`、`apply-via-map`）も、引用型のス
ロットを直接 `call` する一番素直な形も、どちらも通る。ただし直接の形は、本章を書く過程で
見つけて直した橋の不具合のために、しばらく落ちていた。その経緯は、検証の習慣が橋自体の検
査にもなる例として、短く記録しておく。

```factor
:: apply-quot ( phrase quot -- phrase )
    phrase quot call( a -- b ) ;
```

型宣言は `quot` が `Phrase → Phrase` で、効果も正しい。Factor 側でも問題なく動く形である。
法則 `∀ (p : Phrase) (q : Phrase → Phrase), applyQuot p q = q p` を主張だけの宣言で置き、
差分テストのケース（`{ { 1 1 } }` に `[ 3/2 up ]` を適用する）を添えて検証すると、報告は
次のようになる（実際の出力。`proved` には依存先 `music` の法則も混ざるので、該当分だけを
示す）。

```text
proved: { ... "law_applyQuot" }
passed: { ... "applyQuot-case" }
failed: { }
```

タクティクなしで法則が証明済みになり、ケースも合格する。ところが本章の初稿を書いた時点
（2026-12-19）では、同じ検証がエラーになっていた（実際の出力）。

```text
output type mismatch in word: apply-quot (got Phrase, want Phrase)
```

「得た型も欲しい型も `Phrase` なのに不一致」という、一見矛盾した報告である。原因は橋の内
部にあった。関数型の文字列を割って戻り型を取り出す処理が、結果を部分文字列（slice）のまま
残しており、型名の文字列との等号比較が、見た目が同じでも失敗していたのである。カリー化し
た型（`Rat → Rat → Rat` のような、戻り型自体が関数型であるもの）では、分割の仕方自体も戻
り型を壊していた。修正は、最初の区切りだけで割り、戻り型を通常の文字列として取り出すこと
である。`map` のラムダ式の中で `call` する形はこの比較を通らないため、不具合の間も翻訳で
きていた。つまり `apply-via-map` は当時、回避策でもあった。現在は η変換と `head!` の教材
として残してある。

この不具合の見つかり方が、本書の方法そのものである。素直な形を書き、法則とケースを定義の
そばに置いて検証を回したら、報告が矛盾した形で返ってきた。宣言や法則の誤りではなく、橋の
誤りであることが、報告の文面から切り分けられた。証明と差分テストは、利用者のコードだけで
なく、道具自体の検査にもなる。なお、この修正は2026-12-19に公開リポジトリの main へ
反映された（`358693f`）。前書きの手順で取得した橋では、直接の形が通る。

直接の形が通るようになったことで、`apply-via-map` と `apply-quot` の等しさも法則として述
べられるようになった。両方に Lean の定義があるからである。
`∀ (p : Phrase) (q : Phrase → Phrase), applyViaMap p q = applyQuot p q` は、`intro p q`
の後に `rfl` というタクティクを添えて証明済みになることを実測で確認した。

関連して、変数の引用を `bi` / `cleave` / `compose` に渡す形も現在の橋では翻訳できない。
`x fq gq bi`、`x { fq gq } cleave`、`x fq gq compose call` はいずれも翻訳できない。
初稿の時点では、きれいな「範囲外」報告ではなく内部エラー
（bounds-error）の形で報告されていた。2026-12-24 の
テンプレート追加に合わせて、変数引用の形は名前を挙げて
報告されるようになった。報告の形は直ったが、翻訳できない
こと自体は変わらない。これが、§3.2
で述べた一般の `bi` = `cleave` 法則を関数型の変数で述べられない理由である。計算で作った
関数値の `call` も範囲外である。例えば、渡された引用に `compose` を適用してから実行する
形は、翻訳できない（実測で確認した）。引用リテラル同士の `compose` は展開できるが、中身
の分からない引用を含む合成は、関数値の計算として残す仕組みが橋に無い。同様に、ローカル変
数を引用の中で直接参照する形（`[ y + ] call` のような書き方）は、Factor 側でもそのままで
はコンパイルできない。ローカルの値は `curry` で固定するか、`canon` の形のように引用の実
行で積むかするのが Factor の書き方であり、橋もそれに追随する。

最後に、効果の注釈と型宣言の関係である。橋が信じるのは `LEAN-TYPES:` の関数型だけであり、
`call( a -- b )` の注釈は翻訳に使われない。注釈は Factor のコンパイラが周囲のスタック効
果と照らして検査するもので、実際の引用の効果と食い違えば Factor 側でコンパイルが失敗する。
しかし注釈が正しくても型宣言が間違っていれば、橋は宣言通りに翻訳する。間違いの捕まり方は
場合による。戻り型を取り違えた宣言（`quot` を `Phrase → List Phrase` と宣言した場合）は、
翻訳時の型不一致として報告された（実測）。実際の引用が2つの値を返す場合（`[ dup ]` を渡
した場合）は、差分テストのケースが失敗し、Factor 実行時の効果検査による `wrong-values`
が報告に残った（実測）。一方、型の上では正しいが意味の違う宣言——`Phrase → Phrase` である
ことは合っているが、どの関数かを取り違えた場合——は型検査では捕まらない。第1章の ratio
/dur の取り違えと同じで、法則と、非対称な入力のケースで守るしかない。

引用型の現在の対応範囲も正確に言っておく。橋の `call` の処理は、関数型の文字列を最初の
`→` で割って引数を1つだけ取る作りであり、1入力1出力の引用型を前提にしている。複数入力の
引用をカリー化して1段ずつ受ける形は、`quot` を `Rat → Rat → Rat` と宣言して1段だけ
`call` し、戻り値の関数型スロットへ受ける形で実測し、法則
`∀ (x : Rat) (q : Rat → Rat → Rat), applyCurried x q = q x` がタクティクなしで証明済みに
なることを確認した。複数出力を組の型で受ける形は、初稿の時点では
未検証だった。2026-12-24 に、出力スロットが複数のワードも
翻訳できるようになった。Lean 側では右入れ子の組
（2出力なら `(q, r)`、3出力なら `(x, y, z)`）を返し、
呼び出し側では射影で別々のスタック値に戻す。
デモ語彙 `factor.lean.demo-two-output` では、2出力・3出力・
再帰する2出力ワード、フレーズの因数分解と展開の往復まで、
法則7件が証明済み、ケース9件が合格する（実測）。
本体の途中で束縛する形も範囲に入った。
ただし組は模型の都合であり、法則の主張では `.1` / `.2` の
射影を書くことになる。スタックの2値と組の1値は、
法則の述べ方の上では同じではない。

## 3.6 読者が回す

`comb-demo` 語彙の全体は次の通りである。リポジトリ直下に `comb-demo/comb-demo.factor` と
して置く。`USING:` の各語彙は、宣言ワードの `factor.lean.decl`、`1array` の `arrays`、
`dip` / `keep` / `bi` / `bi@` /`curry` / `compose` / `call` の `kernel`、`cleave` の
`combinators`、`map` /`first` / `replicate` / `concat` / `<iota>` の `sequences`、`::`
の `locals`、算術の `math`、`up` / `seq` の `music` である。

```factor
USING: arrays factor.lean.decl kernel combinators sequences
    locals math music ;
IN: comb-demo

LEAN-TYPES: { { "x" "Rat" } { "y" "Rat" } { "z" "Rat" }
              { "phrase" "Phrase" } { "ratio" "Rat" }
              { "theme" "Phrase" } { "a" "Phrase" } { "b" "Phrase" }
              { "n" "Nat" }
              { "quot" "Phrase → Phrase" } { "k" "Nat" }
              { "voices" "List Phrase" }
              { "quots" "List (Phrase → Phrase)" } } ;

: dip-sum ( x y -- z ) [ 1 + ] dip + ;
: keep-sum ( x -- z ) [ 1 + ] keep + ;
: bi-sum ( x -- z ) [ 1 + ] [ 2 * ] bi + ;
: cleave-sum ( x -- z ) { [ 1 + ] [ 2 * ] } cleave + ;
: biat-sum ( x y -- z ) [ 1 + ] bi@ + ;
: compose-sum ( x -- z ) [ 1 + ] [ 2 * ] compose call ;
: sequential-sum ( x -- z ) 1 + 2 * ;
: curry-sum ( x y -- z ) [ + ] curry call ;

:: variations-demo ( theme quots -- phrase )
    theme 1array quots [ theme swap call( a -- b ) ] map append concat ;

:: rep-demo ( phrase n -- phrase' )
    n [ phrase ] replicate concat ;

: binary-demo ( a b -- phrase )
    [ 2 rep-demo ] bi@ seq ;

:: up-curry ( phrase ratio -- phrase' )
    phrase ratio [ up ] curry call ;

: compose3a ( x -- z ) [ 1 + ] [ 2 * ] compose [ 3 + ] compose call ;
: compose3b ( x -- z ) [ 1 + ] [ 2 * ] [ 3 + ] compose compose call ;

:: apply-via-map ( phrase quot -- phrase )
    phrase 1array [ quot call( a -- b ) ] map first ;

:: voice-demo ( phrase ratio k -- phrase )
    phrase ratio up ;

:: voices-demo ( phrase ratio n -- voices )
    n <iota> [ [ phrase ratio ] dip voice-demo ] map ;

LAWS: {
  H{ { "name" "law_dipSum" }
     { "statement" "∀ (x y : Rat), dipSum x y = (x + 1) + y" } }
  H{ { "name" "law_keepSum" }
     { "statement" "∀ (x : Rat), keepSum x = (x + 1) + x" } }
  H{ { "name" "law_bi_cleave" }
     { "statement" "∀ (x : Rat), biSum x = cleaveSum x" } }
  H{ { "name" "law_biatSum" }
     { "statement" "∀ (x y : Rat), biatSum x y = (x + 1) + (y + 1)" } }
  H{ { "name" "law_compose_sequential" }
     { "statement" "∀ (x : Rat), composeSum x = sequentialSum x" } }
  H{ { "name" "law_currySum" }
     { "statement" "∀ (x y : Rat), currySum x y = x + y" } }
  H{ { "name" "law_variations_nil" }
     { "statement" "∀ (theme : Phrase), variationsDemo theme [] = theme" } }
  H{ { "name" "law_variations_one" }
     { "statement" "∀ (theme : Phrase) (q : Phrase → Phrase), variationsDemo theme [q] = seq theme (q theme)" } }
  H{ { "name" "law_binaryDemo" }
     { "statement" "∀ (a b : Phrase), binaryDemo a b = seq (seq a a) (seq b b)" } }
  H{ { "name" "law_upCurry" }
     { "statement" "∀ (p : Phrase) (r : Rat), upCurry p r = up p r" } }
  H{ { "name" "law_compose_assoc" }
     { "statement" "∀ (x : Rat), compose3a x = compose3b x" } }
  H{ { "name" "law_applyViaMap" }
     { "statement" "∀ (p : Phrase) (q : Phrase → Phrase), applyViaMap p q = q p" }
     { "tactic" "intro p q\n  rfl" } }
  H{ { "name" "law_voicesDemo_length" }
     { "statement" "∀ (p : Phrase) (r : Rat) (n : Nat), (voicesDemo p r n).length = n" } }
} ;

CASES: {
  H{ { "name" "dipSum-case" }
     { "lean" "dipSum 10 3" }
     { "factor" [ 10 3 dip-sum ] } }
  H{ { "name" "keepSum-case" }
     { "lean" "keepSum 10" }
     { "factor" [ 10 keep-sum ] } }
  H{ { "name" "biSum-case" }
     { "lean" "biSum 10" }
     { "factor" [ 10 bi-sum ] } }
  H{ { "name" "cleaveSum-case" }
     { "lean" "cleaveSum 10" }
     { "factor" [ 10 cleave-sum ] } }
  H{ { "name" "biatSum-case" }
     { "lean" "biatSum 10 20" }
     { "factor" [ 10 20 biat-sum ] } }
  H{ { "name" "composeSum-case" }
     { "lean" "composeSum 10" }
     { "factor" [ 10 compose-sum ] } }
  H{ { "name" "currySum-case" }
     { "lean" "currySum 10 3" }
     { "factor" [ 10 3 curry-sum ] } }
  H{ { "name" "variationsDemo-case" }
     { "lean" "variationsDemo [⟨some 1, 1⟩] [(fun p => up p 2), (fun p => retro p)]" }
     { "factor" [ { { 1 1 } } { [ 2 up ] [ retro ] } variations-demo ] } }
  H{ { "name" "binaryDemo-case" }
     { "lean" "binaryDemo [⟨some 1, 1⟩] [⟨some (3/2), 1⟩]" }
     { "factor" [ { { 1 1 } } { { 3/2 1 } } binary-demo ] } }
  H{ { "name" "upCurry-case" }
     { "lean" "upCurry [⟨some 1, 1⟩] (3/2)" }
     { "factor" [ { { 1 1 } } 3/2 up-curry ] } }
  H{ { "name" "compose3-case" }
     { "lean" "compose3a 10" }
     { "factor" [ 10 compose3a ] } }
  H{ { "name" "applyViaMap-case" }
     { "lean" "applyViaMap [⟨some 1, 1⟩] (fun p => up p (3/2))" }
     { "factor" [ { { 1 1 } } [ 3/2 up ] apply-via-map ] } }
  H{ { "name" "voicesDemo-case" }
     { "lean" "voicesDemo [⟨some 1, 1⟩] 2 3" }
     { "factor" [ { { 1 1 } } 2 3 voices-demo ] } }
} ;
```

ケース宣言の中の引用の対応も確認しておく。`variationsDemo-case` の Factor 側
`{ [ 2 up ] [ retro ] }` は、Lean 側の `[(fun p => up p 2), (fun p => retro p)]` に対応
する。`[ 2 up ]` は、フレーズが下にある状態で `2` を積んで `up` を実行する引用なので、「フ
レーズ `p` を受け取って `up p 2` を返す関数」になる。`[ retro ]` はそのまま
`fun p => retro p` である。`applyViaMap-case` の `[ 3/2 up ]` と `(fun p => up p (3/2))`
も同じ対応である。なお、これらのケースに第2章で見た `"shape"` 欄が無いのは、結果がフレー
ズ——音符の列——であり、表示形 `[⟨1, 1⟩, ...]`（`some` は表示では剥がれる） が組の表示と紛れないためである。`"shape"`
が要るのは、原子の列が組と紛れる場合だけである。

検証は、第2章と同じくファイル実行の形である。リポジトリ直下をカレントディレクトリとして、
次の内容のファイル（例えば `run-comb-demo.factor`）を実行する（Lean が PATH 上にあること）。

```factor
USING: factor.lean prettyprint assocs kernel ;
"comb-demo" verify-factor-vocab
dup "proved" of .
dup "unproved" of .
dup "passed" of .
dup "failed" of .
dup "unsupported" of .
"dependencies" of .
```

```sh
factor -roots=$PWD run-comb-demo.factor
```

報告の要点は次の通りである（実際の出力）。依存する `music` 語彙の法則とケースも一緒に検
証される。

```text
proved:
{ "law_retro_retro" "law_transposeNote_one"
  "law_stretchNote_one" "law_totalDur_singleton"
  "law_totalDur_seq" "law_totalDur_up"
  "law_dipSum" "law_keepSum" "law_bi_cleave"
  "law_biatSum" "law_compose_sequential" "law_currySum"
  "law_variations_nil" "law_variations_one" "law_binaryDemo"
  "law_upCurry" "law_compose_assoc" "law_applyViaMap"
  "law_voicesDemo_length" }
unproved:
{ }
passed:
{ "totalDur" "freqs" "freqsUp" "retroPitches"
  "augmentTotal" "seqTotal" "parTotals" "retroHead"
  "dipSum-case" "keepSum-case" "biSum-case" "cleaveSum-case"
  "biatSum-case" "composeSum-case" "currySum-case"
  "variationsDemo-case" "binaryDemo-case" "upCurry-case"
  "compose3-case" "applyViaMap-case" "voicesDemo-case" }
failed: { }
unsupported: { }
dependencies: { "music" }
```

`comb-demo` の法則13件はすべて証明済みである。タクティクを添えたのは `law_applyViaMap`
の1件だけで、他は主張だけの宣言で自動証明が閉じた。
依存先 `music` の法則6件も証明済みで、未証明は無い
（初稿の時点では `law_totalDur_up` が未証明に残っていた）。
差分テストは、`comb-demo` の13件と依存先 `music` の8件、合わせて21件すべて合格している。

## 3.7 この先

引用の行き先は3通りだった。その場で展開されて消えるもの、ラムダ式になるもの、関数型の変
数として残るもの。リテラルの引用についての法則は、たいてい展開結果の一致か、β簡約と標準
補題の範囲で閉じる。任意の引用についての一般の法則は、関数型の変数で述べられる形が限られ、
`bi` / `cleave` / `compose` に変数の引用を渡す形は現在の橋では翻訳できない。境界も見えた。
`tri` 系・`bi*`・リテラル `spread`・`2dip` / `3dip` は
2026-12-24 にテンプレートが加わり、書き換えなしに通るようになった。
済まないもの（`execute`、変数の列の `spread`、
変数引用の `bi` / `cleave` / `compose`、計算で作った関数値の実行）は残る。引用型のスロットを直接 `call` する
形は、執筆中に見つけて直した不具合の経緯ごと §3.5 に記録した通り、今は通る。実務上の回避
策は、リテラルなら書き換え、済まない形なら語彙の分割である。

続く章では、まずタプルを扱う。Factor のタプルが Lean の構造体になり、スロットの型宣言と
既定値がどう写るか、継承とセッターの境界を見る。次に部分性を扱う。例外を
投げ得るワード——空列の `first`、範囲外の `nth`、ゼロ除算——が Lean 側で既定値や `Option`
に写る際のずれと、「全域な部分集合」の境界をどう引くかである。最後に、AI との協働を扱う。
`V:` / `V::` による定義時検証を実例に、証明を後付けの儀式ではなく定義時の習慣にする運用
と、その限界——宣言の正しさは誰も保証しないこと——をまとめる。
