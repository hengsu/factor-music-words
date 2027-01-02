# 第3部 使い方

この部のコード例は、すべて実際に実行して確かめたものです。
先頭の `USING:` は例ごとに必要な分だけ書きます。

## 3.1 最小の例

```factor
USING: arrays io kernel make music.notation
       music.notation.pitches music.notation.lilypond ;
IN: my-piece

[ c4 q , d4 , e4 e , f4 , ] cmn >lilypond print
! => c'4 d'4 e'8 f'8
```

読み方はこうです。引用 `[ ... ]` の中で音を並べ、`,` で
一つずつ集め、`cmn` で声部に正規化します。`c4 q` は
「中央ハ、四分音符」。次の `d4` には音価がありませんが、
直前の四分音符を継承します。`e4 e` で八分音符に変わり、
`f4` も八分音符です。これが**音価継承**です。

## 3.2 音高語と音価継承

音高語は LilyPond のオランダ式表記＋オクターブ番号です。

- 自然音：`c4` `d4` … `b4`（中央ハが c4）
- シャープ：`cis4` `fis4`、ダブルシャープ `cisis4`
- フラット：`ees4`（E♭）、`bes3`（B♭）、ダブルフラット `eeses4`
- オクターブ0〜8、変化記号 −2〜+2 の全315語

音価の語は `w`（全）`h`（二分）`q`（四分）`e`（八分）`s`（十六分）
で、付点は `q.` の形です。任意の有理数音価は `dur` で書けます。

音価継承の規則は次のとおりです。

- 明示がなければ直前の音価を継承する。最初は四分音符。
- 付点もそのまま継承される。
- 入れ子の範囲は入口の音価を継承し、中の変更は外へ漏れない。
- 小節線ではリセットされない。休符も同じ規則。

修飾の順序は自由です。`c4 q mf` でも `c4 mf q` でも同じです。
音高語は音高を返し、修飾語がそれを音符に昇格させます。

四分音は別語彙 `music.notation.microtonal` にあります
（`cih4` など252語）。比は 35/34 の近似で、誤差は文書化
されています。

## 3.3 和音・休符・小節・声部とスコア

まず収集の3語の違いです。

| 語 | 入力 | 出力 | 使いどころ |
|---|---|---|---|
| `cmn-raw` | 引用 | 生の項目列 | 和音の中身・連符の内側 |
| `cmn` | 引用 | 正規化済みイベント列 | 単旋律の断片 |
| `voice` | 引用 | 声部 | スコアに載せる単位 |

`cmn` は Common Music Notation の略です。正規化とは、
裸の音高を音符にし、音価のないイベントに直前の音価を
継承させることです。和音の中身は音価を外側で付けるので、
内側は `cmn-raw` で生のまま集めます。

和音は、音高の集まりを `cmn-raw chord` で束ねます。

```factor
! USING: は3.1節と同じ
[ [ c4 , e4 , g4 , ] cmn-raw chord q , r e , c5 q. , ] cmn
>lilypond print
! => <c' e' g'>4 r8 c''4.
```

`r` が休符です（`rest` はクラス名と衝突するので短い名前です）。

声部とスコアは次の形で組み立てます。

```factor
USING: arrays io kernel make music.notation
       music.notation.pitches music.notation.lilypond
       music.notation.sounding ;

: melody ( -- voice )
    [ c4 q mf slur-start , e4 , g4 , e4 slur-end , barline ,
      [ f4 e , e4 e , d4 e , ] cmn-raw triplet ,
      d4 q tie , d4 e , c4 q. , ] voice ;

: bass ( -- voice )
    [ c3 h , g2 , barline , f2 h , c3 , ] voice ;

melody bass 2array treble-staff 1array <score> >lilypond print
```

階層は、スコア ＞ 譜表（グループ）＞ 声部 ＞ 小節 ＞ イベント
です。組み立ての文法は「声部の配列 → 譜表 → 譜表の配列 →
`<score>`」です。上の例は `melody bass 2array`（声部2つの配列）
を `treble-staff`（一つの譜表）に載せ、`1array`（譜表1つの配列）
にして `<score>` に渡しています。つまり一つの譜表上の二声部です。
大譜表にしたいときは、ト音とヘ音の譜表を分けて
`brace-group` で束ねます（`examples/` のピアノ曲参照）。`barline ,` で小節を区切ります。弱起（アウフタクト）は
最初の不完全小節＋スコアの `partial` 宣言で表します。

譜表の語には `treble-staff` `bass-staff` のほか、大譜表や
合唱・弦楽のグループ（`choir-group` `bracket-group`
`brace-group`）があります。移調楽器は
`b-flat-transposition transposing` のように宣言し、
書かれた音高で保持して、鳴らす側で実音に直します。

調号・拍子・題名はスコアに刻みます。主音と調（mode）から
調号表示が決まります。

```factor
: piece ( -- score )
    [ g4 q , a4 , b4 , c5 , barline , d5 h , b4 h , ] voice
    1array treble-staff 1array <score>
    g4 >>tonic "major" >>mode { 4 4 } >>time
    "My Piece" score-title ;

piece >lilypond print
! => \header { title = "My Piece" }
!    \new Staff { \clef treble \key g \major \time 4/4 { ... } }
```

`>>tonic` などは、スコアを受け取って刻んで返す語です。
弱起は `1/4 pickup` の形、曲の途中の調号変更は小節境界で
`a3 "major" key-change ,`、拍子変更は `3 4 time-change ,` です。
テンポは音符への修飾 `1/4 72 metronome ,` で書きます。

## 3.4 修飾（強弱・スラー・タイ・連符）

よく使う修飾です。

- 強弱：`pp` `piano` `mp` `mf` `forte` `ff`
  （`f` と `p` は汎用語と衝突するので長い名前です）
- スラー：`slur-start` … `slur-end`
- タイ：`tie`（同音高の次の音とつなぐ）
- アーティキュレーション：`staccato` `accent` `fermata` など
- 連符：`[ ... ] cmn-raw triplet`（入れ子も可）
- 装飾音：`grace`、歌詞：`"a-" lyric`

区間記号（スラー・ヘアピン・オッタヴァ・ペダル・連桁）は
開始と終了の対で書きます。対が閉じていないと検証で
エラーになります（3.8節）。

反復は `repeat-twice`、`repeat-endings`、ジャンプ記号は
`segno` `coda` `dc-al-fine` などです。鳴らす側では
展開されます。

## 3.5 調律の選び方と切り替え

既定は主音C・triadicです。切り替えは文脈の差し替えです。

```factor
USING: io kernel music.notation.pitches music.notation.tuning
       prettyprint ;

septimal-tuning [ bes4 ratio>> . ] with-tuning   ! => 1+3/4（7/4）
fifth-chain-tuning [ d4 ratio>> . ] with-tuning  ! => 1+1/8（9/8）
d4 ratio>> .                                     ! => 1+1/9（10/9、既定triadic）
```

主音の切り替えは `with-tonic` です。スコア側には
`c4 >>tonic`、`"major" >>mode`、`"septimal" >>tuning-name`
のように刻みます。曲の途中の転調は、文脈を切り替える
区間として書きます（`music.notation.modulation`）。

選び方の目安です。

- 三和音の響きを優先するなら triadic。
- 属七を 4:5:6:7 で閉じたいなら septimal。
- 五度圏の旋律感なら fifth-chain。
- 古楽の響きの近似なら meantone。
- 12平均律で書かれた曲をそのまま演奏するなら equal。

どれが正しいかではなく、コンマをどこに置くかの選択です。
同じ曲を表ごとに実行し直して比べるのが、このシステムの
使い方の一つです（`TUNING-ANALYSIS.md` に実測があります）。

## 3.6 射影を出す

```factor
USING: arrays io kernel make music.notation
       music.notation.pitches music.notation.lilypond
       music.notation.abc music.notation.musicxml
       music.notation.emit prettyprint sequences ;

: piece ( -- score )
    [ c4 q , e4 , g4 , c5 , ] voice
    1array treble-staff 1array <score> ;

piece >lilypond print     ! 組版用テキスト
piece >abc print          ! ABC記譜
piece >musicxml length .  ! MusicXML（文字列の長さ）
piece score>factor-program print  ! Factorプログラムへ再生成
```

MIDIは別語彙です。ピッチベンドで正確な比を実現し、
強弱・ヘアピン・スタッカート・フェルマータ・ペダル・
装飾音の実現まで含む演奏層が既定で付きます。

```factor
USING: arrays kernel music.notation music.notation.pitches
       music.notation.midi prettyprint ;

[ c4 q , e4 , g4 , c5 , ] voice 1array treble-staff 1array <score>
120 score>midi-bytes length .   ! テンポ120のMIDIバイト列
```

発音イベントだけが欲しいときは `>sounding` です。
`{ 開始拍 比 長さ }` の列で、タイは合併され、連符は
換算され、反復は展開されます。

ファイルへの保存は通常のFactorの入出力です。

```factor
USING: io.encodings.binary io.encodings.utf8 io.files ;
piece >lilypond "piece.ly" utf8 set-file-contents
piece 96 score>midi-bytes "piece.mid" binary set-file-contents
```

`>lilypond` の出力は、スコアに対しては `\header` と
`\new Staff` を含む組版可能な断片、声部やイベント列に
対しては音符列だけの断片です。MusicXMLも同様に
文字列を保存します。

パート抽出（`music.notation.parts`）で、総譜から各パートの
楽譜を取り出せます。長い休符へのキュー音符の差し込みも
あります。

## 3.7 打楽器

打楽器は音高とは別の型です。楽器名の語と、LilyPond
ドラムモード互換の短縮語の両方があります。

```factor
USING: arrays io kernel make music.notation
       music.notation.percussion music.notation.lilypond ;

[ kick q , snare , hihat-closed e , hihat-closed , ] cmn
>lilypond print
! => <bd>4 <sn>4 <hh>8 <hh>8
```

楽器表はドラムキット＋管弦楽打楽器で56件です。同時打ちは
和音の形で書きます。ロール・フラム・ドラッグは修飾です
（`drum-roll` `flam` `drag`。`roll` はカーネル語と衝突します）。
ティンパニは通常の音高語＋`timpani` 修飾で、実音表記です。

射影では、LilyPondは DrumStaff＋`\drummode`、MusicXMLは
unpitched、MIDIは10ch（GMドラムマップ）になります。
ABCでは音が失われます（対応表に記録済み）。
有音高と打楽器を同じ譜表に混ぜると組版が崩れるので、
譜表を分けてください。

## 3.8 検証と和声チェック

書いたらまず検証します。

```factor
USING: arrays io kernel make music.notation
       music.notation.pitches music.notation.model
       music.notation.harmony prettyprint sequences ;

: satb ( -- score )
    [ g4 h , a4 h , ] voice 1array treble-staff
    [ e4 h , f4 h , ] voice 1array treble-staff
    [ c4 h , d4 h , ] voice 1array bass-staff
    [ c3 h , d3 h , ] voice 1array bass-staff
    4array choir-group 1array <score> c4 >>tonic ;

satb validate-score length .        ! => 0（構造は正しい）
satb harmony-check [ kind>> ] map . ! => 平行五度2件・平行八度1件
satb harmony-check harmony-verdict print
! => harmony check: 3 error(s), 0 warning(s), 0 info
```

`validate-score` は構造の点検（区間の対、小節の拍数、
タイ先の音高など）で、指摘の列を返します。
`harmony-check` は書法の点検（平行・直接の完全音程、
声部交差、導音と七度の解決、純正律のコンマ配置）です。
定石は様式依存なので、指摘は「誤り」の宣告ではなく
点検の入口です。逆向きの生成は3.10節です。

## 3.9 作曲支援

生成系はすべて「骨格や動機を渡すと候補が返る」形です。

**動機展開**（`music.notation.develop`）：

```factor
! USING: music.notation.develop を追加。{ } はオプション（空=既定）、3 は上位3候補
[ c4 q , d4 e , e4 e , g4 q , ] voice { } 3 develop-top length .
! => 3（上位3候補。移調・反転・逆行・拡大など26手口から）
```

**伴奏**（`music.notation.accompaniment`）：和声骨格から
テクスチャを生成します。1声部版と両手版があります。

```factor
USING: arrays io kernel make music.notation
       music.notation.pitches music.notation.accompaniment
       music.notation.lilypond music.notation.tuning ;

: skeleton ( -- seq )
    [ f2 major-chord 3 chord-beats ,
      bes2 major-chord 3 chord-beats ,
      d3 minor-chord 3 chord-beats ,
      c3 dominant7-chord 3 chord-beats , ] progression ;

f4 [ septimal-tuning [
    skeleton "oom-pah" <accompaniment-options> { 3 4 }
    accompaniment-meter accompaniment-grand-staff
    f4 >>tonic >lilypond print
] with-tuning ] with-tonic
```

両手テクスチャは oom-pah / alberti / arpeggio /
block-chords / walking / stride の6種です。生成物が
和声チェックを通る保証はありません。候補を並べて
点検する、が前提です。

**ローマ数字**（`music.notation.roman`）：進行文字列から
骨格を作る入力と、楽譜からローマ数字を読み取る分析の
両方向があります。

```factor
! USING: music.notation.roman を追加。引数は 進行 主音 調
"I V7 vi IV" c4 "major" roman>skeleton length .   ! => 4
```

**形式**（`music.notation.form-plan`）：二部・三部・ロンド・
ソナタなどの骨格（区間・小節配分・調関係・終止）を作り、
伴奏生成へつなげます。

**OMT2拡張**：Open Music Theory の概念を取り込んだ
分析・変換群です。非和声音の分類（`.nonchord`）、
増六（`.harmony`内）、ガラント・スキーマ（`.schema`）、
ハイパーメーター（`.form-plan`内）、重複・傾向音、
拍節的不協和（`.metrical`）、リハーモナイズ
（`.reharmonize`）、声部の受け渡し（`.orchestrate`）、
比分布ベクトル（`.ratio-distribution`）。
各デモが `examples/` にあります。

## 3.10 制約と論理による生成・点検（CLP）

3.8節の和声チェックは「書いた楽譜を点検する」方向でした。
その逆向き、和音進行から声部進行を生成するのが
`music.clp-voice` です。土台は有限領域制約ソルバ
`factor.clp` で、論理プログラミングの試作
`factor.logic-demo` も対照として置いてあります。

**声部進行生成**（`music.clp-voice`）：

```factor
USING: music.clp-voice ;
vl-demo.
! => E5 F5 E5 F5 D5 E5 / C5 B4 C5 C5 B4 C5 /
!    G4 G4 G4 A4 G4 G4 / C3 G2 C3 F3 G3 C4
!    total movement 38 semitones（I V7 I IV V I、ハ長調）
```

`voice-leading ( progression tendencies no-double -- result/f )`
が本体です。声部はソプラノ・アルト・テノール・バスの
4声部固定で、音域も固定です。和音は `{ pcs root-pc }` または
`{ pcs root-pc bass }`（構成音は根音・三度・五度・七度の順、
音級は `{ step semi }` で、step は C=0 の音名番号、semi は
C=0 の半音番号をそれぞれ7・12で割った余り）、傾向音は
`{ 遷移番号 音級 step差 semi差 }` の列（その和音でその音級を
鳴らす声部は次でこの差分だけ動く）、重複禁止は音級の列で
渡します。解けなければ `f` が返ります。結果のスロットは
`voices>>` `cost>>` `nodes>>` `findings>>` で読めます。
デモの入力は `vl-demo-progression` が返し、そのまま
`vl-demo-progression voice-leading` と呼べます。自分の進行は
同じ形で書きます。上のデモでは所見は純正律のコンマ配置の
info のみです。

硬い規則は、音域、バス音の指定、根音・三度・七度の必須
（五度省略は基本形のみ、転回形は完全形）、第1転回で
バスを重複しない・第2転回の三和音でバスを重複する、
重複禁止、声部交差・重なり禁止、上声部の間隔は八度以内、
平行五度・八度禁止（綴り考慮）、外声部の跳躍による直接
完全音程禁止、傾向音解決です。

ここで「最適」は、与えた規則と目的（総移動量）のもとでの
厳密な最適です。規則と重みを選ぶのは使い手で、生成物は
点検つきの候補として受け取ってください（1.1節の原則どおり）。
生成声部は `vl-score` で楽譜モデルにできますが、主音は
ハ長調固定です（和声チェック用）。射影へ回す前に
主音を設定し直してください。

**転回と非和声音**：バス音は指数（0根音〜3七度）、
数字付き低音（`"6"` `"64"` `"65"` `"43"` `"42"`）、
`f`（ソルバ選択）で指定できます。

```factor
vl-inversion-demo.   ! I V6 I IV I64 V I、移動量33
vl-nct-demo.         ! 掛留音＋経過音つき、移動量43
```

`voice-leading/nct ( progression tendencies no-double ncts -- result/f )`
は非和声音を1遷移に1つまで入れます。指定は
`{ 種類 遷移番号 声部番号 }` の列です。
経過音・刺繍音・逸音は前の和音の後半で、掛留音・遅延音・
倚音は次の和音の頭で鳴ってその中で解決します（後者は
上声部のみ）。種類・遷移・声部の各要素に `f` を置くと
ソルバが選びます（ここでの `f` は「無効」ではなく
「ソルバ選択」の意味です。バス指定の `f` も同じです）。
非和声音の音高自体は常にソルバが決めます。入れるかどうか
自体は指定側の判断です。装飾の出入りにも平行・直接完全音程の
規則がかかります。所見は隠さずそのまま返ります。装飾の
断面を和音として読む検査側の解釈で所見が出ることが
あります。

**ソフト制約**：`voice-leading/soft
( progression tendencies no-double softs -- result/f )` は、
跳躍への罰則、共通音保持への報酬、外声部の反行への報酬を
目的関数に入れます。指定は `{ "leap" 重み 閾値 }`
`{ "common-tone" 重み }` `{ "contrary" 重み }` の列で、
重みは半音1つ分の移動量を1とする単位です（報酬は
負の罰則として引かれます）。結果の `cost>>` が目的関数、
`movement>>` と `penalty>>` が内訳です。硬い規則は硬いままです。デモ進行では、反行
報酬5で移動量38→42（全遷移が反行）、2半音超の跳躍への
罰則10で移動量46（跳躍が消える）となります。

```factor
vl-soft-demo.        ! 硬い最適とソフト制約の比較
```

**解けないときは**：`voice-leading/explain`
（引数は `voice-leading` と同じ）が、競合する
制約の部分集合最小の核を日本語で説明します。核のどれか
1件を外せば解けますが、最小件数の保証はありません。
核が空のときは、音域・バス音・構成音の範囲自体の矛盾です。

```factor
vl-unsat-demo.       ! 解けない指定3例の説明
```

**編成割り当て**（`music.clp-orchestra`）：声部進行生成の
編成版です。和音進行（形式は声部進行と同じ）と、高音から
低音への楽器編成を渡すと、各楽器へ構成音を割り当てます。

```factor
USING: music.clp-orchestra ;
orch-demo.
! => flute: G5 G5 G5 A5 / violin-1: E5 F5 E5 F5 /
!    clarinet: G4 G4 G4 F4 (written: A4 A4 A4 G4) /
!    violin-2: C4 B3 C4 C4 / viola: G3 G3 G3 F3 /
!    cello: C3 G2 C3 F3
!    movement 26、soft penalty -12、objective 14
!    （I V7 I IV、フルート＋B♭クラリネット＋弦楽四重奏）
```

`orchestrate ( progression ensemble options -- result/f )`
が本体です。楽器は音域表の名前（`"flute"` `"clarinet"`
`"horn"` `"violin"` 等。実用音域は実音で、クラリネット・
トランペットはB♭、ホルンはF、コントラバスは八度移調）
か、`{ 名前 下限 上限 [移調 [快適音域]] }` の指定
（上下限は実音の半音番号、C4=0。移調は記譜音−実音の
`{ step差 semi差 }`）で書きます。同名の重複は可です。
結果は `parts>>`（実音）`written>>`（記譜音）`cost>>`
`movement>>` `penalty>>` `findings>>` で読めます。

硬い規則は、音域内の構成音、最低楽器のバス音、根音・
三度・七度の充足（五度は省略可）、重複禁止、音級ごとの
人数上限（バランス、任意）、隣接楽器の交差禁止
（同音重複は可、切ることもできます）、傾向音解決です。
ソフト制約は、根音重複への報酬、三度重複・快適音域外・
八度超の隣接間隔への罰則で、重みは半音移動量の単位、
既定は3/5/2/2です。解けないときは
`orchestrate/explain` が競合する制約を説明します
（`orch-unsat-demo.`）。和声チェックの所見は隠さず返り、
デモでは重複声部間の平行八度が1件出ます。四声部の
慣習で読む検査側の所見として判断してください。

限界は探索の重さです。下界は楽器ごとの最安の旋律線で、
構成音の充足の結び付きを見ないため、音域が広い・進行が
長いと急に重くなります（デモ編成で6和音にすると
数万ノード）。各パートの音域は役割の幅に絞ってください。

**土台**（`factor.clp`）：CLP(FD) の核の試作です。
制約は値配列への述語引用で、伝播は一般化アーク整合、
ラベリングは first-fail、最適化は呼び出し側の下界による
分枝限定です。`reify` で真理値変数と制約を同値に結び
（ソフト制約の部品）、`exactly-k` 等の数え上げ、
`clp-explain` の失敗説明があります。問題を作る語は
問題を書き換えて返すので、問題は分岐の起点になる
不変の値ではありません。広い制約・大きい領域では
支持探索が組合せ列挙になり高くつきます。詳細は
HELP と ARTICLE が正本です。

**対照：論理プログラミングの試作**（`factor.logic-demo`）：
Factor 本体の `extra/logic`（単一化・バックトラッキング）
を、平行五度・八度の検出と語彙依存の推移閉包に試した
ものです。デモでありライブラリではありません。事実ベースは
大域で、読み込むと置き換わります。

```factor
USING: factor.logic-demo ;
{ { "soprano" 0 67 } { "alto" 0 64 }
  { "tenor" 0 60 } { "bass" 0 48 }
  { "soprano" 1 69 } { "alto" 1 65 }
  { "tenor" 1 62 } { "bass" 1 50 } } load-note-facts
parallel-fifths .   ! => { { "bass" "soprano" 0 } { "soprano" "tenor" 0 } }
clean-voices .      ! => { "alto" }（平行五度・八度に加わっていない声部）
```

MIDI番号の音程類だけで見るので綴りは区別しません
（和声チェックとの違い）。タブリングがないため、循環する
依存事実では `dependents-of` が停止しません。分担は、
論理は関係の問い合わせ、CLP は領域・伝播・探索による
生成、です。

**能力と失敗の注釈**（`factor.caps`）：スタック効果が
「スタックに何をするか」の宣言なら、`CAPS:` は
「世界から何を必要とし、どう失敗しうるか」の宣言です。

```factor
CAPS: load-score needs file fails not-found io-error ;
VOCAB-CAPS: needs mutation ;
```

検査は呼び出しグラフを辿り、宣言が到達可能な注釈済み語
すべての和を覆うか、語彙の天井を超えていないかを見ます。
標準ライブラリの葉（入出力・ファイル・時計・プロセス・
環境・乱数・破壊的変更、除算と添字の失敗）は
`factor.caps.leaves` に38件注釈してあり、主要54語彙の
公開語1886語すべてに宣言と天井を
`factor.caps.project` に置きました（生成物で、再生成は
同ディレクトリの `generate.factor`）。`music` や
`music.forms` など6語彙は天井が空、つまり世界から
何も必要としません。限界は、未注釈の葉とタプルの
セッター経由の破壊的変更は見えないことです。これは
効果推論ではなく宣言契約の検査で、健全性は葉の注釈の
正直さそのものです。詳細は HELP と ARTICLE が正本です。

**性質テストと変異テスト**（`factor.prop` と
`factor.prop.mutate`）：Lean 橋の法則は翻訳された定義に
ついての定理です。`factor.prop` は同じ法則22件
（`music` 7件、`music.forms` 15件）を、種つき決定的生成器で
作った休符入りのフレーズに対して実物の Factor の語で
回します。失敗したら反例を縮小して（要素の除去、数を
0と1へ）最小形を報告します。導入初日にこれが本物の
食い違いを見つけました。休符の移調が Lean 側では
「休符のまま」なのに、Factor 側では `f` に比を掛けて
例外になっていたのです（`transpose-note` を修正済み）。
同じ形の宿題だった `freq-of` も、休符では例外でなく
`f`（周波数なし）を返すよう揃え、法則
`law_freqOf_rest` と差分ケースを足しました。
`factor.prop.mutate` は逆向きで、`music` と
`music.forms` の定義部へ1トークンの変異（演算子の
入れ替え、定数の変更、語の脱落など39件）を影のコピーに
入れて、単体テストと性質テストが気づくかを見ます。
初回は39件中6件が生き残りました（`freq-of`、`freqs`、
移調比、カノンの遅延、オスティナートの天井）。長さだけの
法則では値の誤りが見えなかったため、値の性質4件を
足して全39件を倒しました。変異の全実行は約30秒で、
単体テストには入れていません。限界は、変異が2語彙・
1トークンだけであること、等価な変異（どのテストでも
区別できない変更）は生き残りとして現れて読みが要ること、
縮小はスキーマなしの汎用で、性質が長さしか見なければ
音符が空配列まで縮むことです。詳細は HELP と ARTICLE が
正本です。

### 証明の意味

ここまでの検証の言葉が何を保証し、何を保証しないかを、
まとめて明記します。

法則の証明は、翻訳された Lean 定義についての定理です。
Factor の語を Lean へ翻訳し、その模型の上で法則が
成り立つことを Lean が検査した、という意味です。
Factor 実行そのものについての保証ではありません。
翻訳が Factor の意味と合っているかは、証明の内側では
確かめられていません。実際、休符の移調のように、
模型では正しくても Factor 側の語が食い違うことが
ありました（上の性質テストの項）。

生成だけでは証明になりません。Lean 定義や定理文が
生成されたこと、型検査を通ったことは、それぞれ
「翻訳できた」「型の上で整合している」という意味で、
法則が成り立つこととは別です。法則について言えるのは、
証明が閉じ、公理検査で `sorryAx` の混入がないと
確認できたものだけです。閉じなかった法則は
「未証明」であり、反例があるとも、成り立つとも
言えません。

信頼して置いている前提は、証明ではありません。
型宣言（スロット名と Lean の型の対応）、模型の選び方
（たとえば休符を `Option Rat` と見ること、文字列を
コードポイント列と見ること）、法則の言い表し方そのもの
（意図した性質を言い表せているか）、差分テストの入力の
選び方は、人が与えた主張です。宣言が間違っていても、
型が合う限り検査は通ります。たとえば比と音価の
対応を取り違えても、どちらも有理数なら型検査では
見えません。前提は検査の対象ではなく、検査が
その上で成り立つ土台です。

差分テストが確かめるのは、選んだ有限個の入力について、
Factor 側と Lean 側の出力が一致することです。
翻訳の食い違いを見つける力はここにありますが、
試していない入力については何も言えません。
入力の選び方に偏りがあれば、その偏りの外にある
食い違いは残ります。偏りを目に見える形にするため、
差分ケースは対応する法則を `laws` キーで名指しし、
`law-case-coverage.` が法則ごとの対応表を出します。
`music` と `music.forms` では法則22件すべてに
対応ケースがあり（ケースは計40件、休符と端の入力を
優先）、対応のない法則や、宣言されていない法則名への
タグは報告されます。対応があることは、その法則の
言明を Factor 側で少なくとも一度実例化したという
意味で、差分テストが証明になるわけではありません。性質テストは比べる相手が違います。
生成した入力に対して実物の Factor の語を回し、法則が
その入力で成り立つかを見るもので、生成した範囲での
確認であり、全入力についての証明ではありません。
証明と差分テストの両方が通っても、言えるのは
「模型では法則が成り立ち、試した入力では Factor と
模型が一致した」までで、Factor の全入力で法則が
成り立つことにはなりません。証明とテストは強弱の
順位ではなく、対象の違う確認が補い合う関係です。

翻訳できないものは、黙って落とさず名前を挙げて
止まります（fail-closed）。`GENERIC:` や `M:` のような
翻訳対象外の定義形式は、以前は分割の段階で消えて
翻訳が成功してしまいましたが、今は形式名を挙げて
エラーになります。変数引用は、宣言された関数型が
あれば `call`・`map`・`filter`・`reduce` で翻訳でき、
型が要素と合わなければ名前付きエラーです。検証の
報告には翻訳範囲（`scope`）が常に出ます。どの語を
翻訳し、どの語を理由付きで除外したか（`LEAN-EXCLUDE:`）
が明示され、存在しない語への除外指定は古い指定として
エラーになります。たとえば `music.optimize` は
`segments` だけを翻訳し、残り14語は理由付きで除外
されています。範囲の外にあるものは、検証された
ことにはなりません。

要するに、証明は模型の性質、差分テストは有限個の
入力での一致、前提は人の主張です。この三つを分けて
読んでください。どれか一つを、他の二つの代わりに
数えてはいけません。

## 3.11 作曲エディタ

`composition-editor/` に、ブラウザで使う作曲エディタが
あります。Muse（このシステムの開発に使っている
パーソナルAIエージェント）のSpace版と、外部で動く
standalone版（2.4節）があり、外部の読者はstandalone版を
使います。フレーズ提案・演奏パッド入力・DSL/ABC編集・
展開支援・和声チェック・ピアノロール表示・純正律再生・
楽譜PDF/HTML出力が一画面にあります。ステータスバーに
調・調律表・音域・小節数・検証状態が常時出ます。

正本はあくまでFactor DSLです。エディタのチェック表示は
近似で、本体の判定が正です。standalone版の起動は
2.4節を見てください。

## 3.12 Markdown埋め込み

Markdownの中に `factor-music` ブロックを書くと、
楽譜画像・ABC・DSL・音声・分析表つきの自己完結HTMLに
変換できます。

````markdown
```factor-music tempo=72
[ c4 q , e4 , g4 , ] voice 1array treble-staff 1array <score>
```
````

```sh
python3 tools/factor-music-md.py note.md -o note.html
```

`factor-music-check` ブロックは和声チェックとローマ数字表を、
`variant=GROUP/LABEL` は案の比較表示を出します。
楽譜画像にはLilyPond、音声のサンプル音源にはFluidSynthが
任意で使われ、なければ内蔵シンセに落ちます。
実例は `examples/composition-notebook.md` と
`examples/night-piece-notebook.md` です。

## 3.13 録音からの採譜（Basic Pitch試作）

`tools/basic-pitch-transcribe.py` は、Spotify Basic Pitch の
ONNXモデルを直接動かす試作です。WAVを渡すと音符イベントを
出し、`--factor-events` で記譜化の入力形式にもなります。

前提は Python 3.12 と onnxruntime・numpy・scipy です
（venv推奨）。モデルは初回実行時に公式リポジトリから
取得されます。入力はWAVのみです。

```sh
python3 tools/basic-pitch-transcribe.py humming.wav --factor-events
```

合成音では検証済みですが、実録音（鼻歌・実楽器・残響）は
未検証です。綴りと純正律比の判断は、取り込んだ後に
Factor側で行います。

## 3.14 実例の読み方

`examples/` の読み順の目安です。

1. `notation-demo.factor`：最小の全体像
2. `percussion-demo.factor`：打楽器
3. `night-piece.factor`：実作「夜の窓辺」28小節
4. `turkish-march` 系・`bach-invention1-notation.factor`：
   実曲の記譜と検証
5. `*.md` ノート群：生成してHTMLで読む作曲ノート形式
6. `vl-demo.` `orch-demo.` 等のデモ語（`music.clp-voice`
   `music.clp-orchestra`、3.10節）：声部進行生成・転回・
   非和声音・ソフト制約・編成割り当て・失敗説明

設計の理由を知りたいときは `NOTATION-DESIGN.md`、
射影の損失は `CORRESPONDENCE.md`、調律の実測は
`TUNING-ANALYSIS.md` が正本です。
