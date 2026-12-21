# 第6章 機械を読む：Factor VM とコンパイラ

『スタックで考える：Factor による計算の構造』第6章。

前章では小さい言語の評価器を書き、
コンパイラの素描まで進んだ。境界は
「効果が静的に分かる断片」に引かれた。
本章では Factor 自身の機械を読む。
自分のワードがどうコンパイルされ、
スタック機械の上でどう走り、どこで
割り当てと回収が起きるかを辿る。
通し例の音楽は、フレーズ操作の費用を
測る対象として戻ってくる。

主張は3つある。第一に、効果宣言は
仕様であると同時にコンパイラへの入力であり、
宣言が合わなければワードは実行できない。
第二に、性能の主張は測定であり法則ではない。
条件を明記して測り、中央値で比べ、
割り当てを別に観測する。第三に、
正しさの法則と費用の主張は別の言語で
述べる。長さの保存は証明できても、
速さは証明できない。

約束はこれまでと同じである。コードは
すべて実行し、出力は実出力を引用する。
ただし本章の数値には2種類ある。
コードサイズや結果の値のように再現する
ものと、実行時間や GC 回数のように
機械と状態で変わるものである。後者は
測定条件と一緒に書き、読者の環境で
同じ値になることは約束しない。

## 6.1 自分のワードを読む

まず最小のワードを、定義・効果・
コンパイル結果の3つの面から読む。

```factor
: square ( x -- y ) dup * ;
: quad ( x -- y ) square square ;
\ square see
\ square def>> .
\ square stack-effect .
[ 3 square ] infer .
\ square word-optimized? .
```

```text
USING: kernel math ;
IN: machine-demo
: square ( x -- y ) dup * ;
[ dup * ]
( x -- y )
( -- x )
t
```

`see` は保存された定義を表示する。
`def>>` は本体の引用そのものである。
`stack-effect` は宣言された効果を返し、
`infer` は引用の効果を推論する。
推論結果 `( -- x )` の `x` は、宣言の
`y` でも入力の `x` でもない。推論器が
高さだけを表すために付ける仮の名前である。
宣言を `( alpha -- beta )` と書いた
ワードでも、`[ 3 square2 ] infer` は
`( -- x )` を返し（実測）、名前は
宣言から引き継がれない。読むべきは
名前でなく、入力と出力の高さである。
`word-optimized?` は、そのワードが
最適化コンパイラでコンパイル済みかを
返す。`t` であることは、定義が
機械語になっていることを意味する。

機械語の大きさも読める。`word-code` の
効果は `( word -- start end )` で、
開始アドレスを下に、終了アドレスを上に
積む（`see` で確認）。だから差は
`swap -`、つまり終了から開始を引く形に
なる。アドレス自体の値は起動ごとに
変わるので、意味があるのは差だけである。

```factor
: code-size ( word -- n ) word-code swap - ;
\ square code-size .
\ quad code-size .
\ + code-size .
```

```text
48
48
5344
```

`square` も `quad` も48バイトである。
`quad` は `square` を2回呼ぶだけなので、
本体は呼び出し2つと出入りで済む。
一方 `+` は5344バイトある。`+` は
総称ワードであり、整数・有理数・浮動小数点
など型ごとの方法への振り分け
（ディスパッチ）を含むからである。
大きさは「仕事の量」ではなく
「そのワードに畳み込まれた分岐の量」を
映す、と読むのが正確である。
なおコードサイズの再現範囲は限られる。
同じ Factor の版、同じ CPU と OS、
同じイメージでコンパイルされた場合の値であり、
版や機械が違えば同じ定義でも変わりうる。
本章のバイト数は、その範囲での実測である。

総称ワードで確かめる。

```factor
GENERIC: size-of ( obj -- n )
M: array size-of length ;
M: integer size-of drop 1 ;
{ 1 2 3 } size-of .
5 size-of .
\ size-of code-size .
M\ array size-of code-size .
```

```text
3
1
176
32
```

`M\ array size-of` は、総称ワード
`size-of` の `array` に対する方法そのものを
積む記法である。`\ size-of` が総称ワードを
積むのに対し、`M\` は型と総称ワード名の
組で方法を指す。
総称ワード本体は176バイト、配列の方法は
32バイトである。振り分けの仕組みは
総称ワード側にあり、方法は小さい。
第2章の総称ワードは「型で分岐する」
抽象だったが、機械の側では分岐表を
持つワードとして実在する。

逆アセンブル、つまり機械語を命令列として
読む道具もある。`tools.disassembler` 語彙の
`disassemble` である。ただし本書の環境では
次の形で止まった（実測、冒頭のみ引用）。

```text
Cannot resolve C library function
Library: DLL" libudis86.so.0"
Symbol: ud_init
DlError: none
```

逆アセンブラは外部の C ライブラリ
`libudis86` に依存し、この環境には
入っていない。有効化するには、その
ライブラリを OS のパッケージ等で入れて
動的リンカから見える場所に置く必要がある
（本書では導入していない。入れるかどうかは
環境の管理者の判断である）。使えるように
なれば、`\ square disassemble` の形で、
アドレス、機械語のバイト列、命令の
ニーモニック、呼び出し先のワード名への
注釈が読めるはずである（道具の文書と
実装からの読みであり、この環境での実出力
ではない）。なお分岐表をコード内に埋め込む
総称ワードでは、データが命令として
誤読される場合があることも文書に明記
されている。道具が無いことは
「読めない」ことと同義ではない。
コードサイズ、最適化の有無、効果推論、
後述の測定が、機械を読む面として残る。
無い道具を有るように書かないことも、
本書の約束の一部である。

演習 6.1：自分の定義したワードを1つ選び、
`see`、`stack-effect`、`word-optimized?`、
`code-size` の4つを記録せよ。本体の
長さとコードサイズの関係について、
予想と実測のずれを述べよ。

演習 6.2：`+` のコードサイズが大きい
理由を、総称ワードの仕組みから説明せよ。
方法を1つ足したら、どのワードの
コードサイズが変わると予想するか。

## 6.2 効果推論はコンパイラの入力

第1章で効果宣言を契約と呼んだ。
機械の側から見ると、宣言はコンパイラが
スタックの形を静的に知るための入力である。
宣言が本体と合わなければ、ワードは
コンパイルに失敗し、実行できない。

```factor
: bad ( x -- y ) dup ;
3 bad .
```

```text
The word bad cannot be executed because it failed to compile

Stack effect declaration is wrong
inferred ( x -- x x )
declared ( x -- y )
```

定義を書いた時点ではなく、呼んだ時点で
止まる（第5章のマクロでも同じ距離感を
見た）。`bad` について
`\ bad word-optimized? .` は `f` を返す
（実測）。最適化コンパイルが通っていない
ワードは、実行の入口で咎められる。

コンビネータに `inline` が要る理由も
ここにある。引用を受け取るワードは、
その引用の効果が分からなければ
スタックの形を決められない。

```factor
: my-bi ( x p q -- y z ) [ keep ] dip call ;
: use-bi ( x -- y z ) [ 1 + ] [ 2 * ] my-bi ;
3 use-bi . .
```

```text
The word my-bi cannot be executed because it failed to compile

Cannot apply 'keep' to an input parameter of a non-inline word
```

`keep` はマクロであり、リテラル引用にしか
適用できない（第5章）。`my-bi` の入力 `p` は
実行時に決まる引用なので、展開できない。
解決は `my-bi` 自体を `inline` にして、
呼び出し側で引用が見える形にすることである。
第1章の自作コンビネータに `inline` が
付いていたのは、このためである。
`inline` を付けた形は実際に動く（実測）。

```factor
: my-bi ( x p q -- y z ) [ keep ] dip call ; inline
: use-bi ( x -- y z ) [ 1 + ] [ 2 * ] my-bi ;
3 use-bi . .
\ use-bi code-size .
\ my-bi word-optimized? .
```

```text
6
4
80
f
```

表示は上から順なので、結果は下に4、
上に6である。`use-bi` は80バイトで、
`my-bi` の本体は呼び出し側へ展開されて
いる。`my-bi` 自体の `word-optimized?` が
`f` なのは、単体では最適化コンパイル
されず、展開先で初めて機械語になるから
である。`inline` は「速くする印」ではなく
「引用が見える場所へ本体を移す印」であり、
移した先で効果が決まることが本質である。

では、通常のワードを `inline` にすると
何が起きるか。コードサイズで見る。

```factor
: square-i ( x -- y ) dup * ; inline
: quad-i ( x -- y ) square-i square-i ;
\ quad code-size .
\ quad-i code-size .
```

```text
48
64
```

`inline` 版は64バイトに増えた。
勘定はこう読む。非 `inline` 版48バイトは
出入りと呼び出し2つ、`inline` 版64バイトは
出入りと本体（`dup *` 相当）の複製2つである。
差の16バイトは、呼び出し1つを本体1つに
置き換えるごとに8バイト増えた分と読める。
ただしこれは差からの読みであり、命令ごとの
内訳は逆アセンブルなしには確定しない。
呼び出しの出入りは消えるが、定義は
大きくなる。どちらが速いかは
測定の問題であり、大きさだけでは決まらない。
小さいワードでは複製の方が安いことも、
大きいワードでは膨張が効くこともある。
`inline` は常によい、とは言えない。
第5章で「展開は定義を大きくする」と述べた
勘定が、ここではバイト数として見える。

境界を固定する。効果推論はスタックの
高さと、引用の効果の整合を検査する。
値の正しさは検査しない。宣言通りの
高さを保ちながら間違った値を返すワードは、
コンパイルを通る。正しさは法則とケースの
仕事であり、§6.8 で扱う。

演習 6.3：効果宣言をわざと間違えた
ワードを書き、推論された効果と宣言の
表示を記録せよ。`word-optimized?` が
何を返すかも確かめよ。

演習 6.4：`my-bi` に `inline` を付けて
動くようにし、`use-bi` のコードサイズを
測れ。`inline` を付けない場合と比べて、
何がどこへ移ったか述べよ。

## 6.3 引用のコンパイルと呼び出し

引用は値である。リテラル引用は
定義の中に埋め込まれ、実行時には
同じオブジェクトが積まれる。

```factor
[ 1 + ] dup eq? .
3 [ + ] curry 3 [ + ] curry eq? .
3 [ + ] curry 4 swap call .
```

```text
t
f
7
```

リテラル引用は同一の物である（`eq?` が `t`）。
一方 `curry` は呼ぶたびに新しい引用を
作る。値を捕まえた引用は、その値と一緒に
割り当てられる。`curry` の代償は
呼び出しの間接参照だけでなく、
割り当てでもある。割り当ての観測は
§6.5 で行う。

呼び出しの形による費用の違いは、
測定で見る。同じ計算を、ワード呼び出し、
引用の `call`、本体を直接書く形の3通りで
100万回回す。測定の道具 `bench-median`
（5回の中央値）は §6.6 で整えるが、
測定の形そのものはここに置く。

```factor
[ 0 1000000 [ 1 + square drop 0 ] times drop ]
bench-median .
[ 0 1000000 [ 1 + [ dup * ] call drop 0 ] times drop ]
bench-median .
[ 0 1000000 [ 1 + dup * drop 0 ] times drop ]
bench-median .
```

条件は、同じプロセス内で順に測り、
各形とも100万回の反復、5回の中央値、
単位はナノ秒である。ある測定では
次の値だった。

```text
ワード呼び出し   25204567
引用の call      26683205
直接書く         24810936
```

しかし中央値そのものが再測定で動く。
同じ形を3回ずつ測り直すと（実測）、
ワード呼び出しは約23.8〜26.0ミリ秒、
引用の `call` は約23.5〜32.5ミリ秒、
直接書く形は約23.0〜23.7ミリ秒の範囲に
散らばった。順序が入れ替わることもある。
差は数パーセントの規模であり、
測定のばらつきと同程度である。
「引用の `call` は遅い」という主張は、
この測定からは強くは言えない。
言えるのは、3通りとも同じ桁であり、
支配的なのはループと演算そのものだ、
ということである。性能の主張は
測定の精度の範囲でしか述べられない。

第5章のコンパイラ素描と接続する。
あちらではトークンを引用へ写して連結し、
効果推論が `( -- x )` を返した。
Factor 自身のコンパイラも、引用の効果が
静的に分かるところまでを最適化し、
分からないところは実行時の呼び出しに
残す。境界の位置は同じで、規模が違う。

演習 6.5：`curry` で作った引用と
リテラル引用について、`eq?` と `=` の
結果を比べよ。第4章の同一性の議論と
どう接続するか述べよ。

演習 6.6：引用を返すワードを書き、
返すたびに新しい引用かどうかを
`eq?` で確かめよ。割り当てが起きる
場所はどこか述べよ。

## 6.4 末尾呼び出しとスタック機械

第1章の過程の形を、機械の言葉で
読み直す。末尾でない再帰は、戻り先と
途中の値を保持し続ける。末尾再帰は
保持するものが無く、同じ場所で回る。

```factor
:: sum-to ( n -- s )
    n zero? [ 0 ] [ n n 1 - sum-to + ] if ;
:: (sum-iter) ( n acc -- s )
    n zero? [ acc ] [ n 1 - acc n + (sum-iter) ] if ;
: sum-iter ( n -- s ) 0 (sum-iter) ;
100 sum-to .
100 sum-iter .
1000000 sum-iter .
```

```text
5050
5050
500000500000
```

`100000 sum-to` は `Data stack overflow` で
止まる（実測、第1章でも見た）。
保持される途中の値がデータスタックを
埋めるからである。一方、第1章の
`: m ( n -- s ) dup zero? [ ] [ 1 - m ] if 0 + ;`
は `100000 m` で `Call stack overflow` に
なる（実測）。こちらは途中の値を
データスタックに残さず、戻り先だけが
積み上がる。機械には値のスタックと
戻り先のスタックの2つがあり、どちらが
先に満ちるかは、保持の形で決まる。
溢れの名前は、保持がどこにあるかを
教えてくれる。`sum-iter` は
100万でも終わる。蓄積変数に仕事を
移すことで、保持が消えた。

ここで正確に述べる。末尾呼び出しが
場所を節約するのは、呼び出しの後に
仕事が残っていないからである。
`sum-to` では再帰の後に `+` が残る。
その残りが、深さに比例する保持になる。
コンパイラが特別な最適化をしている
というより、保持すべきものが無い形を
書いた、というのが実態である。

スタック機械の読み方として固定する。
ワード呼び出しは、データスタックと
戻り先の保持で表される。効果宣言は
データスタックの出入りを決める。
末尾位置は戻り先の保持を消す。
この3つが、本章で機械を読むときの
最小の模型である。実際の VM は
レジスタ割り当てやインラインキャッシュ
などを持つ。インラインキャッシュとは、
呼び出し地点ごとに直近の振り分け結果
（どの型にどの方法が対応したか等）を
覚えておき、次回は表引きを省く仕組みで
ある。それらを本書では扱わない。
模型の外にあるものを、無いとは言わない。

演習 6.7：末尾でない再帰を1つ書き、
何回で溢れるか二分探索で測れ。
溢れる深さが何に依存するか述べよ。

演習 6.8：`sum-to` を蓄積変数なしに
末尾形へ書き換えられるか考えよ。
できないなら、保持が消えない理由を
述べよ。

## 6.5 割り当てと GC

値を作る操作は、ヒープに場所を取る。
使われなくなった場所は、ガベージ
コレクション（GC）が回収する。
Factor のヒープは世代別であり、
若い世代（nursery）が満ちると
小さな回収が走る。現在の姿は
`tools.memory` 語彙の `room.` で読める
（実測、抜粋。値は状態で変わる）。

```text
== Data heap ==

- Nursery space
Size:     2,048 KB
Occupied: 70 KB
Free:     1,977 KB

- Tenured space
Size:             196,608 KB
Occupied:         127,439 KB
```

nursery は2MB、長寿命の領域
（tenured）は192MBで、その大半は
イメージに最初から入っている定義と
データである。コード領域も別にある。

```text
== Code heap ==

Size:             131,068 KB
Occupied:         22,831 KB
Optimized code:   59657 blocks 16,679 KB
Unoptimized code: 32692 blocks 4,189 KB
Inline caches:    13141 blocks  1,963 KB
```

最適化済みコードと未最適化コードが
共存している。`word-optimized?` が `f` の
ワードは、後者の側にある。

割り当ての観測には、GC イベントの
数を使う。`collect-gc-events` は
`tools.memory` 語彙のワードで、
引用の実行中に起きた GC を集めて返す
（`room.` と同じ語彙である）。

```factor
[ 1000000 [ 3 [ + ] curry drop ] times ]
collect-gc-events length .
[ 0 1000000 [ 1 + ] times drop ]
collect-gc-events length .
```

```text
15
0
```

`curry` を100万回作って捨てる計算では
15回の GC が起きた。整数の加算を
100万回回す計算では0回である。
小さい整数（fixnum）は値そのものが
場所に収まり、割り当てを伴わない。
引用の作成は割り当てを伴う。
この対比が、割り当ての有無を
観測する基本形である。
fixnum の境界も測れる（実測）。

```factor
most-positive-fixnum .
most-positive-fixnum class-of .
most-positive-fixnum 1 + class-of .
[ most-positive-fixnum 100000 [ 1 + ] times drop ]
collect-gc-events length .
```

```text
576460752303423487
fixnum
bignum
3
```

境界は2の59乗から1を引いた値であり、
超えると任意精度整数（bignum）になって
割り当てを伴う。同じ加算でも、値の
範囲で割り当ての有無が変わる。
「整数演算は割り当てない」は、
fixnum の範囲内という条件付きの主張である。

注意を2つ置く。第一に、GC 回数は
開始時点のヒープ状態に依存する。
同じ計算でも、直前に何をしたかで
回数は変わる。第二に、占有量の差は
割り当て総量ではない。回収が走れば
占有量は減る。だから本書では、
割り当ての主張には GC 回数を、
占有量は現在の姿の記述にだけ使う。

音楽のフレーズ操作で見る。第2章の
移調は、新しい音符の列を作る。

```factor
:: note-up ( r note -- note' )
    note first r * note second 2array ;
:: phrase-up ( r phrase -- phrase' )
    phrase [ r swap note-up ] map ;
: total-dur ( phrase -- n ) [ second ] map sum ;
```

対象のフレーズは次の形で作る。
同じ音符1000個の列である。

```factor
SYMBOL: big-phrase
1000 [ { 9/8 1 } ] replicate big-phrase set-global
big-phrase get length .
big-phrase get total-dur .
```

```text
1000
1000
```

この1000音のフレーズに移調を100回、
総拍数の計算を100回行い、GC 回数を数える。

```factor
[ 100 [ 3/2 big-phrase get phrase-up drop ] times ]
collect-gc-events length .
[ 100 [ big-phrase get total-dur drop ] times ]
collect-gc-events length .
```

```text
phrase-up    3
total-dur    1
```

移調は音符ごとに新しい配列と有理数を
作る。総拍数は長さの列を作るが、
要素は小さい整数である。どちらも
割り当てるが、量が違う。回数の絶対値は
状態に依存するので、主張は
「移調の方が多く回収を起こした」
という、この測定の範囲のものに留める。
実際、測り直すと移調4回、総拍数0回と
なることもあった（実測）。GC 回数は
割り当て総量そのものではなく、
開始時点の空き容量との兼ね合いで決まる。

総拍数には中間の列を作らない形もある。

```factor
: total-dur2 ( phrase -- n ) 0 [ second + ] reduce ;
big-phrase get total-dur2 .
[ 100 [ big-phrase get total-dur drop ] times ]
bench-median .
[ 100 [ big-phrase get total-dur2 drop ] times ]
bench-median .
```

```text
1000
2747791
1505368
```

（`bench-median` は次節で定義する。
付録の定義ファイルには入っている。）
`reduce` 版は長さの列を作らずに畳むため、
この測定では約半分の時間だった。
GC 回数はこのとき両方とも0回で、
回数だけでは差が見えなかった。
割り当ての観測と時間の測定は、
互いの盲点を補う。

演習 6.9：`map` で列を作る計算と
`each` で捨てる計算について、
GC 回数を比べて記録せよ。開始状態の
影響を減らす工夫を述べよ。

演習 6.10：文字列を連結し続ける計算と
`join` で一度に作る計算の GC 回数を
比べよ。割り当ての形がどう違うか述べよ。

## 6.6 測定の規律

性能を測る道具は `tools.time` 語彙の
`benchmark` である。引用を受け取り、
実行時間をナノ秒で返す。

```factor
[ 0 1000000 [ 1 + ] times drop ] benchmark .
```

1回の測定はばらつく。本書では5回測って
中央値を取る形を標準にする。

```factor
:: bench-median ( quot -- ns )
    5 [ quot benchmark ] replicate sort third ;
    inline
```

読み方はこうである。`replicate` は
測定を5回繰り返して
ナノ秒の列を作り、`sort` で並べ替え、
`third` で3番目、つまり中央の値を取る。
`inline` が要るのは、`benchmark` が
リテラル引用を要求するからである
（§6.2）。中央値は、外れ値に引かれずに
代表値を取るための選択である。
ただし5回のうち最初の1回には、
初回コンパイルやキャッシュの冷たさが
混ざりうる。厳密に比べる場合は、
測る前に同じ計算を1回捨て実行して
温める（ウォームアップ）。本章の数値の
測定では、形ごとに1回の捨て実行を
先に行ったものと、行っていないものが
混ざっているため、主張は桁と向きの
範囲に留める。初回だけを測る場合は、
その旨を条件に書くべきである。
最小値を取る流儀もあるが、本書では
中央値に固定し、条件として明記する。

数値の型による費用を見る。測定の形は
次の3つである。いずれも蓄積変数に
100万回足し込む形で、最後の値は捨てる。

```factor
[ 0 1000000 [ 1 + ] times drop ] bench-median .
[ 0.0 1000000 [ 1.0 + ] times drop ] bench-median .
[ 0 1000000 [ 1/3 + ] times drop ] bench-median .
```

結果は次の通りだった（中央値、ナノ秒。
測り直すと整数約21.4ミリ秒、浮動小数点
約24.2ミリ秒、有理数約64.1ミリ秒と、
同じ桁で再現した）。

```text
整数       22515934
浮動小数点 23659720
有理数     65465017
```

有理数は約3倍かかった。正確な有理数は
分子と分母を持ち、演算のたびに
約分と割り当てを伴うからである。
ただしこの形では蓄積値の分母は3のままで
あり、分子だけが育つ。分母も育つ形では
費用はさらに変わる。有理数が何倍かは、
値の育ち方に依存する条件付きの主張である。
第2章の音楽模型が有理数を選んだのは
正確さのためであり、費用はこの規模で
払っている。フレーズの規模では
問題にならないが、主張としては
「正確さには測定可能な費用がある」
と正確に述べる。

フレーズ操作の時間も測る。1000音の
フレーズ、100回の繰り返しである
（中央値、ナノ秒）。

```text
phrase-up    8589244
total-dur    2795273
```

移調は総拍数の約3倍かかった。
GC 回数の対比（§6.5）と向きが一致する。
時間と割り当ての両方を測ることで、
「なぜ遅いか」の説明が付く。
片方だけでは、主張は弱い。

測定の規律を固定する。条件を書く
（回数、中央値、対象の大きさ）。
比較は同じ条件で行う。結果の値は
機械と状態で変わることを明記する。
そして、測定から言えるのは
「この条件ではこうだった」までであり、
一般の法則ではない。次節の法則演習は、
この線の反対側にある。

演習 6.11：自分のワードについて、
`benchmark` 1回と `bench-median` の
値を10組記録し、ばらつきの大きさを
述べよ。中央値を選ぶ理由を自分の
測定で説明せよ。

演習 6.12：整数の加算を、値が大きく
なる形（桁が増える形）で測り直し、
費用が変わる境界を探せ。結果は
条件と一緒に記録せよ。

## 6.7 FFI とイメージ

機械の境界は2つある。外の C ライブラリへ
出る境界（FFI、外部関数インターフェース）と、
実行状態を保存する境界（イメージ）である。

FFI は、型を宣言して C の関数を
ワードとして呼ぶ仕組みである。

```factor
! ffi-demo/ffi-demo.factor
USING: alien alien.c-types alien.libraries
alien.syntax kernel ;
IN: ffi-demo
LIBRARY: libc
FUNCTION-ALIAS: c-abs int abs ( int n )
```

```factor
-5 c-abs .
5 c-abs .
\ c-abs see
```

```text
5
5
USING: alien.c-types alien.syntax ;
IN: ffi-demo
LIBRARY: libc FUNCTION-ALIAS: c-abs int abs ( int n )
```

宣言は型の対応表である。`int` を渡し
`int` を受け取る、という約束を書くことで、
VM は呼び出しの形を組み立てる。
`FUNCTION-ALIAS:` は、Factor 側の名前
（`c-abs`）と C 側の名前（`abs`）が
違う場合の形である。同じ名前でよければ
`FUNCTION:` と書き、C 側の名前が
そのままワード名になる。
`LIBRARY: libc` は、続く宣言が属する
ライブラリの論理名を指定する。実ファイルへの
解決は OS とライブラリ表が行い、`libc` の
ような標準名は、VM 本体にリンクされた
C ライブラリの記号として解決される
（この環境ではライブラリ表に `libc` の
登録が無く、それでも呼べることを確認した）。
既存の `libc` 語彙にも同じ形の宣言があり、
`strlen` はその語彙のワードである。
`"hello" strlen .` は `5` を返す（実測）。

境界の性質を正確に述べる。型宣言は
主張であり、検査ではない。宣言が実際の
C 関数の型と違えば、VM は間違った形で
呼び出し、結果は未定義である。
効果宣言が本体と照合されるのとは違い、
FFI の宣言は照合相手が外にある。
だから FFI は、信頼できる宣言だけを
置く場所であり、本書では最小の実演に
留める。危険な呼び出しは試さない。

イメージは、ヒープ全体の保存形である。

```factor
image-path .
vm-version .
cpu . os .
```

```text
"<Factor の配置先>/factor.image"
"0.102"
x86.64
linux
```

`image-path` の値は配置先で変わるため、
ここでは形だけを示した。

起動は、イメージを読み込んで
保存された状態から再開することである。
定義もデータもコードも、イメージの中に
ある。`save-image` で現在の状態を
別ファイルに保存できることも実測した
（約153MBのファイルができた。保存先は
一時ファイルで、確認後に削除した）。
リスナーで定義を積み替える開発様式
（第1章）は、このイメージの上で成り立つ。

境界として固定する。イメージは
再現性の単位であると同時に、状態の
持ち越しでもある。イメージに保存された
大域状態は、次の起動にも残る。
第4章の大域変数の議論は、ここでも
同じ形で効く。
互換性の範囲も限られる。イメージには
コンパイル済み機械語とヒープの配置が
含まれるため、同じ VM の版、同じ CPU、
同じ OS で読むことが前提になる。
ソースファイルのような移植性は無く、
別の機械へ持っていく単位ではない
（本書では異なる環境での読み込みは
試していない）。

演習 6.13：`libc` 語彙の宣言を1つ読み、
型の対応を言葉で説明せよ。その宣言が
間違っていたら何が起きるか、試さずに
述べよ。

演習 6.14：自分の環境で `image-path` と
`room.` を記録し、イメージの大きさと
ヒープの占有を比べよ。差は何か述べよ。

## 6.8 法則を述べて証明する：性能と正しさ

法則演習の柱に進む。本章の問いは、
「機械についての主張のうち、何が法則として
証明でき、何が測定に留まるか」である。

性能の主張は法則にならない。
「移調は総拍数の約3倍かかる」は、
機械・状態・規模に依存する測定であり、
値の等式の言語には乗らない。
一方、割り当ての「大きさ」に関する
主張の一部は、長さの法則として述べられる。
移調しても音の数は変わらない。
連結した列の長さは、長さの和である。

比の列に対する移調と、列の連結を
純粋な形で切り出す。

```factor
:: transpose-all ( r ratios -- ratios' )
    ratios [ r * ] map ;
:: join-phrases ( xs ys -- zs ) xs ys append ;
```

法則は2つである。

- 移調の長さ保存：
  `(transposeAll r xs).length = xs.length`
- 連結の長さ：
  `(joinPhrases xs ys).length`
  `= xs.length + ys.length`

どちらも任意の有理数と任意の列についての
主張である。検証用語彙 `alloc-proof` は
付録の外に置く。実行は、橋のある
リポジトリ直下から、検証用語彙のある
場所を語彙ルートに加えて行う
（Lean が PATH 上にあること）。

```sh
factor -roots=$PWD:<alloc-proof の置き場所> -e='USING: factor.lean assocs prettyprint kernel ;
"alloc-proof" verify-factor-vocab
dup "proved" of . dup "unproved" of . dup "passed" of .
dup "failed" of . dup "unsupported" of . "errors" of .'
```

```factor
! alloc-proof/alloc-proof.factor
USING: arrays assocs combinators factor.lean
factor.lean.decl kernel locals math prettyprint
sequences ;
IN: alloc-proof
LEAN-TYPES: { { "r" "Rat" } { "ratios" "List Rat" }
    { "xs" "List Rat" } { "ys" "List Rat" }
    { "zs" "List Rat" } } ;
:: transpose-all ( r ratios -- ratios' )
    ratios [ r * ] map ;
:: join-phrases ( xs ys -- zs ) xs ys append ;
LAWS: {
  H{ { "name" "law_transpose_length" }
     { "statement"
       "∀ (r : Rat) (xs : List Rat), (transposeAll r xs).length = xs.length" }
     { "tactic" "intro r xs; simp [transposeAll]" } }
  H{ { "name" "law_join_length" }
     { "statement"
       "∀ (xs ys : List Rat), (joinPhrases xs ys).length = xs.length + ys.length" }
     { "tactic" "intro xs ys; simp [joinPhrases]" } }
} ;
CASES: {
  H{ { "name" "transpose-case" }
     { "lean" "transposeAll (3/2) [1, 9/8, 5/4]" }
     { "factor" [ 3/2 { 1 9/8 5/4 } transpose-all ] }
     { "shape" "list" } }
  H{ { "name" "join-case" }
     { "lean" "joinPhrases [1, 9/8] [5/4, 3/2]" }
     { "factor" [ { 1 9/8 } { 5/4 3/2 } join-phrases ] }
     { "shape" "list" } }
} ;
```

報告は次の通りである（実測、欄は
proved、unproved、passed、failed、
unsupported、errors の順）。

```text
{ "law_transpose_length" "law_join_length" }
{ }
{ "transpose-case" "join-case" }
{ }
{ }
{ }
```

2法則とも証明済み、ケースも合格である。
タクティクは `simp` で、定義を展開して
列の長さに関する標準の補題に帰着させる。
過程で型対応に `zs` を書き忘れると、
報告は全件未証明・全件不合格で、
errors に `no Lean type for slot: zs` と
出ることも実測した。宣言の欠落は、
法則の真偽とは別の場所で止まる。
型対応の規則を1つ固定する。末尾に
`'` の付いたスロット名は、`'` を外した
名前で対応を引く。だから `ratios'` は
`ratios` の対応で済み、別途書かなくてよい。
一方 `zs` は基になる名前が無いため、
自分の対応が要る。出力スロットも
入力と同じく対応の対象である。

境界を正直に置く。証明できたのは
長さの法則であり、割り当てのバイト数や
GC 回数ではない。長さが保存されることから
「割り当て量が入力に比例する」ことは
示唆されるが、その推論には前提が要る。
要素ごとの割り当てが一定の大きさであること、
中間結果が余分に作られないこと、
回収の費用が割り当て量に比例すること、
といった前提は法則の外にあり、測定で
確かめる側の主張である。比例定数も
回収の回数も法則の外にある。
長さの法則は費用の法則ではない。性能の主張は測定で、
正しさと大きさの骨格は法則で述べる。
この分担が本章の結論である。

演習 6.15（法則演習）：逆行
（列の反転）について長さ保存の法則を
述べ、証明できるか試せ。未証明なら
記録の型で残せ。

演習 6.16（法則演習）：`phrase-up` の
長さ保存を、音符の列の法則として
述べたい。型対応に何が要るか、
橋の境界に当たる場所はどこか述べよ。

演習 6.17（法則演習）：性能の主張を
1つ言葉で書き、それが法則として
述べられない理由を説明せよ。代わりに
測定として述べる形（条件・中央値・
割り当ての観測）を書け。

## 6.9 まとめと演習

本章の弧を振り返る。自分のワードは
定義・効果・コードサイズ・最適化の有無で
読めた。効果宣言はコンパイラの入力であり、
合わなければ実行できない。引用は値であり、
`curry` は割り当てを伴う。末尾位置は
保持を消す。割り当ては GC 回数で観測し、
性能は条件を明記した中央値で比べた。
FFI の型宣言は照合相手が外にある主張であり、
イメージは状態の持ち越しである。
そして長さの法則は証明でき、速さは
測定に留まった。

誤読への留保を置く。最適化コンパイル
済みであることは、速いことの証明ではない。
コードサイズは仕事の量ではない。
`inline` は定義を大きくし、常に速い
わけでもない。測定値は機械と状態で
変わり、一般の法則ではない。GC 回数は
開始状態に依存し、割り当て総量ではない。
有理数の費用の倍率は値の育ち方に依存する。
末尾形は保持を消す形の書き方であり、
魔法の最適化ではない。FFI の型宣言は
照合されない主張である。イメージは
同じ環境での再開の単位であり、移植の
単位ではない。証明できたのは長さの
骨格であり、費用そのものではない。

第5章の境界——効果が静的に分かる断片——は、
Factor 自身のコンパイラでも同じ位置に
あった。言語を作る側の判断と、機械の側の
制約は、同じ線の両面である。次章では
実在の語彙を通し、ここまでの道具を
保守の現場で使う。

演習 6.18：音楽のフレーズ操作を1つ選び、
正しさの法則、割り当ての観測、時間の
測定の3つを設計して言葉で述べよ。
どれが証明で、どれが測定か明記せよ。

### 付録：本章の定義ファイル

定義は `machine-demo/machine-demo.factor` と
`ffi-demo/ffi-demo.factor` の2ファイルである。
`USING:` の各語彙の役割は次の通りである。
`accessors` は `def>>` 等のアクセサ、
`arrays` は配列の方法と `2array`、
`ffi-demo` は FFI 宣言、`generic` は
総称ワード、`io` は表示、`kernel` は
基本ワード、`locals` は `::` の局所名、
`math` は数値演算、`namespaces` は
`big-phrase` の `get` と `set-global`、
`prettyprint` は `.`、`quotations` は引用、
`sequences` は `map` と `replicate` 等、
`sorting` は `sort`、`stack-checker` は
`infer`、`tools.memory` は
`collect-gc-events` と `room.`、
`tools.time` は `benchmark`、`words` は
`word-code` と `word-optimized?` である。
FFI の宣言は使う側と分ける必要はないが、
境界を明示するために分けた。読み込みは
語彙ルートに両方を置き、
`machine-demo` を実行すれば
`USING: ffi-demo` により FFI 側が
先に読み込まれる。§6.8 の検証用語彙
`alloc-proof` と、失敗形の実験
（`bad`、`my-bi`、逆アセンブラ）は
含まない。確認出力は、再現する値だけに
限った。時間と GC 回数は含めない。

```factor
! ffi-demo/ffi-demo.factor
USING: alien alien.c-types alien.libraries
alien.syntax kernel ;
IN: ffi-demo
LIBRARY: libc
FUNCTION-ALIAS: c-abs int abs ( int n )
```

```factor
! machine-demo/machine-demo.factor
USING: accessors arrays ffi-demo generic io kernel
locals math namespaces prettyprint quotations
sequences sorting stack-checker tools.memory
tools.time words ;
IN: machine-demo
: square ( x -- y ) dup * ;
: quad ( x -- y ) square square ;
: square-i ( x -- y ) dup * ; inline
: quad-i ( x -- y ) square-i square-i ;
GENERIC: size-of ( obj -- n )
M: array size-of length ;
M: integer size-of drop 1 ;
:: sum-to ( n -- s )
    n zero? [ 0 ] [ n n 1 - sum-to + ] if ;
:: (sum-iter) ( n acc -- s )
    n zero? [ acc ] [ n 1 - acc n + (sum-iter) ] if ;
: sum-iter ( n -- s ) 0 (sum-iter) ;
:: note-up ( r note -- note' )
    note first r * note second 2array ;
:: phrase-up ( r phrase -- phrase' )
    phrase [ r swap note-up ] map ;
: total-dur ( phrase -- n ) [ second ] map sum ;
: total-dur2 ( phrase -- n ) 0 [ second + ] reduce ;
SYMBOL: big-phrase
:: bench-median ( quot -- ns )
    5 [ quot benchmark ] replicate sort third ;
    inline
: code-size ( word -- n ) word-code swap - ;
: confirm ( -- )
    3 square .
    3 quad .
    \ square code-size .
    \ quad code-size .
    \ quad-i code-size .
    { 1 2 3 } size-of .
    5 size-of .
    \ size-of code-size .
    100 sum-iter .
    { { 1 1 } { 9/8 1 } { 5/4 1 } { 3/2 2 } }
    dup total-dur .
    3/2 swap phrase-up .
    -5 c-abs .
    \ square word-optimized? . ;
MAIN: confirm
```

確認出力は次の通りである（実測）。

```text
9
81
48
48
64
3
1
176
5050
5
{ { 1+1/2 1 } { 1+11/16 1 } { 1+7/8 1 } { 2+1/4 2 } }
5
t
```
