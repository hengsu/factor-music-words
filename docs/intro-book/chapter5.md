# 第5章 言語的抽象：言語を部品にする

『スタックで考える：Factor による計算の構造』第5章。

これまでの章では、計算に名前を付け（第1章）、
データに名前を付け（第2章）、微分を同行させ
（第3章）、状態の置き場所を決めた（第4章）。
本章の主題は言語そのものである。言語は
与えられた道具であるだけでなく、自分で作る
部品でもある。新しい構文を足し、小さい言語の
評価器を書き、その評価器をコンパイラの素描へ
変える。通し例の音楽は、フレーズを書くための
小さい記法として戻ってくる。

主張は3つある。第一に、解析時に計算する
仕組み（マクロと構文拡張）は、日常の道具で
あって秘術ではない。第二に、評価器は
「プログラムはデータである」ことの実演であり、
スタック言語ではそのデータが特に素直な形を
する。第三に、評価器とコンパイラの違いは
「いつ、どこで解釈するか」の違いであり、
その境界は効果宣言の知識の有無に現れる。

約束はこれまでと同じである。コードはすべて
実行し、出力は実出力を引用する。法則は
証明できたものとできなかったものを区別して
書く。言語を作る章では、作った言語の失敗の
形——未知のワード、悪いトークン——も
含めて書く。

## 5.1 解析時計算：マクロは引用を返すワード

まず最小のマクロを作る。引用を受け取り、
それを2回並べた引用を返す。

```factor
MACRO: twice ( quot -- quot' ) dup append ;
: demo1 ( -- n ) 3 [ 1 + ] twice ;
demo1 .
```

```text
5
```

`MACRO:` で定義されたワードは、実行時では
なく解析時に呼ばれる。`demo1` の定義が
読まれる時点で、`[ 1 + ] twice` は
`[ 1 + 1 + ]` に展開され、定義の中に
埋め込まれる。実行時に `twice` という
ワードが呼ばれることはない。マクロは
「引用を受け取って引用を返す、解析時に
走る普通のワード」である。`dup append` という
本体は、引用を列として扱う通常の計算に
すぎない。

効果宣言 `( quot -- quot' )` の読み方にも
注意が要る。これは実行時のスタック効果では
なく、解析・コンパイル段階の契約である。
入力はリテラル引用1つ、出力は展開結果の
引用1つ、という段階の入出力を表す。
`quot'` の `'` は「展開後のもの」という
名札であり、型ではない（第1章の
スロット名と同じ約束である）。

展開の結果は `see` では見えないことも
知っておく。`\ demo1 see` は定義を
`3 [ 1 + ] twice` のまま表示する（実測）。
定義として保存されているのはマクロ呼び出し
を含む形であり、展開はコンパイル時に
行われる。だから「展開後のコードが
検査される」とは、保存された定義の見た目が
変わることではなく、コンパイルと効果推論が
展開後の形に対して働くことである。

この性質には代償がある。マクロは、解析時に
見えているリテラル引用にしか適用できない。
実行時に渡ってくる引用には使えない。

```factor
: demo2 ( quot -- n ) 3 swap twice call ;
```

この定義はコンパイルを拒否される（実測、
冒頭行のみ引用）。

```text
Cannot apply 'twice' to an input parameter of a non-inline word
```

第1章で `inline` が要る場面を見たが、
マクロはその極端な形である。入力が
解析時に確定していなければ、展開そのものが
できない。だからマクロは「高階ワードの
代わり」ではない。実行時に決まる計算は
コンビネータ（第1章）の仕事であり、
解析時に決まる形の繰り返しはマクロの
仕事である。この使い分けが本章の最初の
判断になる。

マクロの利点は、展開後のコードが通常の
定義として検査されることである。効果宣言の
検査も、コンパイラの最適化も、展開後の
形に対して働く。マクロが作った引用が
効果の合わない形なら、定義の時点で
止まる。効果の合わない展開は、定義を書いた時点では
なく、呼び出してコンパイルされる時点で
止まることも実測しておく。引用を捨てて
`[ 1 2 ]` を返すマクロで
`: demo-bad ( -- n ) 3 [ 1 + ] badmacro ;`
と書くと、定義自体は通るが、実行しようと
すると次の形で止まる（冒頭行のみ引用）。

```text
The word demo-bad cannot be executed because it failed to compile
Stack effect declaration is wrong
inferred ( -- x x x )
declared ( -- n )
```

検査は働いているが、働く時点は
「定義の行を読んだとき」ではない。
マクロの誤りは、使う側の定義のコンパイル
失敗として現れる。この距離感が、マクロの
デバッグを難しくする理由の1つである。

抽象の代償として実行時の間接参照を
払わない、という言い方もできる。ただし
展開は定義を大きくする。大きな引用を
何度も複製するマクロは、コードの膨張と
引き換えに速度を買っている。その勘定は
設計者の側にある。

演習 5.1：引用を3回並べる `thrice` を
マクロで書け。`2 [ 1 + ] thrice` が
いくつになるか予測してから確かめよ。
コンビネータで書く形と比べて、定義の
大きさと実行時の仕事がどう違うか述べよ。

演習 5.2：`twice` を通常のワードとして
書く形（第1章の自作コンビネータ）と
マクロの形について、それぞれ「実行時に
決まる引用に使えるか」「効果が検査される
時点はいつか」を言葉で述べよ。

## 5.2 構文拡張：フレーズを書く記法

マクロは引用の形を変える。構文拡張は、
ソースの読み方そのものを変える。通し例の
音楽に戻ろう。第2章の主題は、配列リテラル
ではこう書かれた。

```factor
{ { 1 1 } { 9/8 1 } { 5/4 1 } { 3/2 2 } }
```

比と長さの組が並ぶ形は正確だが、
音楽として読みにくい。`比:長さ` と書き、
長さ1は省略できる記法を作る。

```factor
PHRASE: 1 9/8 5/4 3/2:2 ;
```

これが第2章の主題と同じフレーズになる
ようにする。構文は `SYNTAX:` で定義する。
解析時にトークンを読み、フレーズの値を
作って、定義の中にリテラルとして埋め込む。

```factor
! phrase-syntax/phrase-syntax.factor
USING: arrays kernel lexer math.parser parser sequences
splitting ;
IN: phrase-syntax
:: parse-note-token ( str -- note )
    str ":" split1 :> dur-str :> ratio-str
    ratio-str string>number
    [ "bad note token" throw ] unless*
    dur-str [ string>number ] [ 1 ] if* 2array ;
SYNTAX: PHRASE:
    ";" parse-tokens [ parse-note-token ] map suffix! ;
```

`parse-tokens` は、終端トークン `;` までを
文字列の列として読む。`parse-note-token` は
`3/2:2` を `:` で割り、比と長さを数に
変えて音符にする。`split1` の出力順は
「後半、前半」である。`"3/2:2" ":" split1`
は `"2"` と `"3/2"` をこの順に積む（実測）。
だから局所名は `:> dur-str :> ratio-str` と、
長さ側を先に受ける形になる。順序を取り
違えると比と長さが入れ替わるので、ここは
非対称なトークンで確かめる場所である。

長さの有無は `if*` で受ける。`if*` は
「値が真ならその値を残して真の枝へ、
偽（`f`）なら偽の枝へ」という分岐で、
真の枝は値を受け取った状態で始まる。
だから `dur-str [ string>number ] [ 1 ] if*`
は、長さ文字列があればそれを数に変え、
無ければ1を積む。長さが無ければ1、という
省略の規則はこの1行である。

`suffix!` は、作ったフレーズを解析中の
定義へリテラルとして追加する。効果は
`( seq elt -- seq )` で、解析中の定義の
列に要素を1つ足して列を返す。だから
複数回呼べば複数個追加できるし、定義の
外（トップレベル）で使えば、その場の
計算として値が積まれる。実際、
`1 suffix! 2 suffix!` と2回呼ぶ構文で
`: x ( -- a b ) TWO: ;` は1と2を積み、
トップレベルの `ONE: .` は42を表示する
（実測）。`suffix!` は「定義へ埋め込む」
専用の魔法ではなく、解析中の列への
追加という通常の操作である。

使う側は別の語彙に置く。ここに Factor の
段階（staging）の規律が現れる。解析ワードは、
定義したファイルの中では使えない（実測）。

```text
A parsing word cannot be used in the same file it is defined in.
```

理由は素直である。ファイルは上から読まれ、
構文の定義が有効になるのは読み終わった
後だからである。だから構文は語彙として
切り出し、使う側はそれを `USING:` する。
これは不便ではなく、言語拡張がモジュール
境界を強制する形だと読める。第2章の壁と
同じで、境界があるからこそ、拡張の側と
使用の側を別々に考えられる。

```factor
! lang-demo/lang-demo.factor（抜粋）
USING: kernel math phrase-syntax prettyprint sequences ;
IN: lang-demo
: theme ( -- phrase ) PHRASE: 1 9/8 5/4 3/2:2 ; ;
: total-dur ( phrase -- dur ) [ second ] map sum ;
theme .
theme total-dur .
```

```text
{ { 1 1 } { 1+1/8 1 } { 1+1/4 1 } { 1+1/2 2 } }
5
```

第2章の主題と総拍数5に一致する。記法は
読みやすさだけを変え、値は変えていない。
ここが構文拡張の正しい使い方である。
新しい意味を持ち込むのではなく、既にある
値の書き方を増やす。

悪いトークンの扱いも設計の一部である。
当初の `parse-note-token` は、数にできない
文字列に対して `string>number` の `f` を
そのまま音符に入れていた（実測）。

```text
{ { 1 1 } { f 1 } { 1+1/2 2 } }
```

休符の `f`（第2章）と見分けが付かない
壊れた値が、黙って生まれる。だから現在の
定義は、比が数にできなければ解析時に
止める。

```text
PHRASE: 1 x 3/2:2 ; .
                      ^
bad note token
```

エラーは実行時ではなく、定義を読む時点で
出る。構文拡張は、入力の検査を解析時に
前倒しできる場所でもある。検査を置く
場所の選択は、第4章の状態の置き場所と
同じ種類の判断である。

ただし、エラーの位置表示は信用しすぎない
こと。上の表示で `^` が指すのは行末の
`.` の下であり、悪いトークン `x` の位置では
ない（実測）。解析ワードが投げたエラーに
付く位置は、解析が進んだ先の現在位置で
あって、原因のトークンとは限らない。
悪いトークン自体を名指ししたいなら、
エラーメッセージにトークン文字列を含める
設計が要る。ここでは演習に回す。

この記法が受け付けるトークンの範囲も、
設計として明示しておく。現在の定義は
`string>number` が読めるものをすべて通す。
`PHRASE: -1 0 1.5 3/2:0 ;` は
`{ { -1 1 } { 0 1 } { 1.5 1 } { 1+1/2 0 } }`
になる（実測）。負の比、0、浮動小数点、
長さ0は、音楽として意味があるかどうかとは
別に、記法としては通る。空の
`PHRASE: ;` は空フレーズ `{ }` である。
`1:2:3` は `:` の後半が `2:3` になり数に
できないため、長さが `f` の音符
`{ { 1 f } }` が黙って生まれる（実測）。
比の側は検査したが長さの側は検査して
いない、という非対称がここに残っている。
記法の範囲は「読めるもの」ではなく
「通してよいもの」で決めるべきであり、
その線引きが構文拡張の設計である。

演習 5.3：`PHRASE:` に休符の記法を足す
設計を言葉で述べよ。`r:2` のような
トークンをどう読むか、比が `f` になる
ことと悪いトークンの区別をどう付けるか
含めて述べよ。実装はしなくてよい。

演習 5.4：長さの側が悪いトークン
（`3/2:x`）は現在の定義でどうなるか
予測してから確かめよ。止めるべきだと
考えるなら、検査をどこに足すか述べよ。

## 5.3 衛生性：名前の捕獲はどこへ行くか

マクロの古典的な問題は衛生性（hygiene）
である。マクロが導入した名前が、使う側の
名前を捕まえたり、逆に捕まえられたり
しないこと。Scheme 系の言語では、この保証が
マクロ系の中心にある。Factor には衛生的
マクロの仕組みは無い。では問題はどこへ
行くのか。実測で2つの面を見る。

第一に、ワード名である。マクロが生成する
コードの中のワード名は、どの語彙のワードに
解決されるか。

```factor
! hyg-a/hyg-a.factor
USING: kernel math sequences ;
IN: hyg-a
: secret ( -- n ) 100 ;
MACRO: add-secret ( quot -- quot' ) [ secret + ] append ;
```

```factor
! hyg-b/hyg-b.factor
USING: hyg-a kernel math prettyprint ;
IN: hyg-b
: secret ( -- n ) 1 ;
: demo ( -- n ) 5 [ ] add-secret ;
demo .
```

```text
105
```

使う側にも `secret` があるのに、結果は
100を足した105である。マクロ本体に書かれた
`secret` は、定義した語彙 `hyg-a` の
ワードとして解決されている。ワード名の
捕獲は、語彙という名前空間で分離される
ことで、実質的に防がれている。展開は
文字列の貼り付けではなく、解決済みの
ワードを含む引用の組み立てだからである。

第二に、局所名である。マクロに一時変数を
導入させようとすると、制限に当たる。

```factor
MACRO: with-tmp ( quot -- quot' )
    [ 10 :> tmp ] swap append [ tmp + ] append ;
```

```text
:> cannot be used outside of [let, [|, or :: forms
```

生成した引用の中で `:> tmp` と書くことは
できない。gensym に相当する標準部品も
無い。つまり局所名については、衛生性の
仕組みが無いのではなく、局所名を導入する
マクロ自体が書けない形になっている。

ただし、局所名を導入する形がまったく
書けないわけではない。ラムダの形
`[| tmp | ... ]` を生成するマクロは書ける。

```factor
MACRO: with-tmp2 ( quot -- quot' )
    [| tmp | tmp 10 + ] append ;
: demo3 ( -- n ) [ 5 ] with-tmp2 ;
```

`demo3` は15を返す（実測）。引用が残した
値を `tmp` と名付けて使う形であり、
名前の導入はラムダの束縛として行われる。
使う側に同名の局所名があっても、この
`tmp` はラムダの内側だけの名前である。
制限に当たるのは、生成コードの途中に
`:>` で名前を差し込む形であり、束縛の
形で導入するなら書ける。衛生性の問題は
「名前を導入できるか」ではなく
「どの形で導入するか」に姿を変えている。

名前の解決の時点も明示しておく。
`add-secret` の `secret` が定義側に解決
されるのは、引用リテラル `[ secret + ]` が
定義ファイルを読まれる時点でワードへ
解決済みだからである。使う側で `secret` を
再定義しても、既に解決されたワードは
変わらない。再定義そのものは、同じ語彙の
中では `Re-definition of secret` として
止まる（実測）。定義側の `secret` を
書き換えて語彙を読み直せば、マクロの
展開結果も新しい定義に従う。解決は
「定義ファイルの読み込み時点」に固定され、
その後の変更は再読み込みで伝わる。

逆に、名前を文字列として扱い、使用側で
解決させる形を書けば、捕獲は戻ってくる。

```factor
! hyg5/hyg5.factor
SYNTAX: ADD-NAMED: scan-token search suffix! \ + suffix! ;
```

この構文は、後に続くトークンを文字列として
読み、解析中の探索経路でワードを探して
埋め込む。使う側に `secret`（1を返す）が
ある語彙で `5 ADD-NAMED: secret` と書くと
結果は6であり、定義側の `secret`（100）
ではない（実測）。同じ「secret を足す」
でも、解決済みワードとして組み立てる形は
105、文字列から使用側で解決する形は6に
なる。衛生性は仕組みとして保証されるの
ではなく、組み立て方の規律として守る
ものだ、というのが正確な言い方である。

これは欠落としてだけ読むべきではない。
連接型では、値の受け渡しはスタックが
担い、局所名は主役ではない（第1章で
`::` を外科的に使うと決めた）。一時変数が
要る場面の多くは、`keep` や `dip` の
ようなコンビネータで、名前なしに書ける。
捕獲の場面そのものが痩せる、というのが
Factor らしい応答である。ただし痩せることと
消えることは違う。文字列からワード名を
作って生成コードに入れるようなマクロを
書けば、捕獲は戻ってくる。規律は
「生成コードの名前は、解決済みのワードと
して組み立てる」ことであり、それを守る
限り、衛生性の問題は語彙の境界で
処理される。

演習 5.5：`add-secret` の例で、使う側の
`secret` が100で、定義側が1だったら
結果はいくつになるか予測し、理由を
言葉で述べよ。

演習 5.6：一時変数が要る計算を1つ選び、
局所名を使う形とコンビネータで書く形を
比べよ。どちらが読みやすいか、名前が
要るのはどの点か述べよ。

## 5.4 小さいスタック言語の評価器

次に言語そのものを書く。対象は自作の
小さいスタック言語である。プログラムは
データとして表す。トークンの列であり、
トークンは数、文字列（ワード名）、
配列（引用）である。

```factor
{ 3 4 "+" }                 ! 3と4を積んで足す
{ "define" "sq" { "dup" "*" } 5 "sq" }
```

引用が配列であることが、スタック言語の
素直さである。プログラムとデータの区別は
「実行されるかどうか」だけであり、形は
同じ列である。第2章の形式表や第4章の
遅延列と同じく、列のインターフェースが
そのまま言語の骨格になる。

評価器の状態は2つある。データスタック
（ベクタ）と辞書（名前から引用への表）
である。第4章の分類で言えば、どちらも
動的変数に置く。評価の入口で差し替え、
内側は `dstack get`、`dict get` で触る。

```factor
SYMBOL: dstack
SYMBOL: dict

: push-val ( x -- ) dstack get push ;
: pop-val ( -- x ) dstack get pop ;
```

`DEFER: eval-seq` は、前方宣言である。
`prim-if` と `prim-call` が `eval-seq` を
呼ぶが、定義は後ろにある。名前だけ先に
宣言しておくことで、相互参照する定義を
上から順に書ける。宣言した時点では本体は
無く、後で `: eval-seq ... ;` と定義する
ことで結び付く。評価器とプリミティブの
相互再帰は、この1行で支えられている。

基本ワード（プリミティブ）は、スタックを
操作する通常の Factor ワードとして書く。

```factor
DEFER: eval-seq
: prim+ ( -- ) pop-val pop-val + push-val ;
: prim* ( -- ) pop-val pop-val * push-val ;
: prim- ( -- ) pop-val pop-val swap - push-val ;
: prim<= ( -- ) pop-val pop-val swap <= push-val ;
: prim-dup ( -- ) dstack get last push-val ;
: prim-swap ( -- ) pop-val pop-val swap push-val push-val ;
: prim-drop ( -- ) pop-val drop ;
:: prim-if ( -- )
    pop-val :> else-q pop-val :> then-q pop-val
    [ then-q eval-seq ] [ else-q eval-seq ] if ;
: prim-call ( -- ) pop-val eval-seq ;
```

`prim-` と `prim<=` で `swap` が要るのは、
先に取り出した方が右辺だからである。
スタックの上にあるのは後から積まれた値、
つまり式の右側である。この順序の勘定は、
評価器を書くときの典型的な躓きであり、
非対称なケース（`10 3 "-"` が7になるか
-7になるか）で確かめるのがよい。

プリミティブの表は、名前から引用への
連想表である。

```factor
: primitives ( -- assoc )
    H{ { "+" [ prim+ ] } { "*" [ prim* ] } { "-" [ prim- ] }
       { "<=" [ prim<= ] } { "dup" [ prim-dup ] }
       { "swap" [ prim-swap ] } { "drop" [ prim-drop ] }
       { "if" [ prim-if ] } { "call" [ prim-call ] }
       { "choose" [ prim-choose ] } { "must" [ prim-must ] } } ;
```

表の並び順に意味は無い。連想表は名前で
引くものであり、付録の定義ファイルでも
同じ順序で置いてある。順序が意味を持つのは
候補列（次節）やプログラムの列であって、
名前の表ではない。

トークンの種類ごとの失敗の形も、先に
見ておく。数は積まれる（浮動小数点も
積まれる。`{ 1.5 2 "+" }` は `V{ 3.5 }`）。
配列は引用として積まれる。文字列は
ワード名として引かれ、無ければ前述の
悪いエラーで止まる。つまりこの言語には
「文字列リテラル」も「真偽値リテラル」も
無い。`{ "x" }` は名前 `x` の呼び出しとして
扱われ、`{ t }` のような真偽値は
`eval-token` の最後の枝でそのまま積まれる
が、プログラムとして書く形は用意されて
いない。トークンの種類は、数・配列・
文字列の3つに割り切ってある。

`choose` と `must` は次節の変種で使う。
評価の中心はトークン1個の処理である。

```factor
:: eval-token ( tok -- )
    tok number? [ tok push-val ] [
    tok array? [ tok push-val ] [
    tok string? [
        tok dict get at* [ eval-seq ] [
            drop tok primitives at call( -- )
        ] if
    ] [ tok push-val ] if ] if ] if ;
```

数は積む。配列（引用）も積むだけで、
実行しない。文字列はまず辞書を引き、
あればその引用を評価し、無ければ
プリミティブ表を引く。引用が積まれる
だけであることが、この言語の遅延である。
`{ { "nosuch" } "drop" 42 }` は、未知の
ワードを含む引用を捨てるので、エラーに
ならず42を残す（実測は付録の確認出力）。
実行されないコードは、間違っていても
咎められない。これは引用の一般的な性質で
あり、条件分岐の枝が引用である理由でも
ある。

列の評価には、1つだけ特殊形式がある。
`define` である。

```factor
:: eval-seq ( prog -- )
    prog empty? [ ] [
        prog first "define" = [
            prog third prog second dict get set-at
            prog 3 tail eval-seq
        ] [
            prog first eval-token prog rest eval-seq
        ] if
    ] if ;
```

なぜ `define` だけ特別なのか。名前は
データとして受け取りたいのに、通常の
トークンとして評価すると、名前の文字列が
ワードとして引かれてしまうからである。
当初の設計では `define` をプリミティブに
して、名前と引用をスタックから受け取る
形を試みたが、名前のトークン自体が
先に評価されて止まった（実測）。特殊形式は
「評価の規則を変える場所」の名前であり、
どの言語にも必ずある。Scheme の `define` や
`lambda`、Factor の `:` や `PHRASE:` と
同じ種類のものである。評価器を書くと、
特殊形式がどこに要るかが設計の中心に
なることが分かる。

`define` の端の形も実測しておく。
名前や本体が欠けた `{ "define" }` や
`{ "define" "x" }` は、列の範囲外アクセス
（`Sequence index out of bounds`）で止まる。
特殊形式は評価の規則を変える代わりに、
形の検査も自分で持たなければ、悪い形は
実装の都合のエラーになる。再定義は
黙って上書きされる。`x` を42の後に43で
定義し直せば、後の `x` は43である（実測）。
引用の中の `define` は、引用が実行される
まで効かない。`{ { "define" "x" { 42 } } "call" "x" }` は42を残す（実測）。特殊形式
であることは、引用の遅延を破らない。

`prim-if` の型の前提も明示する。条件は
真偽値でなくてもよい。`1` は真として扱われ
`{ 1 { 2 } { 3 } "if" }` は `V{ 2 }`、
`f` は偽で `V{ 3 }` である（実測）。
枝が配列でなければ、選ばれた枝の評価で
止まる。`{ t 2 3 "if" }` は数 `2` を列として
評価しようとして `length` の no-method で
止まる（実測）。スタックが足りなければ
範囲外アクセスで止まる。型の検査は
どこにも無い、というのがこの評価器の
正直な姿である。

入口は状態を用意して評価し、スタックを
返す。

```factor
:: run ( prog -- stack )
    V{ } clone dstack [
        H{ } clone dict [ prog eval-seq dstack get ]
        with-variable
    ] with-variable ;
```

実行例である（付録の確認出力より）。

```text
{ 3 4 "+" } run .                    → V{ 7 }
{ "define" "sq" { "dup" "*" } 5 "sq" } run .
                                     → V{ 25 }
```

再帰も、辞書引きが実行時に行われる
おかげで自然に書ける。階乗はこうなる。

```factor
{ "define" "fact"
  { "dup" 1 "<=" { "drop" 1 }
    { "dup" 1 "-" "fact" "*" } "if" }
  5 "fact" } run .
```

```text
V{ 120 }
```

`fact` の本体の中で `fact` を引く時点では、
辞書に既に登録されている。定義と使用の
順序が実行時の辞書で決まることが、
再帰を可能にしている。逆に言えば、
未定義の名前は実行時まで分からない。
`{ 3 "nosuch" }` を実行すると、プリミティブ
表にも無い名前の引用 `f` を呼ぼうとして
止まる（実測、冒頭行のみ引用）。

```text
Generic word call does not define a method for the POSTPONE: f class.
```

これは悪いエラーである。未知のワード名を
名指しせず、`f` を呼んだことだけが残る。
評価器の品質は、成功時の短さだけでなく、
失敗の報告で決まる。ここは演習で直す
対象にする。

失敗したときの状態の後始末も見ておく。
`run` は `with-variable` で束縛を差し替える
ため、内側でエラーが起きて `recover` で
受けても、外側の束縛は元に戻っている。
外側に `V{ 777 }` を置いて未知ワードで
止め、`recover` の中で `dstack get` を
見ると `V{ 777 }` である（実測）。入口で
用意したスタックと辞書は、失敗と一緒に
捨てられる。次の `run` は新しい状態から
始まる。この「失敗しても外を汚さない」
性質は、動的変数の差し替えが持つ
後始末であり、次節の amb 用入口では
失われる。

演習 5.7：未知のワードで止まるとき、
ワード名を名指しするエラーを出すよう
`eval-token` を直せ。プリミティブ表にも
辞書にも無い場合に、何を投げるか設計し、
実出力で確かめよ。

演習 5.8：`prim-` の `swap` を外すと
`{ 10 3 "-" }` はいくつになるか予測して
から確かめよ。非対称なケースが順序の
誤りを捕まえる理由を言葉で述べよ。

演習 5.9：この言語に `when`（条件と引用を
受け取り、真なら実行する）を足せ。
プリミティブで足りるか、特殊形式が要るか
判断し、理由を述べよ。

## 5.5 変種：amb を評価器に入れる

第4章の amb は、探索を宣言の形で書く
道具だった。評価器に `choose` と `must` を
足すと、小さい言語が非決定性を持つ。

```factor
:: prim-choose ( -- )
    pop-val :> cands dstack get clone :> saved
    cands amb-lazy :> choice
    saved clone dstack set choice push-val ;
: prim-must ( -- ) pop-val must-be-true ;
```

候補の列を受け取り、1つ選んで積む。
`must` は条件が偽なら失敗して、直前の
選択へ戻る。`amb-lazy` の効果は
`( seq -- elt )` で、列から1要素を選んで
返す。マクロの `amb` がリテラル列を
解析時に展開するのに対し、`amb-lazy` は
実行時に渡ってきた列をそのまま受け取る
通常のワードである。候補が実行時に決まる
評価器では、こちらしか使えない。

`prim-choose` の保存・復元を追跡する。
候補列を取り出した時点のスタックを
`saved` に複製し、選択のたびに
`saved clone` で復元してから選んだ値を
積む。複製が2回あるのは、保存した複製
自体を次の選択でも使い回すためである。
復元せずに積むだけだと、前の選択で積んだ
値が残り、解のスタックが汚れる。例えば
`{ 99 { 1 2 } "choose" "+" }` は
`V{ V{ 100 } V{ 101 } }` になる（実測）。
99は両方の解に共通し、選択の値だけが
入れ替わる。これが保存・復元の仕事である。第4章の比の探索は、
この言語ではこう書ける。

```factor
[ { { 1 9/8 5/4 4/3 3/2 } "choose" "dup" 3/2 "*"
    2 "<=" "must" } run-amb ] bag-of .
```

```text
V{ V{ 1 } V{ 1+1/8 } V{ 1+1/4 } V{ 1+1/3 } }
```

完全五度上げてもオクターブを超えない比が
4つ集まる。第4章で Factor の amb で
書いた探索と、同じ答えである。

ここには2つの実測の教訓がある。第一に、
`amb` はマクロであり、リテラルの列にしか
使えない。実行時に渡ってくる候補列には
`amb-lazy` を使う。§5.1 の「マクロは
解析時に見えているものにしか使えない」が、
ライブラリの内部でも同じ形で現れている。

第二に、状態と継続の相互作用である。
`run` は動的変数 `with-variable` で
スタックと辞書を差し替えるが、その内側で
継続による巻き戻しが起きると、解は
1つしか集まらなかった（実測）。
動的変数の束縛は実行経路に結び付いて
おり、継続で経路を戻る操作と相性が悪い。
そこで amb 用の入口 `run-amb` は、
大域変数への代入で状態を用意し、
`prim-choose` の側でスタックの複製を
保存して、選択のたびに復元する。

```factor
:: run-amb ( prog -- stack )
    V{ } clone dstack set-global
    H{ } clone dict set-global
    prog eval-seq dstack get clone ;
```

ただし `run-amb` の後始末は `run` より
弱い。大域変数に置いた状態は、探索が
終わっても残る。解を集めた後に
`dstack get` を見ると最後の解のスタックが
残っており、続けて `{ 9 } run-amb` を
呼ぶと、結果は `V{ 9 }` ではなく
前の解に9が積まれた形になることがある
（実測）。入れ子に呼ぶ場合も、内側の
`run-amb` が外側のスタックと辞書を
上書きするため、外側の探索は壊れる。
大域変数は「探索の間だけ生きる状態」を
置く場所としては粗く、入口を分けた代償が
ここに現れる。解が無い場合の形も
決めておく。条件を満たす解が無ければ
`bag-of` は空ベクタ `V{ }` を返し、
候補が空の `choose` は
`Backtracking failure` で止まる（実測）。
「解なし」と「候補なし」は別の形であり、
どちらも設計として明示すべき境界である。

第4章で「書き換えは巻き戻らない」と
実測したことの、設計への反映である。
巻き戻らない状態は、戻りたい場所で
明示的に保存し、復元する。継続と状態の
相互作用は、分類表（第4章 §4.3）だけでは
決まらず、失敗の形を実測して初めて
設計が決まる。

演習 5.10：`prim-choose` からスタックの
保存・復元を外すと、解の集まりはどう
なるか予測してから確かめよ。書き換えが
巻き戻らないことと接続して説明せよ。

演習 5.11：`choose` を2回使う探索を
1つ書け。候補の順序が解の順序を決める
ことを実出力で確かめ、費用の見積もりを
言葉で述べよ。

## 5.6 コンパイラの素描：評価を前倒しする

評価器は、トークンを見るたびに辞書と
プリミティブ表を引く。プログラムの形が
先に分かっているなら、その解釈を前倒し
できる。それがコンパイラである。算術の
断片については、トークンを Factor の
引用の断片へ写し、連結するだけでよい。

```factor
: prim-words ( -- assoc )
    H{ { "+" [ + ] } { "*" [ * ] } { "-" [ - ] }
       { "<=" [ <= ] } { "dup" [ dup ] }
       { "swap" [ swap ] } { "drop" [ drop ] } } ;
DEFER: compile-seq
:: compile-token ( tok -- quot )
    tok number? [ tok 1quotation ] [
    tok array? [ tok compile-seq 1quotation ] [
        tok prim-words at
    ] if ] if ;
: compile-seq ( prog -- quot )
    [ compile-token ] map concat ;
```

数は「その数を積む引用」に、ワード名は
対応する Factor ワードの引用に、配列は
「コンパイルした引用を積む引用」になる。

```factor
{ 3 4 "+" 5 "*" } compile-seq dup . call( -- n ) .
{ 5 "dup" "*" 1 "+" } compile-seq dup . call( -- n ) .
```

```text
[ 3 4 + 5 * ]
35
[ 5 dup * 1 + ]
26
```

評価器の答え（35）と一致する。コンパイル
結果は通常の Factor 引用であり、そのまま
実行でき、効果推論の対象にもなる。
評価器が実行時に払っていた辞書引きは、
コンパイル時に済んでいる。

未知の名前と定義済みの名前の扱いも
実測しておく。`{ "nosuch" } compile-seq`
は `f` を返す。表に無い名前は `f` になり、
連結の過程で消える。エラーにはならない。
`define` を含むプログラムも同様で、
`{ "define" "sq" { "dup" "*" } } compile-seq`
は名前の部分が消え、本体の引用だけが
残る（実測）。コンパイラは未知の名前を
咎めず、黙って落とす。これは評価器の
悪いエラーとは逆向きの悪さであり、
「止まらないこと」が正しさではない例である。

引用のコンパイルと実行の境界も見ておく。
`{ { 3 4 "+" } } compile-seq` は
`[ [ 3 4 + ] ]` になり、外側を実行すると
内側の引用が積まれ、それを実行して初めて
7になる（実測）。配列は「コンパイルした
引用を積む引用」になるので、遅延の段数は
保たれる。`call` が表に無いのは、この
段数を実行時に潰す操作だからである。

コンパイル結果への効果推論も働く。
`{ 3 4 "+" } compile-seq` に `infer` を
掛けると `( -- x )` が返る（実測）。
評価器では実行するまで分からなかった
「値を1つ残す」ことが、コンパイル結果
については静的に分かる。効果の知識が
境界に現れる、という主張の実物である。

ただし、この素描には境界がある。`if` と
`call` と `define` は表に入っていない。
`if` は Factor でもマクロであり、枝の
引用がリテラルでなければ展開できない。
コンパイルされた枝は実行時に作られた
引用であり、その効果はコンパイラには
見えない。`define` は辞書という実行時の
状態を変える操作であり、引用の連結では
表せない。つまり、コンパイルできる断片は
「効果が静的に分かる断片」であり、境界は
効果宣言の知識の有無に現れる。これは
第1章の契約、第5.1節のマクロの制限と
同じ線である。次章で Factor 自身の
コンパイラを読むとき、この線がどこに
引かれているかを見ることになる。

評価器とコンパイラの一致は、主張として
述べるべきものである。同じプログラムに
ついて、評価器のスタックとコンパイル結果の
実行が一致することを、ケースで確かめる。
非対称なケースで実際に確かめる。
`{ 10 3 "-" }` は評価器で `V{ 7 }`、
コンパイル結果の実行で7。順序を逆にした
`{ 3 10 "-" }` は `V{ -7 }` と -7である
（実測）。`swap` を含む
`{ 1 2 "swap" "-" }` も両者1で一致する。
有限個のケースは証明ではないが、順序の
取り違えのような誤りは非対称なケースが
捕まえる。次節では、断片についての法則を
証明する側へ進む。

演習 5.12：評価器とコンパイラの一致を
確かめるケースを5つ設計せよ。順序の
誤りを捕まえる非対称なケースを含め、
なぜそのケースで足りると考えるか述べよ。

## 5.7 法則を述べて証明する：評価器の断片

法則演習の柱に進む。本章の問いは、
「評価器について、何が証明できて何が
できないか」である。評価器全体は状態と
辞書と継続を持ち、値の等式の言語には
そのまま乗らない。そこで断片を切り出す。
スタックを値として受け渡す純粋な形で、
「積む」と「上2つを足す／掛ける」だけを
取り出す。

スタックは有理数の列で、先頭が上である
とする。積む操作と、上2つを畳む操作を
書く。

```factor
:: push-on ( x stack -- stack' )
    x 1array stack append ;
:: add-top ( stack -- stack' )
    stack first stack rest first +
    1array stack rest rest append ;
:: mul-top ( stack -- stack' )
    stack first stack rest first *
    1array stack rest rest append ;
```

法則は、積んでから畳むことが、畳んだ値を
積むことと等しい、という主張である。

- 加法：`addTop (pushOn b (pushOn a s))`
  が `pushOn (a + b) s` に等しい
- 乗法：`mulTop (pushOn b (pushOn a s))`
  が `pushOn (a * b) s` に等しい

どちらも任意の有理数 `a`、`b` と
任意の列 `s` についての主張である。

向きの対応を固定する。評価器の
データスタックはベクタで、末尾が上である。
純粋な断片の列は先頭が上である。向きが
逆なのは、列のインターフェース
（`first`、`rest`、`append`）で書くときに
先頭を上とする方が自然だからであり、
対応は「ベクタの末尾＝列の先頭」である。
`push-on` は先頭に足す。評価器の
`push-val` が末尾に足すことと、向きを
除いて同じ操作である。

順序に注意する。先に `a`、次に `b` を
積むので、上にあるのは `b` である。
`add-top` が計算するのは `b + a` であり、
法則の右辺 `a + b` との一致には
交換法則が要る。非対称な主張の形が、
証明に何が要るかを決めている。

検証用語彙 `eval-proof` は、リポジトリ
直下に置く形である（配置と実行形は
第2章 §2.6 と同じ前提で、Lean が
PATH 上にあること）。

```factor
! eval-proof/eval-proof.factor
USING: arrays assocs combinators factor.lean
factor.lean.decl kernel locals math prettyprint
sequences ;
IN: eval-proof
LEAN-TYPES: { { "x" "Rat" } { "a" "Rat" }
    { "b" "Rat" } { "stack" "List Rat" }
    { "s" "List Rat" } } ;
:: push-on ( x stack -- stack' )
    x 1array stack append ;
:: add-top ( stack -- stack' )
    stack first stack rest first +
    1array stack rest rest append ;
:: mul-top ( stack -- stack' )
    stack first stack rest first *
    1array stack rest rest append ;
LAWS: {
  H{ { "name" "law_add_top" }
     { "statement"
       "∀ (a b : Rat) (s : List Rat), addTop (pushOn b (pushOn a s)) = pushOn (a + b) s" }
     { "tactic"
       "intro a b s; show (b + a) :: s = (a + b) :: s; rw [Rat.add_comm]" } }
  H{ { "name" "law_mul_top" }
     { "statement"
       "∀ (a b : Rat) (s : List Rat), mulTop (pushOn b (pushOn a s)) = pushOn (a * b) s" }
     { "tactic"
       "intro a b s; show (b * a) :: s = (a * b) :: s; rw [Rat.mul_comm]" } }
} ;
CASES: {
  H{ { "name" "add-top-case" }
     { "lean" "addTop [4, 3, 10]" }
     { "factor" [ { 4 3 10 } add-top ] }
     { "shape" "list" } }
  H{ { "name" "mul-top-case" }
     { "lean" "mulTop [4, 3, 10]" }
     { "factor" [ { 4 3 10 } mul-top ] }
     { "shape" "list" } }
} ;
```

実行は、報告の欄を順に表示する小さな
ファイルから行う（第4章 §4.6 と同じ形で、
語彙名を `eval-proof` に替えたもの）。
報告は次の通りである（実測、欄は
proved、unproved、passed、failed、
unsupported、errors の順）。

```text
{ "law_add_top" "law_mul_top" }
{ }
{ "add-top-case" "mul-top-case" }
{ }
{ }
{ }
```

2法則とも証明済み、ケースも合格である。
橋が生成した Lean 定義は次の形である
（報告の `source` 欄から抜粋、実測）。

```lean
def pushOn (x : Rat) (stack : List Rat) : List Rat :=
  ([ x ] ++ stack)
def addTop (stack : List Rat) : List Rat :=
  ([ (List.head! stack + List.head! (List.tail stack)) ]
   ++ List.tail (List.tail stack))
```

`head!` は空列で既定値を返す全域化であり
（第2章の `Inhabited` と同じ話）、法則は
空の `s` でも成り立つ形で述べられている。
ケースの `"shape" "list"` は、Lean 側の
列表示 `[4, 3, 10]` と Factor 側の配列表示を
列として比べる指定である。省略すると
ケースは不合格になる（実測：proved は
そのままで、passed が空、failed に
両ケースが入る）。表示の形の指定は、
差分テストの照合方法の一部である。

タクティクの `show` は、定義を展開した
後のゴールの形を書き下すものである。
`show` はゴールを変えるのではなく、
定義により等しい形に書き換えて見せる
ためのもので、展開の結果と一致しなければ
その時点で失敗する。
展開すれば両辺は `(b + a) :: s` と
`(a + b) :: s` になり、残るのは交換法則
だけである。証明の仕事は、定義の形を
見通すことと、残りを名指しすることに
分かれる。

ここでも境界を正直に置く。証明できたのは
断片の法則であり、評価器全体の正しさでは
ない。辞書、`define`、`if`、継続、
未知ワードのエラーは、証明の外にある。
評価器とコンパイラの一致も、ケースで
確かめる範囲に留まる。ただし断片の切り出し
自体が設計判断である。状態を値に変え、
操作を純粋な関数にすれば、法則の言語に
乗る。第4章の遷移の法則と同じ教訓が、
言語を作る側でも繰り返される。

減法で非対称性を見る。評価器の `-` は
「次に積まれた値から上を引く」ので、
純粋な断片では `sub-top` を
`stack rest first stack first -` と書く。
法則は
`subTop (pushOn b (pushOn a s)) = pushOn (a - b) s`
であり、 `rfl` で証明できる。
向きを間違えた `pushOn (b - a) s` の法則は
未証明に残る（実測）。加法・乗法では
交換法則が向きの誤りを隠したが、減法では
法則文の向き自体が主張の正しさを決める。
非対称な演算は、順序の設計を法則の形で
固定する道具になる。

なお、切り出しの過程で橋の境界にも
当たった。`prefix` を使う形では報告の
unsupported 欄に `{ "prefix" }`、errors 欄に
`untranslatable word: prefix` が入り、
法則は未証明、ケースは不合格になる
（実測）。`unclip` も同様に名指しされる。
`first`、`rest`、`append` の形に書き換えて
通した。証明できる形への書き換えは、
意味を保つ範囲で表現を選ぶ作業であり、
その選択自体が検証可能性の設計である。

演習 5.13（法則演習）：`dup` に対応する
純粋な操作 `dup-top` を書き、「積んでから
複製する」法則を述べて証明できるか試せ。
未証明なら記録の型で残せ。

演習 5.14（法則演習）：`swap` に対応する
操作について、2回適用すると元に戻る
法則を述べよ。スタックに2つ以上ある
という前提を、法則文の形でどう表すか
考えよ。

演習 5.15（法則演習）：評価器全体の
正しさを法則として述べたい主張を1つ
言葉で書き、それが値の等式で述べられない
理由を説明せよ。断片を切り出せば述べられる
部分はどこかも述べよ。

## 5.8 まとめと演習

本章の弧を振り返る。マクロは解析時に
引用を組み立て、構文拡張は読み方を
変えた。衛生性の問題は、ワード名は語彙で
守られ、局所名は導入自体が制限される形で
姿を変えた。評価器は、プログラムがデータ
であることの実演であり、特殊形式が設計の
中心に現れた。amb を入れると、状態と継続の
相互作用が設計を決めた。コンパイラの素描は
解釈の前倒しであり、その境界は効果の
知識に現れた。そして法則は、断片を純粋な
形に切り出すことで証明できた。

誤読への留保を置く。マクロは高階ワードの
代わりではなく、解析時に確定した形だけを
扱う。構文拡張は意味を増やすのではなく
書き方を増やすもので、受け付ける範囲の
設計を怠れば壊れた値が黙って生まれる。
衛生性は仕組みの保証ではなく組み立て方の
規律である。評価器が短いことは正しさでは
なく、失敗の報告と型の前提まで含めて
初めて品質になる。コンパイラが止まらない
ことは、未知の名前を落としているだけかも
しれない。証明できたのは断片の法則であり、
評価器全体ではない。

言語的抽象とは、言語の部品を自分で作り、
その部品の境界——解析時か実行時か、
特殊形式はどこか、証明できる断片はどこか
——を自分で決めることである。通し例の
音楽は、フレーズ記法として言語の側に
回った。次章では Factor 自身の機械を
読む。自分のワードがどうコンパイルされ、
スタック機械の上でどう走るかを辿る。

演習 5.16：この小さい言語に、音楽の
フレーズを値として扱うワードを1つ足す
設計を言葉で述べよ。トークンの形、
辞書との関係、証明できる断片はどこかを
含めて述べよ。

### 付録：本章の定義ファイル

構文は `phrase-syntax/phrase-syntax.factor`、
評価器は `lang-demo/lang-demo.factor` として
置く。構文を使う側と定義する側を分ける
必要があるため、ファイルは2つである
（§5.2）。読み込み順は、語彙ルートに
両方を置き、`lang-demo` を実行すれば
`USING: phrase-syntax` により構文側が
先に読み込まれる。逆に構文側だけを
実行しても、使う側の定義は入らない。
§5.7 の検証用語彙 `eval-proof` と、
§5.3 の衛生性の実験語彙（`hyg-a`、`hyg-b`
など）は含まない。そちらはリポジトリ直下
および実験用に別に置く（§5.3、§5.7）。
付録に含まれるのは、主題の記法、評価器、
amb 変種、コンパイラ素描である。

```factor
! phrase-syntax/phrase-syntax.factor
USING: arrays kernel lexer math.parser parser sequences
splitting ;
IN: phrase-syntax
:: parse-note-token ( str -- note )
    str ":" split1 :> dur-str :> ratio-str
    ratio-str string>number
    [ "bad note token" throw ] unless*
    dur-str [ string>number ] [ 1 ] if* 2array ;
SYNTAX: PHRASE:
    ";" parse-tokens [ parse-note-token ] map suffix! ;
```

```factor
! lang-demo/lang-demo.factor
USING: arrays assocs backtrack hashtables kernel locals math
namespaces phrase-syntax prettyprint quotations sequences
strings vectors ;
IN: lang-demo

! --- phrase literal syntax (phrase-syntax vocab) ---
: theme ( -- phrase ) PHRASE: 1 9/8 5/4 3/2:2 ; ;
: total-dur ( phrase -- dur ) [ second ] map sum ;

! --- mini stack language evaluator ---
SYMBOL: dstack
SYMBOL: dict

: push-val ( x -- ) dstack get push ;
: pop-val ( -- x ) dstack get pop ;

DEFER: eval-seq
: prim+ ( -- ) pop-val pop-val + push-val ;
: prim* ( -- ) pop-val pop-val * push-val ;
: prim- ( -- ) pop-val pop-val swap - push-val ;
: prim<= ( -- ) pop-val pop-val swap <= push-val ;
: prim-dup ( -- ) dstack get last push-val ;
: prim-swap ( -- ) pop-val pop-val swap push-val push-val ;
: prim-drop ( -- ) pop-val drop ;
:: prim-if ( -- )
    pop-val :> else-q pop-val :> then-q pop-val
    [ then-q eval-seq ] [ else-q eval-seq ] if ;
: prim-call ( -- ) pop-val eval-seq ;
:: prim-choose ( -- )
    pop-val :> cands dstack get clone :> saved
    cands amb-lazy :> choice
    saved clone dstack set choice push-val ;
: prim-must ( -- ) pop-val must-be-true ;
: primitives ( -- assoc )
    H{ { "+" [ prim+ ] } { "*" [ prim* ] } { "-" [ prim- ] }
       { "<=" [ prim<= ] } { "dup" [ prim-dup ] }
       { "swap" [ prim-swap ] } { "drop" [ prim-drop ] }
       { "if" [ prim-if ] } { "call" [ prim-call ] }
       { "choose" [ prim-choose ] } { "must" [ prim-must ] } } ;

:: eval-token ( tok -- )
    tok number? [ tok push-val ] [
    tok array? [ tok push-val ] [
    tok string? [
        tok dict get at* [ eval-seq ] [
            drop tok primitives at call( -- )
        ] if
    ] [ tok push-val ] if ] if ] if ;

:: eval-seq ( prog -- )
    prog empty? [ ] [
        prog first "define" = [
            prog third prog second dict get set-at
            prog 3 tail eval-seq
        ] [
            prog first eval-token prog rest eval-seq
        ] if
    ] if ;

:: run ( prog -- stack )
    V{ } clone dstack [
        H{ } clone dict [ prog eval-seq dstack get ]
        with-variable
    ] with-variable ;

:: run-amb ( prog -- stack )
    V{ } clone dstack set-global
    H{ } clone dict set-global
    prog eval-seq dstack get clone ;

! --- compiler sketch (arithmetic fragment) ---
: prim-words ( -- assoc )
    H{ { "+" [ + ] } { "*" [ * ] } { "-" [ - ] }
       { "<=" [ <= ] } { "dup" [ dup ] }
       { "swap" [ swap ] } { "drop" [ drop ] } } ;
DEFER: compile-seq
:: compile-token ( tok -- quot )
    tok number? [ tok 1quotation ] [
    tok array? [ tok compile-seq 1quotation ] [
        tok prim-words at
    ] if ] if ;
: compile-seq ( prog -- quot )
    [ compile-token ] map concat ;
```

確認用に、次を末尾に足してよい。
`MAIN: confirm` の役割は第4章付録と
同じである。実行は語彙ルートを指定する。

```text
$ factor -roots=$PWD lang-demo/lang-demo.factor
```

```factor
:: confirm ( -- )
    theme . theme total-dur .
    { 3 4 "+" } run .
    { "define" "sq" { "dup" "*" } 5 "sq" } run .
    { "define" "fact"
      { "dup" 1 "<=" { "drop" 1 }
        { "dup" 1 "-" "fact" "*" } "if" }
      5 "fact" } run .
    { { "nosuch" } "drop" 42 } run .
    { 10 3 "-" } run . { 3 10 "-" } run .
    { 3 4 "+" 5 "*" } compile-seq dup . call( -- n ) .
    [ { { 1 9/8 5/4 4/3 3/2 } "choose" "dup" 3/2 "*"
        2 "<=" "must" } run-amb ] bag-of . ;
MAIN: confirm
```

出力は次の通り（実測）。

```text
{ { 1 1 } { 1+1/8 1 } { 1+1/4 1 } { 1+1/2 2 } }
5
V{ 7 }
V{ 25 }
V{ 120 }
V{ 42 }
V{ 7 }
V{ -7 }
[ 3 4 + 5 * ]
35
V{ V{ 1 } V{ 1+1/8 } V{ 1+1/4 } V{ 1+1/3 } }
```

主題の表示では `5/4` の音符が
`{ 1+1/4 1 }` と帯分数で表示される。
値は第2章の主題と一致する。

核となる確認を3つ、別に置く。いずれも
本文で実測したもので、付録ファイルの
実行には含まれない。

衛生性（§5.3）：使う側にも `secret` がある
語彙で `demo` を実行すると、定義側の
100が足されて次になる。

```text
105
```

悪いトークン（§5.2）：`PHRASE: 1 x 3/2:2 ;`
は解析時に止まる。位置表示は原因の
トークンではなく行末を指す。

```text
bad note token
```

未知ワード（§5.4）：`{ 3 "nosuch" } run` は
名前を名指しせずに止まる。

```text
Generic word call does not define a method for the POSTPONE: f class.
```
