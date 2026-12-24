# 第5章 遅延と部分性：例外は境界に現れる

本章の中心は部分性である。
遅延は、境界の外にあるものとして最後に短く扱う。
Haskell の companion では、遅延評価が証明の章になる。
無限リストが定義でき、証明は「先頭の有限個を取り出した観測」について述べる形になる。
Factor では事情が逆である。
Factor は正格（strict）で、引数は呼び出し前に評価される。
そして部分的（partial）である。
ワードは例外を投げ得るし、止まらないこともある。
空列の `first`、範囲外の `nth`、ゼロ除算は、いずれも実行時エラーになる。
一方 Lean の定義は全域（total）でなければならない。
すべての入力に対して値が決まり、再帰は停止することが検査される。

本章の主題は、この食い違いが橋の境界にどう現れるかである。
結論を先に言う。
境界はワード単位の排除ではない。
部分的なワードも、失敗し得る操作ごとに全域な模型へ写されて翻訳される。
境界は操作ごとの模型化の場所に現れる。
形は3つある。
第一に、例外を投げる・捕まえる操作そのもの——`throw`、`recover`——は模型が無く、含むワードは翻訳されず、名前を挙げて報告される。
第二に、失敗し得る操作は `Option` や既定値で全域に模型化され、法則には前提条件が付く。
第三に、模型化が静かに全域化する場所では、Factor が例外を投げる入力に対して Lean 側が値を返し、そのずれは差分テストの書き方次第で捕まることも、全体を巻き込むこともある。
非停止と遅延リストも同じ境界の外にある。

注意はこれまでの章と同じである。
証明されるのは翻訳された Lean 定義についての性質であり、翻訳の正しさは差分テストで確かめる。
型の宣言は主張であって、誰も保証しない。
純粋性は必要条件であって十分条件ではない。
本章ではさらに、純粋でも部分的であれば境界に触れる、という点が加わる。

題材は、小さなデモ語彙 `partial-demo` と、境界を測るためのプローブ語彙いくつかである。
実在のコードからは、`music.abc` と `music.notation.model` の部分的な箇所を引用する。
それらの語彙全体が検証できるわけではないことは、第4章までと同じである。

## 5.1 正格で部分的な Factor、全域な Lean

まず、Factor 側の部分性を実測する。
リスナーで例外を捕まえて表示すると、次のようになる。

```factor
[ 1 0 / . ] [ . ] recover
! => T{ division-by-zero { x 1 } }
[ { } first . ] [ . ] recover
! => T{ bounds-error { index 0 } { seq { } } }
[ 5 { 10 20 } nth . ] [ . ] recover
! => T{ bounds-error { index 5 } { seq { 10 20 } } }
[ { 10 20 } 3 head . ] [ . ] recover
! => T{ slice-error { from 0 } { to 3 } { seq { 10 20 } } }
```

`recover` のスタックの動きを説明する。
`recover` は2つの引用を受け取る。
第一の引用を実行し、例外が出なければその結果がそのまま残る。
例外が出ると、例外オブジェクトがスタックに積まれ、第二の引用がそれを受け取って実行される。
上の例では第二の引用が `.`（表示）なので、例外タプルが表示されている。
ゼロ除算は `division-by-zero`、範囲外は `bounds-error` や `slice-error` というタプルで投げられる。
`mod` と `/i` のゼロ除算は様子が違う。
実測では、タプルではなく生の配列 `{ 64199 5 8 f }` が投げられた。
これは Factor の仮想機械内部のエラー表現であり、意味のある値として頼ってはいけない。
ここでは「例外になる」ことだけが重要である。

Lean 側は対照的である。
有理数の除算は全域で、ゼロの逆数はゼロと約束されている。

```lean
#eval (1 : Rat) / 0
-- 0
#eval (0 : Rat)⁻¹
-- 0
#eval List.getD [10, 20] 5 (0 : Rat)
-- 0
#eval List.take 3 [10, 20]
-- [10, 20]
```

`List.getD` は、範囲外の添字に対して既定値を返す全域な読み取りである。
`List.take` は、長さを超える個数を求めても列全体を返す。
例外という概念が、値の世界には無い。

`List.head!` は中間的な存在である。
空列に対しては、論理的には既定値（`Inhabited` インスタンスの値）に等しく、
`List.head! ([] : List Rat) = 0` は `rfl` で証明できる。
しかし Lean で直接 `#eval` すると、`PANIC at List.head! ... empty list` と表示され、バックトレースが出たうえで既定値が返る。
つまり Lean の中でも、「全域だが、実行時には叫ぶ」操作がある。
ただし橋の検証を実行したとき、読者の画面にこの PANIC は出ない（実測）。
報告の `errors` 欄にも入らない。
PANIC の文字列は、報告の `diff-output` 欄（Lean の生出力）の中にだけ埋もれている。
橋は値だけを拾って比較するので、既定値がそのまま比較に使われる。
論理的には全域、実行時には叫ぶ、検証報告では静か、という三重の姿である。

実在のコードにも部分性は普通に現れる。
`music.notation.model` には、検証に失敗したら例外を投げる箇所がある（原文のまま）。

```factor
[ "key tonic alter is not an integer" throw ] unless
```

`music.abc` の分数解析は、失敗を `f` で受けて既定値に倒す形である（原文のまま）。

```factor
:: (parse-fraction) ( str -- n )
    str "/" split dup length 1 =
    [ first string>number 0 or ]
    [ first2 [ string>number 0 or ] bi@ / ] if ;
```

読み方を補う。
`split` は文字列を区切り文字で割って断片の列にする。
断片が1つなら整数として読み、2つなら `first2` で分子と分母を取り出し、`bi@` で両方に同じ引用 `[ string>number 0 or ]` を適用してから割る。
`string>number` は解析できなければ `f` を返し、`0 or` でゼロに倒している。
ただし分母側がゼロになれば、最後の `/` が `division-by-zero` を投げる。
防御と部分性が同居しているのが、実在のコードの姿である。
同じ語彙の `(peek)` は、添字を検査してから `nth` する防御的な形である（原文のまま）。

```factor
:: (peek) ( st -- char/f )
    "s" st at :> s "i" st at :> i
    i s length < [ i s nth ] [ f ] if ;
```

`at` は連想配列からキーで値を引くワードで、ここでは状態 `st` から文字列 `"s"` と添字 `"i"` を取り出している。
`:>` は取り出した値をローカル変数に束縛する。
効果宣言の `char/f` というスロット名自体が、「文字か `f` か」という部分性を物語っている。
橋の模型で書くなら、文字はコードポイントの `Nat` なので、`char/f` は `Option Nat` に対応する形になる。
ただし `music.abc` 語彙には型宣言が無く、この対応は未検証の見通しである。

## 5.2 部分性の目録

境界の形を、実測に基づいて目録にする。
左が Factor の挙動、右が橋の模型である。
これは正確な対応表ではなく、ずれの一覧である。
右列は「Factor と同じ」ではなく「模型がこう約束する」という読み方をする。

| 操作 | Factor（実測） | 橋の模型 |
|---|---|---|
| `throw` / `recover` を使うワード | 例外を投げる・捕まえる | 翻訳されず、名前を挙げて報告 |
| ゼロ除算 `/` | `division-by-zero` | `x / 0 = 0`（Lean の約束） |
| `mod` / `/i` のゼロ除算 | 生の配列が投げられる | `ratMod x 0 = x`、商は0 |
| 空列の `first` | `bounds-error` | `List.head!`、既定値（実行時は PANIC 表示） |
| 範囲外の `nth` | `bounds-error` | `List.getD`、型の既定値 |
| 負の添字の `nth` | `bounds-error` | `Int.toNat` で0に倒れる |
| 長さ超えの `head` / `tail` | `slice-error` | `List.take` / `List.drop`、切り詰め |
| 範囲外の `subseq` | `slice-error` | 切り詰め |
| `group` の0 | エラー | `chunk 0 xs = []` |
| 無いキーの `at` | `f` | `Option` の `none` |
| 解析失敗の `string>number` | `f` | `Option` の `none` |
| 小数の `string>number` | 浮動小数点 `1.5` | `none`（模型の外） |
| 型付きスロットへの不正な `boa` | `bad-slot-value` | 構成子は型の値しか受けない |
| 非構造的・相互再帰 | 止まらないことがある | 翻訳されず、理由付きで報告 |
| 遅延リスト `lfrom` など | 無限列が作れる | 翻訳されず、名前を挙げて報告 |
| 範囲外の `set-nth` | 例外 | `List.set` は全域（何もしない）。所有権制限付きで翻訳（第4章 §4.5） |

表の用語を一言ずつ補う。
`head` は列の先頭から指定個数を取り、`tail` は先頭から指定個数を落とす。
`subseq` は開始位置と終了位置で列を切り取る。
`group` は列を指定個数ずつの塊に分け、橋の前置きでは `chunk` という関数がその模型である。
`ratMod` は前置きの剰余関数で、切り捨て除算に基づく。
`parseRat` は前置きの数値解析関数である。
`assocAt` は前置きの連想リスト検索で、結果は `Option` である。

`parseRat` が受け付ける文字列の範囲を実測した。
符号付き整数（`+42`、`-3`）、分数（`-3/2`）、帯分数（`1+1/2`、`-1-1/2`）を受け付ける。
空白を含むもの（`" 3"`、`"3 "`）は Factor でも `f` になり、模型でも `none` で一致する。
指数表記 `"1e2"` は Factor では浮動小数点 `100.0` になり、模型では `none` である。
16進 `"0x10"` は Factor では整数 `16` になり、模型では `none` である。
分母ゼロ `"3/0"` は Factor でも `f` で、模型でも `none` である。
つまり `none` には、解析失敗と、模型の外にある数値表記の両方が混ざっている。
この区別は値からは付かない。

連想配列の模型も補う。
型宣言の擬似型 `Assoc String Rat` は、Lean ではキーと値の組のリスト `List (List Nat × Rat)` になる。
重複キーの扱いは両側とも先勝ちである（実測）。
Factor の `at` は最初に一致した組の値を返し、`assocAt` も先頭から探して最初に一致した値を返す。

いくつか補足する。
`boa` の不正な値は、Factor では構築時に検査されて例外になる（実測）。

```factor
TUPLE: tone2 { ratio rational } { dur rational } ;
[ "a" 1 tone2 boa . ] [ . ] recover
! => T{ bad-slot-value { value "a" } { class rational } }
```

Lean の構成子には「不正な値」を渡す方法自体が無い。
文字列は `Rat` ではないので、型検査で止まる。
第4章で見た通り、型注釈を付けることは Factor 側の挙動を変える。
部分性の観点では、注釈は「例外の場所を構築時に前倒しする」働きもしている。

`string>number` の小数は、模型の外にある。
Factor では `"1.5" string>number` が浮動小数点の `1.5` になり、`"abc" string>number` が `f` になる（実測）。
橋の `parseRat` はどちらも `none` を返す。
正確な有理数だけを扱う模型では、小数の解析は意図的に落とされている。
これは第1章の `>float` が恒等写像になる約束と同種の、明示されたずれである。

`throw` と `recover` は、ワード単位で報告される。
次の2つのワードを含む語彙を検証すると、こうなる（実際の報告）。

```factor
: checked-reciprocal ( x -- y )
    dup 0 = [ "zero" throw ] [ 1 swap / ] if ;
: safe-reciprocal ( x -- y )
    [ 1 swap / ] [ drop 0 ] recover ;
```

```text
unsupported: { "throw" }
errors: untranslatable word: throw (in vocabulary throw-demo)
```

報告に `throw` だけが現れるのは、翻訳が最初にぶつかった翻訳不能ワードで止まるためである。
定義の順序を入れ替えると、今度は `recover` だけが報告される（実測）。
`recover` だけの語彙でも同様に、`untranslatable word: recover` と報告される。
例外の送出と捕捉は、模型の外である。

到達不能な分岐にあっても同じである。
条件を反転して `throw` の分岐に決して入らない形にしても、翻訳は拒否される（実測）。
橋は到達可能性を解析しない。
前提条件付きの法則を書いても、ワード自体は救われない。
法則は翻訳された定義についての主張であり、翻訳できないワードには定義が無いからである。
検証したいワードが例外を使うなら、例外を使わない形に書き換えるか、境界の外に置くしかない。
`safe-reciprocal` のような「失敗したら既定値」は、次節の `reciprocal-or-zero` のように、条件分岐で書けば翻訳できる。

## 5.3 全域な模型化：`Option`、既定値、前提条件

デモ語彙 `partial-demo` の定義を見る。
音符の模型は第1章と同じで、前置きファイルに `Note` 構造体と `Phrase` を置く。
音高は `Option Rat` であり、既定の音符は `⟨some 1, 1⟩` である。

```factor
: reciprocal ( x -- y ) 1 swap / ;

: reciprocal-or-zero ( x -- y )
    dup 0 = [ drop 0 ] [ reciprocal ] if ;

: nth-note ( i phrase -- note ) nth ;

: first-note ( phrase -- note ) first ;

: lookup ( k table -- v ) at ;

: parse-num ( s -- v ) string>number ;
```

型宣言では、`v` スロットに `Option Rat` を与える。
`at` と `string>number` の失敗は、`f` ではなく `none` として型に現れる。
翻訳結果は次の通りである（実際の出力）。

```lean
def reciprocal (x : Rat) : Rat := (1 / x)
def reciprocalOrZero (x : Rat) : Rat := (if (x = 0) then 0 else reciprocal x)
def nthNote (i : Nat) (phrase : Phrase) : Note := List.getD phrase i ⟨some 1, 1⟩
def firstNote (phrase : Phrase) : Note := List.head! phrase
def lookup (k : List Nat) (table : List ((List Nat) × Rat)) : Option Rat := assocAt k table
def parseNum (s : List Nat) : Option Rat := parseRat s
```

`nthNote` の既定値 `⟨some 1, 1⟩` は、`Note` 型の既定値である。
範囲外では主音・1拍の音符が返る。
Factor では例外になる入力である。
この既定値は橋が型から機械的に決めるもので、音楽的な意味は無い。
しかも `⟨some 1, 1⟩` は普通の音符として現れる値でもある。
失敗した読み取りと、本当に主音・1拍だった読み取りは、値だけでは区別が付かない。
正しいコードは、この値が観測されない範囲でだけ使うことが前提になる。

添字の型宣言で模型が変わることも見ておく。
上の `nth-note` は添字スロット `i` に `Nat` を宣言している。
負の添字は型の時点で存在しない。
別のプローブ語彙では、添字に `Int` を宣言した。

```factor
LEAN-TYPES: { { "x" "Rat" } { "y" "Rat" } { "i" "Int" }
              { "phrase" "Phrase" } { "note" "Note" } } ;
: nth-int ( i phrase -- note ) nth ;
```

```lean
def nthInt (i : Int) (phrase : Phrase) : Note := List.getD phrase (Int.toNat i) ⟨some 1, 1⟩
```

`Int` 宣言では負の添字が型を通り、`Int.toNat` で0に倒れて先頭の音符を返す。
Factor では `bounds-error` である。
`Nat` 宣言は負の添字を宣言の側で排除し、`Int` 宣言は模型の約束として吸収する。
どちらが正しいかは、呼び出し側が負の値を渡し得るかどうかで決まる。
宣言は主張である、という第1章の注意がここでも効く。

法則の書き方が本節の主題である。
部分的だった操作についての法則は、前提条件付きで述べる。
逆数の法則は、ゼロでない場合にだけ成り立つ。

```lean
∀ (x : Rat), x ≠ 0 → reciprocal x * x = 1
```

`→` は「ならば」で、左側が前提条件である。
法則宣言の `"statement"` 欄は生の Lean の命題なので、前提条件はこの形でそのまま書ける。
証明はタクティクを添える。

```lean
intro x h
show (1 : Rat) * x⁻¹ * x = 1
rw [Rat.one_mul, Rat.inv_mul_cancel x h]
```

証明を展開する。
`reciprocal x` は定義により `1 / x` である。
有理数の除算は逆数との積として定義されているので、`1 / x` は `1 * x⁻¹` と同じものである。
`show` は目標をこの同値な形に書き換えている。
`Rat.one_mul` で `1 *` が消え、残る `x⁻¹ * x = 1` が逆数の定義そのものである。
`Rat.inv_mul_cancel` は「ゼロでない数の逆数にその数を掛けると1」という補題で、前提条件 `h : x ≠ 0` がその引数として使われている。
前提条件なしの主張 `∀ (x : Rat), reciprocal x * x = 1` は偽である。
`x = 0` では左辺が `0 * 0 = 0` になるからである。
実際、全域化した模型では `reciprocal 0 = 0` という法則自体が証明できる。

```lean
theorem law_reciprocal_zero : reciprocal 0 = 0
```

これは Factor の挙動についての主張ではない。
模型がゼロで何を返すか、という模型内部の事実である。
証明できることと、Factor と一致することは別である。
この区別が本章を通じて重要になる。

単純に見える法則でも、自動証明で閉じるとは限らない。
`law_reciprocal_zero` と後述の `law_lookup_empty` は、どちらもタクティク添付が要った。
自動証明のパレットは `rfl`、`decide`、定義を展開する `simp` の変種だけである。
`reciprocal 0 = 0` は、定義を展開すると `1 / 0 = 0` になるが、パレットの `simp` はここで止まる（実測）。
ゼロ除算についての補題がパレットの書き換え集合に無いからである。
`lookup k [] = none` も、定義を展開すると `assocAt k [] = none` になるが、`assocAt` は橋の前置きの定義で、パレットが展開するのは翻訳された定義だけなので、ここでも止まる（実測）。
どちらも、補題名や `intro` の一手を添えれば閉じる。
「単純な法則」と「パレットで閉じる法則」は別の分類である。

防御版 `reciprocal-or-zero` については、2つの法則が証明できる。
ゼロではゼロを返し、ゼロでなければ `reciprocal` と一致する。

```lean
reciprocalOrZero 0 = 0
∀ (x : Rat), x ≠ 0 → reciprocalOrZero x = reciprocal x
```

前者は自動証明で閉じ、後者は前提条件を使って場合分けを解消するタクティクで閉じる。
Factor 側でも `reciprocal-or-zero` は全域であり、模型と挙動が一致する。
部分的な操作を条件分岐で全域化してから検証する、というのが実用的な型である。
`music.abc` の `(peek)` が添字検査をしていたのと同じ形である。

列の読み取りにも前提条件が付く。
先頭の音符は、空でないフレーズについてだけ `nth` の0番と一致する。

```lean
∀ (p : Phrase), p ≠ [] → nthNote 0 p = firstNote p
```

証明は場合分けで、空の場合は前提条件と矛盾し、そうでない場合は定義から直ちに従う。
一般の添字については、範囲内であることを前提条件にした法則が書ける。
次は実際に宣言して証明を確認した法則である。

```lean
∀ (i : Nat) (p : Phrase) (h : i < p.length), nthNote i p = p[i]
```

右辺の `p[i]` は、範囲内であることの証明 `h` を添えた読み取りである。
証明は、`List.getD` が範囲内では通常の読み取りと一致するという補題への帰着である。
前提条件 `i < p.length` が、Factor 側で例外にならない範囲を正確に切り分けている。
他の列操作でも前提条件の形は同様である。
`head` と `tail` は個数が長さ以下であること、`subseq` は開始位置が終了位置以下で、終了位置が長さ以下であること、`group` は個数が正であることが、例外にならない範囲である。
例えば `head` については、個数が長さ以下なら結果の長さが個数に一致する、という法則が証明できる（実測）。
翻訳形は `List.take`、`List.drop`、`chunk` であり、範囲外では切り詰めや空列という模型の約束が返る。

一方、空フレーズについての法則も証明できてしまう。

```lean
firstNote [] = ⟨some 1, 1⟩
```

自動証明で閉じる。
だが Factor の `{ } first-note` は `bounds-error` を投げる。
模型の既定値についての定理が、Factor の例外を何も語らないことの、最も単純な例である。
しかも `⟨some 1, 1⟩` は通常の音符と区別が付かないので、この定理の右辺だけを見ても失敗の痕跡は無い。

`Option` の法則は素直である。
空の表への検索は `none` になる。

```lean
∀ (k : List Nat), lookup k [] = none
```

ここで注意が1つある。
型宣言では文字列スロットに擬似型 `String` を書くが、法則の主張は生の Lean なので、キーの型は `List Nat` と書かなければならない。
`∀ (k : String), lookup k [] = none` と書くと、Lean の `String` 型との不一致で型検査に失敗し、法則は未証明に残る（実測）。
宣言の擬似型と主張の実型の区別は、部分性とは別の落とし穴である。

差分テストでは、`Option` の成功と失敗が表示形で対応する。
成功した検索では、Lean 側の `some (3/2)` は正準表示形で `3/2` になり、Factor 側の値 `3/2` と一致する（実測）。
`parseNum` の成功も同様に `3/2` と表示される。
失敗では、`none` が両側とも `false` と表示されて一致する。
Factor の `f` と Lean の `none` が、正準表示形の上で同じものとして扱われる。
無いキーの検索と解析失敗のケースは、どちらもこの形で合格する。

## 5.4 静かな全域化と差分テスト

模型が静かに全域化する場所では、差分テストが最後の防衛線になるはずである。
ところが、境界ケースの書き方には注意が要る。
範囲外の `nth` をそのままケースに書くと、どうなるかを実測した。
正常なケース2件の間に、範囲外のケースを1件挟んだ語彙である。

```factor
CASES: {
  H{ { "name" "nth-case" }
     { "lean" "nthNote 1 [⟨some 1, 1⟩, ⟨some (5/4), 1/2⟩]" }
     { "factor" [ 1 { { 1 1 } { 5/4 1/2 } } nth-note ] } }
  H{ { "name" "nth-oob-case" }
     { "lean" "nthNote 5 [⟨some 1, 1⟩, ⟨some (5/4), 1/2⟩]" }
     { "factor" [ 5 { { 1 1 } { 5/4 1/2 } } nth-note ] } }
  H{ { "name" "nth-case-after" }
     { "lean" "nthNote 0 [⟨some 1, 1⟩, ⟨some (5/4), 1/2⟩]" }
     { "factor" [ 0 { { 1 1 } { 5/4 1/2 } } nth-note ] } }
} ;
```

初稿の時点の報告は次の通りだった（当時の実際の出力）。

```text
passed: { }
failed: { "nth-case" "nth-oob-case" "nth-case-after" }
details: { }
errors: T{ bounds-error { index 5 } { seq { { 1 1 } { 1+1/4 1/2 } } } }
```

Factor 側で例外が出たケースが1件あると、差分テスト全体が止まり、正常なケースも含めて全件が失敗として報告されていた。
仕組みは橋の実装にあった。
差分テストは全ケースの Factor 側を順に実行し、例外を個別には捕まえなかった。
例外は検証全体の受け口まで伝わり、受け口は全ケースを失敗として報告し直していた。
`details` は通常、各ケースの名前・Factor 側の表示・Lean 側の表示・一致かどうかを並べた欄である。
巻き添えのときはこの欄自体が作られず、空になった。
どのケースがどうずれたかは分からず、`errors` 欄の例外だけが手がかりだった。
ゼロ除算のケースでも同じで、`division-by-zero` が `errors` に出て全件失敗になった（実測）。
つまり、境界ケースを素朴に書くと、ずれの検出ではなく巻き添えが起きていた。
これは検出の成功ではなく、診断情報の喪失である。

2026-12-24 に、各ケースは分離して実行されるようになった。
同じ語彙を現在の橋で回すと、`nth-case` と `nth-case-after` は
合格し、不合格は `nth-oob-case` だけである（実測）。
その詳細は次の形で残る。

```text
{ "name" "nth-oob-case" }
{ "lean" "⟨1, 1⟩" }
{ "factor" "factor exception: T{ bounds-error { index 5 } ..." }
{ "match" f }
{ "error" "factor exception: T{ bounds-error { index 5 } ..." }
```

Lean 側は既定値 `⟨1, 1⟩`（表示形。実体は `⟨some 1, 1⟩`）を返し、
Factor 側は例外であり、その例外が詳細の `error` 欄と
Factor 側の表示の両方に残る。表示の失敗や、Lean 側で
値が得られない場合も、そのケースだけが不合格になる。
境界ケースは書けるようになった。ただし、例外が起きることを
期待するケース、という書き方は今も存在しない。
ケースは両側の値の一致だけを述べる形であり、例外を期待値にする欄は無い。
理由は模型の側にある。Lean の模型は全域であり、
「例外と既定値が対応する」という主張を書く場所が無いからである。
例外ケースは不合格として記録される。その記録自体が、
模型の約束が Factor の例外とずれる場所の表示である。

では、ずれはどうやって確かめるのか。
Factor 側が例外を投げない形で、Lean 側の値だけを観測する手がある。
プローブ語彙に剰余ワードを定義し、意図的にずらしたケースを書く。

```factor
: mod-word ( x y -- y ) mod ;
```

```factor
H{ { "name" "mod-zero-lean" }
   { "lean" "modWord 5 0" }
   { "factor" [ 5 5 mod-word ] } }
```

このケースは、Lean 側ではゼロ除算に相当する `modWord 5 0` を、Factor 側では通常の `5 5 mod-word`、つまり `5 mod 5 = 0` と比べている。
報告の `details` は次の通りである（実際の出力）。

```text
{ "name" "mod-zero-lean" }
{ "lean" "5" }
{ "factor" "0" }
{ "match" f }
```

`"match" f` は、このケースが不一致として記録されたという意味である。
Lean 側の値は `5` である。
`ratMod x 0 = x` という模型の約束が、値として観測できる。
負の添字も同様で、`nthInt (-1)` は `Int.toNat` で0に倒れて先頭の音符を返した（実測）。
Factor では `bounds-error` である。
こうした観測は、模型の約束を文書化するためのものであって、通常のケース宣言の書き方ではない。
通常のケースは、Factor 側が値を返す範囲で書き、境界の外は法則の前提条件で切り分けるのが正しい使い方である。

`firstNote []` のケースも同じ構造である。
Lean 側は既定値 `⟨some 1, 1⟩` を返し、橋はその値を拾う。
PANIC の表示は報告の `diff-output` 欄の中にだけ残り、画面にも `errors` にも出ない。
Factor 側に空フレーズを渡せば例外になるが、今はそのケースだけが
不合格になり、例外が詳細に残る。
境界ケースは書ける。ただし書けるのは「ずれている」という
記録までであり、例外と既定値の対応を主張する法則ではない。
主張として書けるのは、前提条件付きの法則と、全域化した防御版についての法則である。

## 5.5 非停止と遅延の境界

止まらないワードは、翻訳の段階で止まる。
自己再帰だけのワードは、次のように報告される（実際の報告）。

```factor
: loop-forever ( x -- y ) loop-forever ;
```

```text
unsupported: { "loop-forever" }
errors: unsupported recursion: loop-forever: no list or Nat argument to recurse on (structural recursion needs a list argument recursed on its rest, or a Nat argument recursed on its predecessor) (in vocabulary loop-demo)
```

自然数への再帰でも、前任への再帰でなければ報告される。
半分にしていく再帰は、Factor では止まるが、橋の形には合わない。

```factor
: halve-until ( n -- n )
    dup 1 > [ 2 /i halve-until ] when ;
```

```text
unsupported: { "halve-until" }
errors: unsupported recursion: halve-until: recursive call argument for slot n is ((n' + 1) / 2), not the predecessor of n (in vocabulary halve-demo)
```

報告の式 `((n' + 1) / 2)` を読む。
橋は自然数再帰を、ゼロの場合と前任 `n'` の場合に分けて読む。
再帰の内側では元の `n` は `n' + 1` と表されるので、`2 /i`、つまり2で割る整数除算は `(n' + 1) / 2` という式になる。
これが前任 `n'` そのものではない、というのが拒否の理由である。
報告は、再帰呼び出しの引数がどういう式だったかまで述べている。

燃料（fuel）を足す書き換えは、翻訳可能になる（実測）。
再帰の回数を表す自然数引数を追加し、それに対して構造的再帰する形である。

```factor
: halve-fuel ( fuel n -- n )
    dup 1 > [ swap dup 0 > [ 1 - swap 2 /i halve-fuel ] [ drop ] if ] [ nip ] if ;
```

この形は翻訳され、Lean のパターンマッチ定義になる。
ただし意味は変わる。
燃料が尽きれば、途中の値がそのまま返る。
実測では、燃料10で100は1になり、燃料2では25で止まり、燃料0では100がそのまま返った。
燃料版の法則は「燃料が十分なら」という前提条件付きで述べることになる。
書き換えが検証を可能にする代わりに、前提条件が1つ増える、という交換である。

相互再帰も同様に報告される。
定義は次の形である。

```factor
DEFER: odd-len
: even-len ( xs -- n )
    dup empty? [ drop 0 ] [ rest odd-len 1 + ] if ;
: odd-len ( xs -- n )
    dup empty? [ drop 0 ] [ rest even-len 1 + ] if ;
```

```text
unsupported: { "mutual" }
errors: unsupported recursion: mutual recursion involving even-len and odd-len (mutual recursion is not translated; inline one of the words or restructure as structural recursion on one argument)
```

Lean 側では、再帰定義は停止性検査を通らなければ定義自体ができない。
橋はその検査に到達する前に、構造的再帰の形だけを受け付ける。
受け付けた再帰は Lean のパターンマッチ定義になり、停止性は形から従う。
第2章の `rondo` がその例である。
つまり非停止は、証明の失敗としてではなく、翻訳の拒否として現れる。
翻訳できないことは、止まらないこととは別である。
`halve-until` は止まるが翻訳できず、相互再帰の例も止まるが翻訳できない。
「止まるかどうか分からないワード」は、検証の対象にならない。

遅延リストも境界の外である。
Factor には `lists.lazy` 語彙があり、無限列が作れる（実測）。

```factor
USING: lists.lazy lists ;
1 lfrom 5 swap ltake list>array .
! => { 1 2 3 4 5 }
```

スタックの動きを追う。
`1 lfrom` は1から始まる無限列を積む。
`5` を積んで `swap` すると、個数5が列の下に来る。
`ltake` は先頭5個の遅延列を取り出し、`list>array` がそれを通常の配列に実体化する。
正格な言語の中に、遅延の島がある。
橋にこの模型は無い。
`lfrom` を使うワードは、次のように報告される（実際の報告）。

```text
unsupported: { "lfrom" }
errors: untranslatable word: lfrom (in vocabulary lazy-demo)
```

有限の観測についての法則は、有限の列についての法則として書き直せば検証できる。
例えば先頭5個は、遅延列を使わずに有限の列として定義できる。

```factor
: first-five ( -- ys ) 5 <iota> [ 1 + ] map ;
```

```lean
firstFive = [1, 2, 3, 4, 5]
```

この法則は自動証明で閉じ、差分テストのケースも合格することを確認した（実測）。
だがこれは有限列 `first-five` についての法則であって、無限列そのものについての性質ではない。
有限の接頭辞の法則をいくつ並べても、無限列の性質にはならない。
無限列そのものを値として扱う模型は、橋には無い。
Haskell の companion が遅延を証明の対象にするのとは対照的に、ここでは遅延は境界の外に置かれる。
それが正格な言語の証明の姿である。

## 5.6 読者が回す

`partial-demo` の全文を示す。
置き場所は、語彙ルートの下に `partial-demo/partial-demo.factor` とし、前置きファイル `partial-prelude.lean` は同じディレクトリに置く。
前置きファイルの全文は次の通りである。

```lean
/- Lean prelude for partial-demo: the Note/Phrase model, same
   shape as the music vocabulary's prelude. -/
structure Note where
  pitch : Option Rat
  dur : Rat
deriving DecidableEq, BEq, Repr

instance : Inhabited Note := ⟨⟨some 1, 1⟩⟩

abbrev Phrase := List Note
```

`USING:` の各語彙の役割を補う。
`factor.lean.decl` は宣言ワード、`kernel` は `dup` や `drop` や `if`、`math` は除算と比較、`sequences` は `nth` と `first`、`assocs` は `at`、`math.parser` は `string>number` の出所である。

```factor
USING: factor.lean.decl kernel math sequences assocs
       math.parser ;
IN: partial-demo

LEAN-PRELUDE-FILE: "partial-prelude.lean" ;
LEAN-TYPES: { { "x" "Rat" } { "y" "Rat" }
              { "i" "Nat" } { "phrase" "Phrase" }
              { "note" "Note" }
              { "k" "String" } { "table" "Assoc String Rat" }
              { "v" "Option Rat" } { "s" "String" } } ;

: reciprocal ( x -- y ) 1 swap / ;

: reciprocal-or-zero ( x -- y )
    dup 0 = [ drop 0 ] [ reciprocal ] if ;

: nth-note ( i phrase -- note ) nth ;

: first-note ( phrase -- note ) first ;

: lookup ( k table -- v ) at ;

: parse-num ( s -- v ) string>number ;

LAWS: {
  H{ { "name" "law_reciprocal_mul" }
     { "statement" "∀ (x : Rat), x ≠ 0 → reciprocal x * x = 1" }
     { "tactic"
       "intro x h\n  show (1 : Rat) * x⁻¹ * x = 1\n  rw [Rat.one_mul, Rat.inv_mul_cancel x h]" } }
  H{ { "name" "law_reciprocal_zero" }
     { "statement" "reciprocal 0 = 0" }
     { "tactic"
       "show (1 : Rat) * (0 : Rat)⁻¹ = 0\n  rw [Rat.inv_zero, Rat.mul_zero]" } }
  H{ { "name" "law_reciprocalOrZero_of_ne" }
     { "statement"
       "∀ (x : Rat), x ≠ 0 → reciprocalOrZero x = reciprocal x" }
     { "tactic" "intro x h\n  simp [reciprocalOrZero, h]" } }
  H{ { "name" "law_reciprocalOrZero_zero" }
     { "statement" "reciprocalOrZero 0 = 0" } }
  H{ { "name" "law_nth_head" }
     { "statement"
       "∀ (p : Phrase), p ≠ [] → nthNote 0 p = firstNote p" }
     { "tactic"
       "intro p h\n  cases p with\n  | nil => exact absurd rfl h\n  | cons n p => rfl" } }
  H{ { "name" "law_first_empty" }
     { "statement" "firstNote [] = ⟨some 1, 1⟩" } }
  H{ { "name" "law_lookup_empty" }
     { "statement" "∀ (k : List Nat), lookup k [] = none" }
     { "tactic" "intro k\n  rfl" } }
} ;

CASES: {
  H{ { "name" "reciprocal-case" } { "lean" "reciprocal 2" }
     { "factor" [ 2 reciprocal ] } }
  H{ { "name" "reciprocalOrZero-zero-case" }
     { "lean" "reciprocalOrZero 0" }
     { "factor" [ 0 reciprocal-or-zero ] } }
  H{ { "name" "nth-case" }
     { "lean" "nthNote 1 [⟨some 1, 1⟩, ⟨some (5/4), 1/2⟩]" }
     { "factor" [ 1 { { 1 1 } { 5/4 1/2 } } nth-note ] } }
  H{ { "name" "first-case" }
     { "lean" "firstNote [⟨some (5/4), 1/2⟩, ⟨some 1, 1⟩]" }
     { "factor" [ { { 5/4 1/2 } { 1 1 } } first-note ] } }
  H{ { "name" "lookup-hit-case" }
     { "lean" "lookup (str \"a\") [⟨str \"a\", 3/2⟩]" }
     { "factor" [ "a" { { "a" 3/2 } } lookup ] } }
  H{ { "name" "lookup-miss-case" }
     { "lean" "lookup (str \"b\") [⟨str \"a\", 3/2⟩]" }
     { "factor" [ "b" { { "a" 3/2 } } lookup ] } }
  H{ { "name" "parse-case" }
     { "lean" "parseNum (str \"3/2\")" }
     { "factor" [ "3/2" parse-num ] } }
  H{ { "name" "parse-bad-case" }
     { "lean" "parseNum (str \"abc\")" }
     { "factor" [ "abc" parse-num ] } }
} ;
```

実行は第4章と同じ形である。
実行用ファイルを語彙ルートに置き、ルートを指定して実行する。

```factor
USING: factor.lean prettyprint assocs kernel io ;
"partial-demo" verify-factor-vocab
"proved:" print dup "proved" of .
"unproved:" print dup "unproved" of .
"passed:" print dup "passed" of .
"failed:" print dup "failed" of .
"unsupported:" print dup "unsupported" of .
"errors:" print dup "errors" of .
"dependencies:" print "dependencies" of .
```

```sh
factor -roots=$PWD run-partial-demo.factor
```

報告の要点は次の通りである（実際の出力）。

```text
proved:
{
    "law_reciprocal_mul"
    "law_reciprocal_zero"
    "law_reciprocalOrZero_of_ne"
    "law_reciprocalOrZero_zero"
    "law_nth_head"
    "law_first_empty"
    "law_lookup_empty"
}
unproved:
{ }
passed:
{
    "reciprocal-case"
    "reciprocalOrZero-zero-case"
    "nth-case"
    "first-case"
    "lookup-hit-case"
    "lookup-miss-case"
    "parse-case"
    "parse-bad-case"
}
failed:
{ }
unsupported:
{ }
errors:
{ }
dependencies:
{ }
```

法則7件はすべて証明済みで、公理は標準公理のみ、sorryAx は無いことを確認した。
うち自動証明で閉じたのは `law_reciprocalOrZero_zero` と `law_first_empty` の2件で、残り5件はタクティクを添えたものである。
`law_reciprocal_zero` と `law_lookup_empty` のように単純に見える法則にタクティクが要る理由は、§5.3 で述べた通り、パレットの書き換え集合に必要な補題や定義展開が無いためである。
差分テストは8件すべて合格している。
ただし、この報告が保証する範囲を正確に読む必要がある。
ケースはすべて、Factor 側が値を返す入力だけである。
法則のうち `law_reciprocal_zero` と `law_first_empty` は、模型の既定値についての定理であって、Factor の例外とは対応しない。
前提条件付きの法則2件が、Factor の挙動と一致する範囲を切り分けている。
報告の「全件合格」は、この切り分けの内側での合格であり、境界の外側については何も言っていない。

## 5.7 この先

部分性は、例外の送出・捕捉として現れれば翻訳の拒否になり、失敗し得る操作として現れれば `Option`・既定値・前提条件付き法則になり、静かな全域化として現れれば模型の約束になる。
非停止と遅延は、翻訳の段階で境界の外に置かれる。
境界は、純粋性だけでは決まらない。
止まること、例外を投げないこと、模型の約束を観測しないことが、検証の前提である。

実務上の判断の指針を、指針として述べておく。
失敗が通常の制御の流れであり、呼び出し側が失敗を値として扱うなら、防御版に書き換えて検証するのがよい。
失敗がプログラムの誤りであり、例外で止まること自体が仕様なら、例外のまま境界の外に置くのがよい。
前提条件付きの法則は、呼び出し側が前提条件を満たす義務を負う。
その義務を誰がどう果たすかは、法則の外側の話である。
境界ケースの巻き添えは診断の喪失だったが、ケース分離で解消した。例外を期待する書式は今も無い。
`string>number` の `none` は、解析失敗と模型の外の数値表記を区別しない。
翻訳できないことは、止まらないことではない。
有限の接頭辞の法則は、無限列の性質ではない。
これらの区別を保つことが、部分的なコードを検証する際の要点である。

最後の章では、AI との協働を扱う。
具体的には、`V:` / `V::` による定義時検証を実例に、法則とケースを定義のそばに置く運用、型提案 `propose-types` で宣言の下書きを作る手順、証明が閉じないときの報告の読み方を扱う。
そして限界として、宣言の正しさは誰も保証しないこと、橋自身の制限、証明と差分テストの両輪がどこまで届くかをまとめる。
