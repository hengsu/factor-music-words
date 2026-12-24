# 第4章 タプルと代数的データ型：レコードは構造体になる

第1章では、音符を表す配列 `{ 音高比 長さ }` を、Lean の構造体 `Note` に対応付けた。
あの対応は人間が前置きファイルに書いたものである。
Factor の側に「音符」という型の宣言は無かった。
本章の主題は、Factor 自身が型を宣言する場合である。
`TUPLE:` 宣言で定義されたタプルは、橋によって Lean の構造体に翻訳される。
構築は `boa`、スロットの読み取りは `slot>>`、述語は `name?`、既定値の構築は `name new` である。
これらはいずれも、構造体の構成子と射影に対応する。
ただし、対応するのは原則として不変なタプルである。
セッターによる破壊的変更は、2026-12-24 から、自分で作った
値に対する場合に限って関数型更新として翻訳できる。
呼び出し側と共有する値への変更、継承、浮動小数点のスロットは
境界の外にあり、名前を挙げて報告される（§4.5）。
また、Factor には和型の宣言が無い。
「音符か休符か」のような選択は、タグ付きのタプルか、`Option` 型のスロットで模型化することになる（§4.4）。

注意は第1章から第3章までと同じである。
証明されるのは翻訳された Lean 定義についての性質であり、翻訳の正しさは差分テストで確かめる。
型の宣言は主張であって、誰も保証しない。
純粋性は必要条件であって十分条件ではない。

題材について正直に述べておく。
リポジトリにはタプルが多くある。
楽譜模型の語彙 `music.notation.model` だけでも、`pitch`、`interval`、`note-event`、`rest-event`、`bar`、`score` など、数十のタプルが宣言されている。
リポジトリ全体では `TUPLE:` 宣言が88件ある（実測）。
しかし、それらの語彙には検証用の宣言が置かれておらず、語彙全体が翻訳できるわけでもない。
第2章・第3章で見た巻き添えの問題があるためである。
そこで本章では、楽譜模型の形を写した小さなデモ語彙 `tuple-demo` を使う。
実在の宣言との違いは、その都度明記する。
つまり、88件という規模は文脈であって、本章で検証が通るのはデモ語彙だけである。
実在の語彙が検証できるようになったわけではない。
また、デモでは実在の宣言に型注釈を付け足すが、これは翻訳のためだけの変更ではない。
型付きスロットは Factor 側でも `boa` の構築時に検査されるので、注釈を付けること自体が Factor プログラムの挙動を変える（§4.2）。
実在の語彙に注釈を付け足す作業は、その副作用を引き受ける判断でもある。

## 4.1 配列からタプルへ

まず、実在の宣言を見る。
`music.notation.model` の冒頭には、次の宣言がある（原文のまま）。

```factor
TUPLE: pitch step semi ratio ;
TUPLE: interval dstep dsemi ratio ;
TUPLE: note-head pitch marks ;
TUPLE: note-event pitch duration marks ;
TUPLE: rest-event duration marks ;
```

`pitch` は音高を表すタプルで、スロットは3つある。
`step` は音名の位置（中央の C が28、オクターブで7進む）、`semi` は半音単位の位置、`ratio` は正確な周波数比である。
`interval` は同じ3つ組を差として読んだものである。
`note-event` は音符の出来事で、`pitch` スロットに `pitch` タプルそのものが入り、`duration` が長さ、`marks` が付随する印の列である。
タプルの中に入れ子のタプルが入る形である。

一方、演奏用の出来事模型 `{ start midi dur }` はタプルではなく、ただの配列である。
第1章の音符と同じで、型の宣言は Factor の側に無い。
配列のままの模型は前置きファイルで構造体に対応付け、タプルの模型は橋が構造体を生成する。
この違いが本章の出発点である。

`tuple-demo` では、実在の形にスロットの型注釈を付けた。
実在の `pitch` は型注釈なしだが、デモでは次のように書く。

```factor
TUPLE: pitch { step integer } { semi rational } { ratio rational } ;
TUPLE: interval { dstep integer } { dsemi rational } { ratio rational } ;
TUPLE: note-event { pitch pitch } { duration rational } { marks array } ;
TUPLE: tone pitch { duration rational } ;
```

`{ step integer }` は、スロット `step` の型が整数であるという注釈である。
`{ pitch pitch }` は、`note-event` の `pitch` スロットの型が `pitch` タプルであるという注釈である。
`tone` の `pitch` スロットには注釈が無い。
理由は §4.4 で述べる。
注釈の選び方には根拠がある。
実在の模型のコメントによれば、`step` は音名の位置で常に整数だが、`semi` は半音単位の位置で、四分音の綴りでは半整数（1/2 の倍数）になる。
だから `step` は `integer`、`semi` と `ratio` は `rational` と注釈した。
これはデモで付け足した注釈であり、実在の宣言は型注釈なしである。
注釈の根拠は模型のコメントと使われ方からの推定であって、宣言自体が保証するものではない。

名前の衝突にも注意が要る。
`pitch` という名前は、タプルのクラス名、`note-event` のスロット名、効果宣言のスロット名の3箇所に現れる。
効果宣言のスロット名は型宣言の鍵になるだけで、クラス名とは別物である。
スロットの読み取り `ratio>>` は、どのタプルのスロットか名前では決まらない。
`pitch` と `interval` の両方に `ratio` スロットがあるが、`ratio>>` は総称ワードで、実行時には値のクラスで振り分けられる。
橋は宣言された入力の型から、どちらの射影かを決める。
`transpose-pitch` の引数が `p` と `i` なのも衝突回避である。
ローカル名を `pitch` にするとクラス名が隠れてしまい、`pitch boa` が「計算されたクラス」への適用としてエラーになる（実測）。

タプルを使うワードは次の通りである。

```factor
: make-pitch ( step semi ratio -- pitch ) pitch boa ;
: pitch-ratio ( pitch -- ratio ) ratio>> ;
: default-pitch ( -- pitch ) pitch new ;

:: transpose-pitch ( p i -- pitch' )
    p step>> i dstep>> +
    p semi>> i dsemi>> +
    p ratio>> i ratio>> *
    pitch boa ;

:: rebuild-pitch ( p -- pitch' )
    p step>> p semi>> p ratio>> pitch boa ;

: pitch-value? ( pitch -- ? ) pitch? ;

:: event-ratio ( event -- ratio ) event pitch>> ratio>> ;
```

`boa` は、スロットの値をすべてスタックに積んだ状態でクラス名に適用し、タプルを構築するワードである。
`ratio>>` はスロット `ratio` の読み取りである。
読み取りの形は `slot>>` であって、`pitch>>ratio` のような形は存在しない（実測）。
`pitch new` は既定値で埋めたタプルを作る。
`pitch?` は述語で、値が `pitch` タプルかどうかを判定する。
`transpose-pitch` は、音高に音程を加えるワードで、元のタプルを変更せず、新しいタプルを `boa` で作り直す。
セッターを使わない「関数型の更新」である。
`rebuild-pitch` は、読み取ったスロットから同じタプルを作り直すワードで、後で法則の題材にする。

実行の様子を見る。

```factor
28 0 1 make-pitch .        ! => T{ pitch { step 28 } { ratio 1 } }
28 0 1 pitch boa 4 7 3/2 interval boa transpose-pitch .
                            ! => T{ pitch { step 32 } { semi 7 } { ratio 1+1/2 } }
default-pitch .             ! => T{ pitch }
28 0 1 pitch boa pitch? .   ! => t
{ 1 2 } pitch? .            ! => f
```

表示では、既定値と等しいスロットは省略される。
`semi` が0の音高では `semi` が表示されず、既定値のタプルは `T{ pitch }` とだけ表示される。
述語 `pitch?` は、配列に対しては `f` を返す。
述語は実行時の検査である。
この点は §4.5 で問題になる。

翻訳結果はこうなる（実際の出力から、構造体と定義の部分を引用する）。

```lean
structure Pitch where
  step : Int
  semi : Rat
  ratio : Rat
deriving Repr, DecidableEq, BEq

structure Interval where
  dstep : Int
  dsemi : Rat
  ratio : Rat
deriving Repr, DecidableEq, BEq

structure NoteEvent where
  pitch : Pitch
  duration : Rat
  marks : List (List Nat)
deriving Repr, DecidableEq, BEq

structure Tone where
  pitch : Option Rat
  duration : Rat
deriving Repr, DecidableEq, BEq

def makePitch (step : Int) (semi : Rat) (ratio : Rat) : Pitch := ⟨ step, semi, ratio ⟩

def pitchRatio (pitch : Pitch) : Rat := Pitch.ratio pitch

def defaultPitch : Pitch := ⟨ 0, 0, 0 ⟩

def transposePitch (p : Pitch) (i : Interval) : Pitch := ⟨ (Pitch.step p + Interval.dstep i), (Pitch.semi p + Interval.dsemi i), (Pitch.ratio p * Interval.ratio i) ⟩

def rebuildPitch (p : Pitch) : Pitch := ⟨ Pitch.step p, Pitch.semi p, Pitch.ratio p ⟩

def pitchValue? (pitch : Pitch) : Bool := true

def eventRatio (event : NoteEvent) : Rat := Pitch.ratio (NoteEvent.pitch event)
```

対応は素直である。
`TUPLE:` 宣言が `structure` になり、スロットがフィールドになる。
`boa` は構成子の `⟨ ... ⟩` 表記になり、読み取り `ratio>>` は射影 `Pitch.ratio` になる。
入れ子のタプルは、フィールドの型が構造体になる形で写る。
構造体は依存関係の順に生成されるので、`NoteEvent` より前に `Pitch` が来る。
`deriving Repr, DecidableEq, BEq` は、表示・等号判定・真偽値の等号を自動生成する指示である。
差分テストの表示比較と、等号を使う翻訳がこれを必要とする。
`marks` の型 `List (List Nat)` についても説明しておく。
型宣言では `List String` と書いたが、`String` は型宣言の中だけの疑似型で、文字列の模型である `List Nat` に展開される。
だから「文字列の列」は `List (List Nat)` になる。
§4.6 のケースで印を `[str "staccato"]` と書くのはこのためで、`str` が文字列リテラルをコードポイントの列に変換し、それを要素とする列が `marks` の値になる。

2つの点に注意してほしい。
第一に、`defaultPitch` は `⟨ 0, 0, 0 ⟩` である。
`ratio` スロットの既定値は0であって、主音を表す1ではない。
既定値は型ごとに決まる機械的なもので、意味のある初期値ではない。
法則の前提条件が「比は正である」のような意味の条件を含む場合、既定値はその前提を満たさないことがある。
`new` で作った値に法則を適用してよいかどうかは、前提条件ごとに確かめる必要がある。
第二に、`pitchValue?` は定数 `true` に翻訳されている。
入力の型が `Pitch` と宣言されている以上、述語は常に真である。
Factor 側の述語は配列に対して `f` を返したが、その入力は模型の外にある。
模型の中では、述語は自明になる。

既定値の規則を、別の形でも確認しておく。
文字列・真偽値・配列・入れ子・`initial:` の例である。
これは `tuple-demo` とは別の小さなデモ語彙 `probe-demo` で、ファイル全体は次の通りである（`probe-demo/probe-demo.factor` に置き、検証の回し方は §4.6 と同じである）。

```factor
USING: accessors arrays factor.lean.decl kernel locals math sequences strings ;
IN: probe-demo
TUPLE: label { text string } { bold boolean } { tags array } ;
TUPLE: wrapped { inner label } { count integer initial: 3 } ;
LEAN-TYPES: { { "label" "Label" } { "wrapped" "Wrapped" }
              { "label.tags" "List String" } { "text" "String" } { "bold" "Bool" } { "tags" "List String" } } ;
: default-label ( -- label ) label new ;
: default-wrapped ( -- wrapped ) wrapped new ;
C: <label> label
: make-label ( text bold tags -- label ) <label> ;
```

```lean
structure Label where
  text : List Nat
  bold : Bool
  tags : List (List Nat)
deriving Repr, DecidableEq, BEq

structure Wrapped where
  inner : Label
  count : Int
deriving Repr, DecidableEq, BEq

def defaultLabel : Label := ⟨ (str ""), false, [] ⟩

def defaultWrapped : Wrapped := ⟨ ⟨ (str ""), false, [] ⟩, 3 ⟩
```

既定値は、整数・有理数が0、文字列が空文字列、真偽値が `false`、配列が空列、タプルのスロットがそのタプルの既定値、`initial:` があればその値である（実測）。
`initial:` で意味のある既定値を指定できるが、それが法則の前提条件を満たすかどうかは宣言した側の責任である。
橋は `initial:` の値をそのまま写すだけで、意味の妥当性は検査しない。
文字列スロットは、第2章で見た文字列の模型により `List Nat` になり、空文字列は前置きの `str ""` で表される。
`marks` や `tags` の `List (List Nat)` は、文字列の列を表している。

構築のもう1つの形が `C:` 宣言である。
`TUPLE:` 宣言だけでは `<pitch>` のような構築ワードは生成されない（実測）。
構築ワードが欲しければ、`C: <label> label` のように明示する。
橋はこの形も翻訳する。

```factor
C: <label> label
: make-label ( text bold tags -- label ) <label> ;
```

```lean
def makeLabel (text : List Nat) (bold : Bool) (tags : List (List Nat)) : Label := ⟨ text, bold, tags ⟩
```

`boa` と同じ構成子に翻訳される。
違いは Factor 側にある。
`C:` は `<label>` という構築ワード自体を生成し、その効果宣言はスロット名を使った `( text bold tags -- label )` になる（実測）。
一方 `boa` は総称ワードで、効果は `( slots... class -- tuple )` という一般形であり、クラス名をスタックに積んでから適用する。
つまり `C:` の構築ワードは、引数の個数と順序が効果宣言として固定され、コンパイル時に検査される。
`boa` はクラスを値として渡す分だけ柔軟だが、効果の検査は一般形の範囲に留まる。
実在のリポジトリでは構築はほぼ `boa` で書かれており、`C:` 宣言は使われていない（実測）。
橋にとってはどちらも同じ構成子であり、法則の述べ方に違いは出ない。

## 4.2 スロットの型はどこから来るか

構造体のフィールドの型は、2つの出所から決まる。
第一は、タプル宣言の型注釈である。
注釈のクラス名は、橋の対応表で Lean の型に写る。
対応の全体は次の通りである（橋の実装と照合し、範囲外のものは実測した）。

| 注釈 | Lean の型 | 型宣言の役割 |
|---|---|---|
| `integer` | `Int` | 宣言があれば一致が必須 |
| `rational` | `Rat` | 宣言があれば一致が必須 |
| `string` | `String`（疑似型、実体は `List Nat`） | 宣言があれば一致が必須 |
| `boolean` | `Bool` | 宣言があれば一致が必須 |
| 宣言済みのタプル名 | その構造体 | 宣言があれば一致が必須 |
| `array` | 要素型が未定 | 宣言が `List ...` か `Phrase` で補完する |
| `sequence` | 要素型が未定 | 宣言が `List ...`、`Phrase`、`String` のいずれかで補完する |
| `object` | 対応なし | 宣言が型全体を与える |
| 注釈なし | 対応なし | 宣言が型全体を与える |
| `float` | 対応なし | 宣言があっても範囲外として報告される |
| その他のクラス名（`fixnum` など） | 対応なし | 範囲外として報告される |

規則はこうである。
注釈が型を確定させる場合（`integer` など）、型宣言はそれと正確に一致しなければならず、食い違えば競合として報告される。
注釈が型を確定させない場合（`array`、`sequence`、`object`、注釈なし）、型宣言が不足分、あるいは型全体を補う。
補完は競合ではない。
第二は、型宣言 `LEAN-TYPES:` の項目である。
スロットについては、`"note-event.marks"` のように「タプル名.スロット名」の鍵で宣言する。
`tuple-demo` の宣言から抜粋する。

```factor
LEAN-TYPES: { { "step" "Int" } { "semi" "Rat" } { "ratio" "Rat" }
              { "dstep" "Int" } { "dsemi" "Rat" }
              { "pitch" "Pitch" } { "p" "Pitch" } { "i" "Interval" }
              { "event" "NoteEvent" } { "duration" "Rat" }
              { "marks" "List String" }
              { "note-event.marks" "List String" }
              { "tone.pitch" "Option Rat" }
              { "tone" "Tone" } { "?" "Bool" } } ;
```

`marks` スロットの注釈は `array` で、要素の型が分からない。
そこで `"note-event.marks"` に `List String` を宣言して補う。
注釈と宣言が両立する補完は、競合ではない。
`tone.pitch` には注釈が無く、宣言が `Option Rat` を与える。
スロット名だけの項目（`"marks"` など）は、効果宣言のスロットに対する宣言である。
タプルのスロットに対する宣言とは鍵が違う。
同じスロット名を持つタプルが複数ある場合、「タプル名.スロット名」の鍵が曖昧さを解消する。

注釈と宣言が食い違う場合は、黙って選ばずに報告される。
例えば `tone` の `pitch` スロットに `rational` と注釈したうえで、宣言で `Option Rat` を与えると、検証は次のエラーで止まる（実際の出力）。

```text
tuple slot type conflict: tone.pitch annotated rational (Rat) but the type environment declares "tone.pitch" as Option Rat; refusing to choose silently
```

「注釈は `rational`（`Rat`）だが、型宣言は `Option Rat` と宣言している。黙って選ぶことは拒否する」という報告である。
注釈も宣言も無いスロットも、報告されて止まる。

```text
no Lean type for tuple slot box.contents: untyped slot; declare "box.contents" in the type environment
```

型注釈なしのスロットは、型宣言で型を与えなければ翻訳できない。
実在の `music.notation.model` のタプルは型注釈なしである。
あの語彙を検証対象にするなら、全スロットについて型宣言を書く必要がある。
宣言は主張である、という第1章の注意はここでも効く。
スロットの型を取り違えても、型検査が捕まえるとは限らない。
ただし、取り違え方が問題になる。
効果宣言のスロット型だけを入れ替えた場合、例えば `step` を `Rat`、`semi` を `Int` と宣言すると、`boa` の引数の型がスロットの注釈（`Int` と `Rat`）と合わず、翻訳は型不一致で止まる（実測）。
注釈と型宣言の両方を入れ替えた場合は話が違う。
`step` を `rational`、`semi` を `integer` と注釈し直し、型宣言も合わせると、検証は通ってしまう（実測）。
その場合、第1章以来の法則文 `∀ (s : Int) (m r : Rat), ...` は型が合わず未証明に残るが、差分テストのケースは合格した。
ケースの値が整数で、表示が位置順の `⟨28, 0, 1⟩` であるため、入れ替えが見えなかったのである。
捕まえるには、`semi` に半整数を与えるような、型の違いが現れるケースが要る。
宣言の取り違えは、法則とケースの設計次第でしか捕まらない、という第1章の教訓がここでも成り立つ。

型付きスロットには、Factor 側の検査もある。
`boa` で構築する際、スロットの型に合わない値を渡すと、Factor が例外を投げる（実測）。
例えば `ratio` スロットに文字列を渡すと、`bad-slot-value` というエラーになる。
これは注釈を付け足すことの副作用である。
型注釈なしの実在の宣言では通っていた構築が、注釈を付けた途端に例外を投げるようになる場合がある。
検証のために注釈を付ける作業は、Factor プログラムの挙動変更を伴う。
Lean 側では、構成子のフィールドの型が同じ検査を静的に行う。
ただし、検査の強さは同じではない。
Factor の `rational` スロットは有理数だけを受け付けるが、Lean の `Rat` フィールドは有理数しか存在しない。
「有理数でない値が渡る」事態そのものが、模型の中では起こらない。
第1章の値域の留保——証明は模型の型の値すべてについてのもので、模型の外の値は範囲外——が、タプルでもそのまま成り立つ。

## 4.3 タプルについての法則

`tuple-demo` に宣言した法則は8件で、すべてタクティクを添えずに証明済みになった（§4.6）。
ただし、この8件がすべて自動で閉じたことを、タプルの法則一般が易しいことの証拠と読まないでほしい。
大半は定義を展開すれば両辺が一致する形であり、帰納法や場合分けを要する法則はこの章には含まれていない。
まず、構築してから読み取る法則である。

```lean
∀ (s : Int) (m r : Rat), pitchRatio (makePitch s m r) = r
```

`makePitch` で構築したタプルの `ratio` スロットを読み取ると、入れた値がそのまま返る。
定義を展開すれば両辺が同じ式になるので、自動証明が閉じる。
入れ子のタプルでも同じである。

```lean
∀ (e : NoteEvent), eventRatio e = Pitch.ratio (NoteEvent.pitch e)
```

移調の法則は、比が積になることを述べる。

```lean
∀ (p : Pitch) (i : Interval),
  pitchRatio (transposePitch p i) = Pitch.ratio p * Interval.ratio i
```

人間の手で段階的に証明すると、射影の扱いが見える。

```lean
theorem law_transpose_ratio :
    ∀ (p : Pitch) (i : Interval),
      pitchRatio (transposePitch p i) = Pitch.ratio p * Interval.ratio i := by
  intro p i
  rfl
```

`transposePitch p i` は構成子で作られた値であり、その `ratio` フィールドの射影は、構成子に入れた式そのものに計算で戻る。
だから `rfl` で閉じる。
公理は標準公理のみである（検証記録参照）。

中心になるのは、作り直しの法則である。

```lean
∀ (p : Pitch), rebuildPitch p = p
```

スロットをすべて読み取って作り直すと、元のタプルに戻る。
構造体についてのη変換と呼ばれる性質である。
段階的に証明する。

```lean
theorem law_rebuild : ∀ (p : Pitch), rebuildPitch p = p := by
  intro p
  cases p with
  | mk step semi ratio => rfl
```

`intro p` の時点のゴールは次の通りである。

```text
p : Pitch
⊢ rebuildPitch p = p
```

実は、この法則は `intro p` の直後に `rfl` だけでも閉じる（実測）。
構造体のη変換は Lean では定義的に成り立つからである。
それでも `cases` の形を示すのは、射影と構成子の関係を目で追うためである。
`cases p` は、`p` が構成子 `mk` で作られた値である場合に分ける。
構造体には構成子が1つしかないので、場合は1つだけである。

```text
case mk
step : Int
semi ratio : Rat
⊢ rebuildPitch { step := step, semi := semi, ratio := ratio } = { step := step, semi := semi, ratio := ratio }
```

`{ step := step, ... }` は、フィールド名を明示した構成子の表示である。
`⟨ step, semi, ratio ⟩` と同じものを指す。
この形では `rebuildPitch` の定義が展開でき、両辺が同じ構成子になるので `rfl` で閉じる。
公理には依存しない（検証記録参照）。
自動証明もこの法則を閉じた。
構造体のη変換は定義的に成り立つので、簡単化以前の問題である。

残りの法則は、既定値と述語と `Option` スロットについてのものである。

```lean
defaultPitch = ⟨0, 0, 0⟩
∀ (p : Pitch), pitchValue? p = true
∀ (d : Rat), Tone.pitch (restTone d) = none
∀ (r d : Rat), Tone.pitch (makeTone r d) = some r
```

`pitchValue?` の法則は、述語が定数 `true` に翻訳されたことの帰結である。
これは「述語が常に真である」という Factor についての主張ではない。
入力の型が `Pitch` と宣言された模型の中での話である。
配列を渡せば `f` が返ることは、§4.1 で実測した通りである。

法則の実質についても正直に述べておく。
この節の法則の多くは、定義の展開そのものである。
移調の法則が述べているのは `ratio` 成分が積になることだけで、`step` と `semi` の成分については何も主張していない。
さらに、模型には不変条件の問題がある。
`pitch` の3成分は冗長であり、本来は `step` と `semi` から `ratio` が決まるはずのものである。
しかし構造体は、互いに矛盾する3成分の組も値として許す。
例えば `step` が中央の C、`semi` が0、`ratio` が2であるような、意味の上ではあり得ない音高も構成できる。
法則はそのような値についても成り立つが、それは移調が音楽的に正しいことの証明ではない。
成分の整合性そのものを主張したければ、不変条件を法則の前提条件として書き添える必要があり、この章ではそれをしていない。

## 4.4 和型は無い：`Option` とタグ

Haskell の代数的データ型には、積型（レコード）と和型（選択肢）がある。
Factor のタプルは積型に対応する。
和型に直接対応する宣言は、Factor には無い。
「音符か休符か」は、実在の楽譜模型では別々のタプル `note-event` と `rest-event` で表され、出来事の列には両方が混ざって入る。
列の要素の型は宣言されず、受け取る側が述語で振り分ける。
これは Factor では普通の書き方だが、橋の模型では要素の型が1つに決まらなければならない。
述語による振り分けは、型の付いた模型には直接は写らない。

選択肢を模型化する道は2つある。
第一は、`Option` 型のスロットである。
第1章で、休符の音高が `f` であるため、旧い音符の模型に
型が付かなかったことを見た。
`tone` タプルは、その問題への答えの1つである。

```factor
TUPLE: tone pitch { duration rational } ;

:: make-tone ( ratio duration -- tone ) ratio duration tone boa ;
: rest-tone ( duration -- tone ) f swap tone boa ;
```

`pitch` スロットに注釈は無く、型宣言が `Option Rat` を与える。
`make-tone` は比をそのまま `boa` に渡し、橋は `some` で包む。
`rest-tone` は `f` を渡し、橋は `none` に写す。
`rest-tone` の `f swap` は、スタックの動きとして読む。
入力は長さ `duration` だけが積まれている。
`f` を積むと `duration f` になり、`swap` で `f duration` と入れ替えて、スロットの順序（`pitch`、`duration`）に合わせる。
翻訳結果は次の通りである（実際の出力）。

```lean
def makeTone (ratio : Rat) (duration : Rat) : Tone := ⟨ some ratio, duration ⟩

def restTone (duration : Rat) : Tone := ⟨ none, duration ⟩
```

`some` と `none` の振り分け規則は単純である。
`boa` の引数がリテラルの `f` であれば `none` になり、それ以外の値は内側の型に合わせてから `some` で包まれる。
ここには曖昧さがある。
Factor では `f` は「無いこと」と真偽値の偽を兼ねている。
`Option Bool` 型のスロットに `f` を渡した場合、それは `none` になり、「偽という値」は模型では表せない。
また、`Option Rat` 型の値をそのままスロットに渡すワードは、
初稿の時点では翻訳できなかった（実測）。
橋は値を内側の型 `Rat` に合わせようとして失敗し、分かりにくいエラーで止まっていた。
2026-12-24 の音高模型の移行で、`Option` 値の受け渡しは
橋の通常の経路になった。ただし `boa` の引数がリテラルの `f` か
内側の値かで `none` / `some` を決める振り分け規則自体は残る。
実行結果も対応する。

```factor
2 rest-tone .       ! => T{ tone { duration 2 } }
5/4 1 make-tone .   ! => T{ tone { pitch 1+1/4 } { duration 1 } }
```

法則は §4.3 で見た2件で、休符の `pitch` が `none` であること、音符の `pitch` が `some r` であることを述べる。
第1章の音符模型は2026-12-24 に実際にこの形へ変わり、
休符を含むフレーズにも型が付くようになった。
ただし、法則の形は変わった。
移調の法則は「`some r` は `some (r * ratio)` になり、`none` は `none` のまま」という場合分けを含む主張になる（第1章 §1.4）。
模型の選び方が、法則の述べ方と証明の手間を決める。

第二の道は、タグのスロットを持つタプルである。
`kind` スロットに文字列のタグを入れ、残りのスロットに場合ごとの値を入れる形である。
実在の `mark` タプルは `TUPLE: mark kind value placement ;` と宣言されており、この形に近い。
タグによる振り分けがどう翻訳されるか、実測した例を示す。

```factor
TUPLE: mark { kind string } { value rational } ;

:: rest-mark? ( m -- ? ) m kind>> "rest" = ;
:: mark-value ( m -- value ) m kind>> "rest" = [ 0 ] [ m value>> ] if ;
```

```lean
def restMark? (m : Mark) : Bool := decide ((Mark.kind m = (str "rest")))

def markValue (m : Mark) : Rat := (if (Mark.kind m = (str "rest")) then 0 else Mark.value m)
```

振り分けは、タグ文字列との等号比較に翻訳される。
タグと値の対応——「タグが休符なら音高スロットは無意味である」——は型には現れない。
法則の中で場合分けを書くことになり、タグの綴り間違いは型検査では捕まらない。
`Option` の方が、選択肢であることが型に現れる分だけ強い。

Lean 自身は、和型を帰納型として直接書ける。
次は橋の出力ではなく、人間が Lean で書いた模型である。

```lean
inductive Event where
  | note (pitch : Rat) (duration : Rat)
  | rest (duration : Rat)
deriving Repr, DecidableEq

def Event.duration : Event → Rat
  | .note _ d => d
  | .rest d => d

theorem Event.duration_rest (d : Rat) :
    (Event.rest d).duration = d := rfl
```

`inductive` は帰納型の宣言で、`note` と `rest` が構成子である。
構成子ごとに、持つ値が違う。
`Event.duration` は構成子で場合分けして定義され、休符の場合の法則は `rfl` で閉じる。
公理には依存しない（検証記録参照）。
橋が生成するのは構造体だけであり、この形の帰納型は生成しない（橋の HELP と照合し、翻訳出力でも確認した）。
帰納型の模型を使いたければ、前置きファイルに人間が書き、型宣言でその型名を参照する形になる。
どこまで接続できるかは実測した。
型宣言で `Event` と宣言した値をそのまま返すワードは翻訳でき、`Event` についての法則も証明できた。
しかし、帰納型の値を構築する手段は橋に無い。
`boa` はタプルの構成子専用であり、`Event.note` や `Event.rest` に対応する Factor 側の構築は存在しない。
スロットの読み取りも同様で、`duration>>` のようなアクセサはタプル宣言があって初めて存在する。
差分テストの表示も接続していない。
`Event.rest 2` を期待するケースは、Factor 側の `rest-event` タプルの表示 `⟨2, []⟩` と一致せず、不合格になった（実測）。
つまり帰納型は、法則を述べるための模型としては使えても、Factor の値との対応は宣言した側の主張のままであり、差分テストでは裏付けられない。
模型の自由度と、対応を保証する手間は、引き換えである。

混ざった列の問題は、模型ごとに分かれる。
フレーズ模型では、休符も音符も同じ `Note` であり、音高の
`Option Rat` が区別を持つので、混ざった列は `List Note` のまま
型が付く（2026-12-24 以降）。一方、`note-event` と `rest-event` が
混ざる楽譜模型の出来事の列には、要素の型が1つに決まらないため、
橋の型宣言では型が付かない。そちらは未解決のままである。
現実的な選択肢は3つある。
第一に、休符も含む1つのタプルに統一し、音高を `Option` スロットにする。
第二に、タグ付きタプルへ変換してから検証する。
第三に、検証対象の語彙を、混ざった列を扱わない部分に切り分ける。
いずれも模型の設計判断であり、橋が自動で決めることではない。

## 4.5 境界：セッター、継承、述語

対応範囲を正確に言っておく。
橋が翻訳するのは原則として不変なタプルであり、`boa` と `C:` による構築、スロットの読み取り、述語、`new` による既定値である。
セッターについては、2026-12-24 に制限付きの翻訳が入った。
以下、その制限と、残る範囲外を述べる（いずれも実測で確認した）。

セッター `>>slot` は、タプルのスロットを書き換えるワードである。

```factor
:: move-x ( p x -- p ) x p >>x p ;
```

セッター `>>x` の効果は `( value object -- )` で、値と対象のタプルを受け取り、何も残さない。
だから `move-x` は、書き換えた後に `p` を積み直して返している。
返されるのは複製ではなく、書き換えられた同じオブジェクトである。
入力 `p` は呼び出し側と共有されているかもしれないので、
この形は今も翻訳されず、名前と理由を挙げて報告される。
理由は意味論にある。
セッターは同じオブジェクトを変更するので、別名を持つ値も一緒に変わる。

```factor
28 0 1 pitch boa dup 2 >>ratio drop .
! => T{ pitch { step 28 } { ratio 2 } }
```

スタックの動きを追う。
`28 0 1 pitch boa` でタプルが1つ積まれ、`dup` で参照が複製されて同じタプルへの参照が2つになる。
`2` を積んで `>>ratio` を適用すると、頂上の参照が指す実体の `ratio` が2に書き換わり、値と参照は消費される。
残ったもう1つの参照を `drop` で捨て、最後の `.` が表示するのは、書き換えられた実体そのものである。
`dup` で複製したはずの値の `ratio` も2になっているのはこのためである。
複製されたのは参照であり、実体は1つである。
関数型の更新（`transpose-pitch` のように作り直す形）では、この別名の効果は再現できない。
だから橋は、共有されうる値へのセッターを黙って関数型更新に
読み替えず、報告して止まる。

制限付き翻訳が許すのは、書き換え先がそのワードの中で
新しく作られた値である場合だけである。`clone` した列への
`set-nth`、`clone` したタプルや `new` で作ったタプルへの
セッターがそれに当たる。呼び出し側の別名が存在しないので、
関数型更新と観測上一致する。ワードの中の別名
（`dup` したスタック上の参照、束縛したローカル変数、
条件分岐の内側、容器に入れた要素）は、橋が版管理して
すべて更新後の値へ書き換える。デモ語彙
`factor.lean.demo-mutation` では、この形の法則10件が
証明済み、ケース10件が合格する（実測）。
逆に、入力への書き込み（`factor.lean.demo-unsupported` の
`poke`）は `unsupported: { "set-nth" }` と名前を挙げて報告される。
計算結果の中へ逃げた値のように、別名の追跡ができない形も
理由を述べて拒否される。範囲外の `set-nth` は Factor では
例外だが、模型の `List.set` は全域であり、そのずれは
第5章の部分性と同じ約束として残る。
回避策は、検証したいワードを `clone` してから書くか、
作り直しの形で書くことである。所有権の制限は、
「誰の値か」という設計の問いを宣言の側へ押し戻す。

継承も範囲外である。

```factor
TUPLE: shape { name string } ;
TUPLE: circle < shape { radius rational } ;
```

```text
unsupported tuple inheritance: TUPLE: circle < shape (Stage 7c translates only standalone tuples; inheritance is reported, not modelled)
```

実在の楽譜模型にも継承はある。
`ensemble-group` は `staff-group` を継承している。
継承が絡むと、述語の包含関係や、クラス階層への汎用ディスパッチが付いてくる。
橋はそこには踏み込まず、報告する。
回避策は、継承を使わない形に書き換えるか、検証対象の語彙から継承するタプルを分けることである。

浮動小数点のスロットも範囲外である。

```text
unsupported tuple slot type: reading.value annotated float (floats have no exact Lean model in the bridge)
```

橋の数値模型は正確な有理数であり、浮動小数点の丸めは模型化されていない。
第1章の `>float` の注意と同じ境界である。

述語の意味論のずれも、境界として明記しておく。
Factor の述語 `pitch?` は実行時の検査で、どんな値にも適用でき、タプルでなければ `f` を返す。
Lean の構造体では、値が `Pitch` 型であることは静的に決まっており、検査そのものが存在しない。
橋は、入力の型がタプルと宣言されている場合に述語を `true` に、違う型と宣言されている場合に `false` に畳む。
`Option Pitch` 型の入力に対しては、`Option.isSome` になる。
実測した宣言と翻訳を示す。

```factor
TUPLE: pitch { step integer } { ratio rational } ;
LEAN-TYPES: { { "xs" "List Rat" } { "mp" "Option Pitch" } { "?" "Bool" } } ;
: list-pitch? ( xs -- ? ) pitch? ;
: maybe-pitch? ( mp -- ? ) pitch? ;
```

```lean
def listPitch? (xs : List Rat) : Bool := false

def maybePitch? (mp : Option Pitch) : Bool := Option.isSome mp
```
つまり述語の翻訳は、型宣言を信じた上での畳み込みである。
型宣言が間違っていれば、述語の法則も間違った模型についてのものになる。
第1章の ratio と dur の取り違えと同じ構造である。

等号についても一言添える。
構造体の `deriving DecidableEq, BEq` により、Lean 側ではタプル同士の等号判定が使える。
Factor 側では、等号ワード `=` はスロットの値による比較であり、別々に構築した等しいタプル同士でも `t` になる。
同一性を見る `eq?` は、同じオブジェクトの場合にだけ `t` になる（いずれも実測）。
Lean の構造体の等号は値の等号であり、対応するのは `=` の方である。
`eq?` の同一性は模型には現れない。
差分テストでは、タプルの値はスロット順の `⟨v1, v2⟩` という表示形で比較される。
入れ子のタプルも同様である。
表示形の比較である以上、表示に現れない区別は差分テストでは捕まらない。
例えば、文字列スロットの中の非スカラーのコードポイントは、第2章で見た通り表示の往復で失われる。
等号の模型と表示の模型は、どちらも近似であることを忘れないでほしい。

生成される構造体には、2026-12-24 から `Inhabited` インスタンスが付く。
全フィールドに型の既定値がある場合に、その既定値で
`instance : Inhabited T := ⟨...⟩` が生成される。
タプルの列に対する `first` の翻訳 `List.head!` は、
これで Lean 側の型検査を通るようになった（実測）。
初稿の時点ではインスタンスが無く、ケースを付けると
「Lean の出力が無い」という形で不合格になっていた。
ただし既定値は型の既定値であり、Factor の `new` が使う
スロット初期値（`initial:`）は反映されない。このずれは
文書化された約束として残る。関数型や引用型のフィールド、
橋が知らない型のフィールドを持つ構造体にはインスタンスが
付かず、そちらの `head!` は今も型検査で名前を挙げて落ちる。
空列に対する `first` は Factor でも例外であり、
部分性の問題として第5章で扱う。

再帰的なタプルについては、形によって分かれる。
スロットが自分自身の型である直接の自己参照は、報告されて止まる（実測）。
Factor 側でも、型注釈に自分自身を書く宣言は読み込みに失敗した。
一方、`List Node` のような列を経由する自己参照は翻訳できる。

```factor
TUPLE: node { value rational } { children array } ;
LEAN-TYPES: { { "value" "Rat" } { "n" "Node" } { "node.children" "List Node" } { "children" "List Node" } { "node" "Node" } } ;
```

```lean
structure Node where
  value : Rat
  children : List Node
deriving Repr, BEq
```

自己参照する構造体では `DecidableEq` が自動生成できないため、`deriving` は `Repr, BEq` だけになる（実測）。
等号判定の法則は、その分だけ述べにくくなる。

## 4.6 読者が回す

`tuple-demo` 語彙の全体は次の通りである。
リポジトリ直下に `tuple-demo/tuple-demo.factor` として置く。
`USING:` の各語彙の役割は次の通りである。
`accessors` は `slot>>` の読み取り、`arrays` は配列リテラル、`factor.lean.decl` は `LEAN-TYPES:` などの宣言ワード、`kernel` は `boa`、`new`、`f`、`swap`、`drop` などの基本ワード、`locals` は `::`、`math` は算術、`sequences` は列の操作、`strings` は文字列である。
述語 `pitch?` は `tuple-demo` 自身に生成されるワードであり、外部の語彙から来るのではない。
`boa` と `new` は `kernel` のワードである（実測）。

```factor
USING: accessors arrays factor.lean.decl kernel locals math
    sequences strings ;
IN: tuple-demo

TUPLE: pitch { step integer } { semi rational } { ratio rational } ;
TUPLE: interval { dstep integer } { dsemi rational } { ratio rational } ;
TUPLE: note-event { pitch pitch } { duration rational } { marks array } ;
TUPLE: tone pitch { duration rational } ;

LEAN-TYPES: { { "step" "Int" } { "semi" "Rat" } { "ratio" "Rat" }
              { "dstep" "Int" } { "dsemi" "Rat" }
              { "pitch" "Pitch" } { "p" "Pitch" } { "i" "Interval" }
              { "event" "NoteEvent" } { "duration" "Rat" }
              { "marks" "List String" }
              { "note-event.marks" "List String" }
              { "tone.pitch" "Option Rat" }
              { "tone" "Tone" } { "?" "Bool" } } ;

: make-pitch ( step semi ratio -- pitch ) pitch boa ;
: pitch-ratio ( pitch -- ratio ) ratio>> ;
: default-pitch ( -- pitch ) pitch new ;

:: transpose-pitch ( p i -- pitch' )
    p step>> i dstep>> +
    p semi>> i dsemi>> +
    p ratio>> i ratio>> *
    pitch boa ;

:: rebuild-pitch ( p -- pitch' )
    p step>> p semi>> p ratio>> pitch boa ;

: pitch-value? ( pitch -- ? ) pitch? ;

:: event-ratio ( event -- ratio ) event pitch>> ratio>> ;

:: make-tone ( ratio duration -- tone ) ratio duration tone boa ;
: rest-tone ( duration -- tone ) f swap tone boa ;

LAWS: {
  H{ { "name" "law_makePitch_ratio" }
     { "statement" "∀ (s : Int) (m r : Rat), pitchRatio (makePitch s m r) = r" } }
  H{ { "name" "law_rebuild" }
     { "statement" "∀ (p : Pitch), rebuildPitch p = p" } }
  H{ { "name" "law_transpose_ratio" }
     { "statement" "∀ (p : Pitch) (i : Interval), pitchRatio (transposePitch p i) = Pitch.ratio p * Interval.ratio i" } }
  H{ { "name" "law_defaultPitch" }
     { "statement" "defaultPitch = ⟨0, 0, 0⟩" } }
  H{ { "name" "law_pitchValue" }
     { "statement" "∀ (p : Pitch), pitchValue? p = true" } }
  H{ { "name" "law_eventRatio" }
     { "statement" "∀ (e : NoteEvent), eventRatio e = Pitch.ratio (NoteEvent.pitch e)" } }
  H{ { "name" "law_restTone" }
     { "statement" "∀ (d : Rat), Tone.pitch (restTone d) = none" } }
  H{ { "name" "law_makeTone" }
     { "statement" "∀ (r d : Rat), Tone.pitch (makeTone r d) = some r" } }
} ;

CASES: {
  H{ { "name" "makePitch-case" }
     { "lean" "makePitch 28 0 1" }
     { "factor" [ 28 0 1 make-pitch ] } }
  H{ { "name" "transposePitch-case" }
     { "lean" "transposePitch ⟨28, 0, 1⟩ ⟨4, 7, 3/2⟩" }
     { "factor" [ 28 0 1 pitch boa 4 7 3/2 interval boa transpose-pitch ] } }
  H{ { "name" "defaultPitch-case" }
     { "lean" "defaultPitch" }
     { "factor" [ default-pitch ] } }
  H{ { "name" "eventRatio-case" }
     { "lean" "eventRatio ⟨⟨32, 7, 3/2⟩, 1, [str \"staccato\"]⟩" }
     { "factor" [ 32 7 3/2 pitch boa 1 { "staccato" } note-event boa event-ratio ] } }
  H{ { "name" "restTone-case" }
     { "lean" "restTone 2" }
     { "factor" [ 2 rest-tone ] } }
  H{ { "name" "makeTone-case" }
     { "lean" "makeTone (5/4) 1" }
     { "factor" [ 5/4 1 make-tone ] } }
} ;
```

ケース宣言の中のタプルの対応も確認しておく。
`transposePitch-case` の Factor 側は `boa` で2つのタプルを作って移調し、Lean 側は構成子の `⟨28, 0, 1⟩` と `⟨4, 7, 3/2⟩` を渡す。
`eventRatio-case` の Lean 側 `⟨⟨32, 7, 3/2⟩, 1, [str "staccato"]⟩` は、入れ子の構成子である。
文字列の印は、前置きの `str` でコードポイントの列に変換して書く。

検証はファイル実行の形である。
リポジトリ直下をカレントディレクトリとして、次の内容のファイルを実行する（Lean が PATH 上にあること）。

```factor
USING: factor.lean prettyprint assocs kernel io ;
"tuple-demo" verify-factor-vocab
dup "proved" of .
dup "unproved" of .
dup "passed" of .
dup "failed" of .
dup "unsupported" of .
dup "errors" of .
"dependencies" of .
```

```sh
factor -roots=$PWD run-tuple-demo.factor
```

報告の要点は次の通りである（実際の出力）。

```text
proved:
{ "law_makePitch_ratio" "law_rebuild" "law_transpose_ratio"
  "law_defaultPitch" "law_pitchValue" "law_eventRatio"
  "law_restTone" "law_makeTone" }
unproved: { }
passed:
{ "makePitch-case" "transposePitch-case" "defaultPitch-case"
  "eventRatio-case" "restTone-case" "makeTone-case" }
failed: { }
unsupported: { }
errors: { }
dependencies: { }
```

法則8件はすべて証明済みで、タクティクを添えたものは無い。
差分テストは6件すべて合格している。
依存する語彙は無いので、`dependencies` は空である。
`errors` 欄は、翻訳の失敗や競合の報告が入る場所である。
この章で `errors` を表示するのは、§4.2 と §4.5 で見た競合・範囲外の報告が、まさにこの欄に出るものだからである。
`unsupported` 欄には、翻訳できなかったワードの名前が入る。
両方とも空であることが、この語彙が境界の内側にあることの確認になる。

## 4.7 この先

タプルは構造体になり、構築・読み取り・既定値・述語がそれぞれ構成子・射影・機械的な既定値・型による畳み込みに対応した。
スロットの型は注釈と型宣言の2つの出所から決まり、食い違いは報告される。
和型は Factor に無く、選択肢は `Option` スロットかタグ付きタプルで模型化する。
帰納型の模型は人間が前置きに書くもので、橋は生成しない。
境界は、共有されうる値への破壊的変更、継承、浮動小数点のスロット、そして述語の実行時検査と静的な型のずれである。

続く章では、まず部分性を扱う。
例外を投げ得るワード——空列の `first`、範囲外の `nth`、ゼロ除算、型付きスロットへの不正な値——が、Lean 側で既定値や `Option` に写る際のずれを見る。
「全域な部分集合」の境界をどこに引き、法則の主張に前提条件をどう書くかが主題である。
最後に、AI との協働を扱う。
`V:` / `V::` による定義時検証を実例に、証明を後付けの儀式ではなく定義時の習慣にする運用と、その限界——宣言の正しさは誰も保証しないこと——をまとめる。
