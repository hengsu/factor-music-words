---
title: 夜の窓辺 — 作曲ノート
date: 2026-12-16
revised: 2026-12-16
note: ピアノ小品、静かな夜。全28小節が完成。題名は「夜の窓辺」
history:
- 2026-12-16: 動機3案（ヘ長調／ニ短調／イ短調・セプティマル）を提示
- 2026-12-16: 案A（ヘ長調）を選択。8小節の提示部と中間部2案を作成
- 2026-12-16: 中間部は案1（ニ短調）を選択。再現部と結尾を書き、全28小節が完成。調律表は septimal を採用
- 2026-12-16: 題名を「夜の窓辺」に決定
---

# 夜の窓辺 — 作曲ノート

ピアノ小品、静かな夜の曲を一緒に書くためのノートである。
動機の3案から案A（ヘ長調）が、中間部の2案から
案1（ニ短調）が選ばれ、再現部と結尾を書いて
全28小節が完成した。完成形と調律表の決定は
「完成形」の節に、選ばれなかった案は経緯として
末尾に残してある。

形式は三部形式に結尾を付けた A（8小節、ヘ長調）—
B（8小節、ニ短調）— A'（8小節、変奏された再現）—
結尾（4小節）で、3/4拍子、四分音符=56、pp を基調に
ペダルで響きをつなぐ。調律はヘ長調の主音に錨を置く
septimal 表を採用した（理由と数値は完成形の節）。

## 提示部（8小節）

前半4小節は選ばれた動機そのままで、属和音で開いて
終わる半終止である。後半4小節は同じ弧で始まって
少し高く登り（[[bar:5]]から[[bar:6]]）、変ロ長調の
色を経て主音に静かに閉じる。左手は保持和音の
スケッチから、バスと和音の刻みを分けた伴奏型に
育てたが、pp のまま、ペダルは小節ごとに踏み替える。

```factor-music variant=night-section/a tempo=56 date=2026-12-16 note="提示部8小節。動機の半終止と答えの完全終止"
f4 [
[ a4 q pp slur-start , c5 h , barline ,
  bes4 q , a4 q , g4 q , barline ,
  a4 q , f4 q , a4 q , barline ,
  c5 h. slur-end , barline ,
  a4 q piano slur-start cresc-start , c5 q , d5 q , barline ,
  c5 q , bes4 q , a4 q cresc-end , barline ,
  bes4 q dim-start , a4 q , g4 q , barline ,
  f4 h. pp dim-end slur-end , ] voice
1array treble-staff
[ f2 q pedal-start , [ a2 , c3 , ] cmn-raw chord e ,
  [ a2 , c3 , ] cmn-raw chord e , [ f3 , a3 , ] cmn-raw chord q pedal-end , barline ,
  bes2 q pedal-start , [ d3 , f3 , ] cmn-raw chord e ,
  [ d3 , f3 , ] cmn-raw chord e , [ f3 , bes3 , ] cmn-raw chord q pedal-end , barline ,
  f2 q pedal-start , [ a2 , c3 , ] cmn-raw chord e ,
  [ a2 , c3 , ] cmn-raw chord e , [ f3 , a3 , ] cmn-raw chord q pedal-end , barline ,
  c2 q pedal-start , [ e3 , g3 , ] cmn-raw chord e ,
  [ e3 , g3 , ] cmn-raw chord e , [ c3 , e3 , ] cmn-raw chord q pedal-end , barline ,
  f2 q pedal-start , [ a2 , c3 , ] cmn-raw chord e ,
  [ a2 , c3 , ] cmn-raw chord e , [ f3 , a3 , ] cmn-raw chord q pedal-end , barline ,
  bes2 q pedal-start , [ d3 , f3 , ] cmn-raw chord e ,
  [ d3 , f3 , ] cmn-raw chord e , [ f3 , bes3 , ] cmn-raw chord q pedal-end , barline ,
  g2 q pedal-start , [ bes2 , d3 , ] cmn-raw chord e ,
  [ bes2 , d3 , ] cmn-raw chord e , [ d3 , g3 , ] cmn-raw chord q pedal-end , barline ,
  f2 q pedal-start , [ a2 , c3 , ] cmn-raw chord h pedal-end , ] voice
1array bass-staff
2array piano-staff 1array <score>
f4 >>tonic "major" >>mode { 3 4 } >>time
"Night piece, A section" score-title
] with-tonic
```

提示部の和声チェックと調律表比較である。実測では
誤り・注意とも0件で、情報が2件ある。どちらも
4小節目の属和音で、左手のト音をコンマ上げると
和音が閉じるという指摘である。調律表は、短い断片で
有利だった fifth-chain が8小節では平均偏差5.12セントと
後退し、triadic と septimal が1.71セントで並ぶ。
完全な三和音も両表とも9/15で同数である。

```factor-music-check
f4 [
[ a4 q pp slur-start , c5 h , barline ,
  bes4 q , a4 q , g4 q , barline ,
  a4 q , f4 q , a4 q , barline ,
  c5 h. slur-end , barline ,
  a4 q piano slur-start cresc-start , c5 q , d5 q , barline ,
  c5 q , bes4 q , a4 q cresc-end , barline ,
  bes4 q dim-start , a4 q , g4 q , barline ,
  f4 h. pp dim-end slur-end , ] voice
1array treble-staff
[ f2 q pedal-start , [ a2 , c3 , ] cmn-raw chord e ,
  [ a2 , c3 , ] cmn-raw chord e , [ f3 , a3 , ] cmn-raw chord q pedal-end , barline ,
  bes2 q pedal-start , [ d3 , f3 , ] cmn-raw chord e ,
  [ d3 , f3 , ] cmn-raw chord e , [ f3 , bes3 , ] cmn-raw chord q pedal-end , barline ,
  f2 q pedal-start , [ a2 , c3 , ] cmn-raw chord e ,
  [ a2 , c3 , ] cmn-raw chord e , [ f3 , a3 , ] cmn-raw chord q pedal-end , barline ,
  c2 q pedal-start , [ e3 , g3 , ] cmn-raw chord e ,
  [ e3 , g3 , ] cmn-raw chord e , [ c3 , e3 , ] cmn-raw chord q pedal-end , barline ,
  f2 q pedal-start , [ a2 , c3 , ] cmn-raw chord e ,
  [ a2 , c3 , ] cmn-raw chord e , [ f3 , a3 , ] cmn-raw chord q pedal-end , barline ,
  bes2 q pedal-start , [ d3 , f3 , ] cmn-raw chord e ,
  [ d3 , f3 , ] cmn-raw chord e , [ f3 , bes3 , ] cmn-raw chord q pedal-end , barline ,
  g2 q pedal-start , [ bes2 , d3 , ] cmn-raw chord e ,
  [ bes2 , d3 , ] cmn-raw chord e , [ d3 , g3 , ] cmn-raw chord q pedal-end , barline ,
  f2 q pedal-start , [ a2 , c3 , ] cmn-raw chord h pedal-end , ] voice
1array bass-staff
2array piano-staff 1array <score>
f4 >>tonic "major" >>mode { 3 4 } >>time
] with-tonic
```

## 中間部の2案

どちらも動機の変形から作る。ラベルを押すと
楽譜と再生が切り替わる。

中間部案1は平行短調のニ短調。動機を音階的に
2度下げて始め、後半は動機をそのまま音階反転して
答える。提示部の明るさに対して影が差し、
導音（嬰ハ）で属和音を経て、ニ短調の第3音に
静かに収まる。

中間部案2は下属調の変ロ長調。動機を厳密に
完全四度上げ、音価を2倍に拡大して8小節に
引き延ばす。旋律はゆっくり大きく動き、左手の
刻みが時間を運ぶ。最後は変ロ長調の属音ヘに
開いて終わり、そのまま提示部の主音へ戻れる。

```factor-music variant=night-middle/d-minor tempo=56 date=2026-12-16 note="中間部案1 ニ短調。動機の2度下げと音階反転"
f4 [
! diatonic moves carry the alter with the step, so the
! motive is stated with b natural: shifting it down a
! third of steps and inverting it then land on the
! D-minor scale notes (g natural, b natural) directly.
:: motive ( -- voice )
    [ a4 q pp slur-start , c5 h , barline ,
      b4 q , a4 q , g4 q , barline ,
      a4 q , f4 q , a4 q , barline ,
      c5 h. slur-end , ] voice ;
motive -2 diatonic-transpose-voice
motive 33 diatonic-invert-voice voice-append
1array treble-staff
[ d2 q pedal-start , [ f3 , a3 , ] cmn-raw chord e ,
  [ f3 , a3 , ] cmn-raw chord e , [ d3 , f3 , ] cmn-raw chord q pedal-end , barline ,
  g2 q pedal-start , [ bes2 , d3 , ] cmn-raw chord e ,
  [ bes2 , d3 , ] cmn-raw chord e , [ d3 , g3 , ] cmn-raw chord q pedal-end , barline ,
  d2 q pedal-start , [ f3 , a3 , ] cmn-raw chord e ,
  [ f3 , a3 , ] cmn-raw chord e , [ d3 , f3 , ] cmn-raw chord q pedal-end , barline ,
  a2 q pedal-start , [ cis3 , e3 , ] cmn-raw chord e ,
  [ cis3 , e3 , ] cmn-raw chord e , [ e3 , a3 , ] cmn-raw chord q pedal-end , barline ,
  d2 q pedal-start , [ f3 , a3 , ] cmn-raw chord e ,
  [ f3 , a3 , ] cmn-raw chord e , [ d3 , f3 , ] cmn-raw chord q pedal-end , barline ,
  g2 q pedal-start , [ b2 , d3 , ] cmn-raw chord e ,
  [ b2 , d3 , ] cmn-raw chord e , [ d3 , g3 , ] cmn-raw chord q pedal-end , barline ,
  f2 q pedal-start , [ a2 , c3 , ] cmn-raw chord e ,
  [ a2 , c3 , ] cmn-raw chord e , [ f3 , a3 , ] cmn-raw chord q pedal-end , barline ,
  d2 q pedal-start , [ f3 , a3 , ] cmn-raw chord h pedal-end , ] voice
1array bass-staff
2array piano-staff 1array <score>
f4 >>tonic "major" >>mode { 3 4 } >>time
"Night piece, middle idea 1" score-title
] with-tonic
```

```factor-music variant=night-middle/bb-major tempo=56 date=2026-12-16 note="中間部案2 変ロ長調。動機の四度上げと2倍拡大"
f4 [
:: motive ( -- voice )
    [ a4 q pp slur-start , c5 h , barline ,
      bes4 q , a4 q , g4 q , barline ,
      a4 q , f4 q , a4 q , barline ,
      c5 h. slur-end , ] voice ;
motive fourth-interval transpose-voice 2 augment-voice
1array treble-staff
[ bes2 q pedal-start , [ d3 , f3 , ] cmn-raw chord e ,
  [ d3 , f3 , ] cmn-raw chord e , [ d3 , bes3 , ] cmn-raw chord q pedal-end , barline ,
  bes2 q pedal-start , [ d3 , f3 , ] cmn-raw chord e ,
  [ d3 , f3 , ] cmn-raw chord e , [ d3 , bes3 , ] cmn-raw chord q pedal-end , barline ,
  ees2 q pedal-start , [ g3 , bes3 , ] cmn-raw chord e ,
  [ g3 , bes3 , ] cmn-raw chord e , [ g3 , ees4 , ] cmn-raw chord q pedal-end , barline ,
  f2 q pedal-start , [ a2 , c3 , ] cmn-raw chord e ,
  [ a2 , c3 , ] cmn-raw chord e , [ c3 , a3 , ] cmn-raw chord q pedal-end , barline ,
  bes2 q pedal-start , [ d3 , f3 , ] cmn-raw chord e ,
  [ d3 , f3 , ] cmn-raw chord e , [ d3 , bes3 , ] cmn-raw chord q pedal-end , barline ,
  bes2 q pedal-start , [ f3 , d4 , ] cmn-raw chord e ,
  [ f3 , d4 , ] cmn-raw chord e , [ d3 , bes3 , ] cmn-raw chord q pedal-end , barline ,
  bes2 q pedal-start , [ d3 , f3 , ] cmn-raw chord e ,
  [ d3 , f3 , ] cmn-raw chord e , [ d3 , bes3 , ] cmn-raw chord q pedal-end , barline ,
  f2 q pedal-start , [ a2 , c3 , ] cmn-raw chord h pedal-end , ] voice
1array bass-staff
2array piano-staff 1array <score>
f4 >>tonic "major" >>mode { 3 4 } >>time
"Night piece, middle idea 2" score-title
] with-tonic
```

中間部案1（ニ短調）の和声チェックと調律表比較：

```factor-music-check
f4 [
! diatonic moves carry the alter with the step, so the
! motive is stated with b natural: shifting it down a
! third of steps and inverting it then land on the
! D-minor scale notes (g natural, b natural) directly.
:: motive ( -- voice )
    [ a4 q pp slur-start , c5 h , barline ,
      b4 q , a4 q , g4 q , barline ,
      a4 q , f4 q , a4 q , barline ,
      c5 h. slur-end , ] voice ;
motive -2 diatonic-transpose-voice
motive 33 diatonic-invert-voice voice-append
1array treble-staff
[ d2 q pedal-start , [ f3 , a3 , ] cmn-raw chord e ,
  [ f3 , a3 , ] cmn-raw chord e , [ d3 , f3 , ] cmn-raw chord q pedal-end , barline ,
  g2 q pedal-start , [ bes2 , d3 , ] cmn-raw chord e ,
  [ bes2 , d3 , ] cmn-raw chord e , [ d3 , g3 , ] cmn-raw chord q pedal-end , barline ,
  d2 q pedal-start , [ f3 , a3 , ] cmn-raw chord e ,
  [ f3 , a3 , ] cmn-raw chord e , [ d3 , f3 , ] cmn-raw chord q pedal-end , barline ,
  a2 q pedal-start , [ cis3 , e3 , ] cmn-raw chord e ,
  [ cis3 , e3 , ] cmn-raw chord e , [ e3 , a3 , ] cmn-raw chord q pedal-end , barline ,
  d2 q pedal-start , [ f3 , a3 , ] cmn-raw chord e ,
  [ f3 , a3 , ] cmn-raw chord e , [ d3 , f3 , ] cmn-raw chord q pedal-end , barline ,
  g2 q pedal-start , [ b2 , d3 , ] cmn-raw chord e ,
  [ b2 , d3 , ] cmn-raw chord e , [ d3 , g3 , ] cmn-raw chord q pedal-end , barline ,
  f2 q pedal-start , [ a2 , c3 , ] cmn-raw chord e ,
  [ a2 , c3 , ] cmn-raw chord e , [ f3 , a3 , ] cmn-raw chord q pedal-end , barline ,
  d2 q pedal-start , [ f3 , a3 , ] cmn-raw chord h pedal-end , ] voice
1array bass-staff
2array piano-staff 1array <score>
f4 >>tonic "major" >>mode { 3 4 } >>time
] with-tonic
```

中間部案2（変ロ長調）の和声チェックと調律表比較：

```factor-music-check
f4 [
:: motive ( -- voice )
    [ a4 q pp slur-start , c5 h , barline ,
      bes4 q , a4 q , g4 q , barline ,
      a4 q , f4 q , a4 q , barline ,
      c5 h. slur-end , ] voice ;
motive fourth-interval transpose-voice 2 augment-voice
1array treble-staff
[ bes2 q pedal-start , [ d3 , f3 , ] cmn-raw chord e ,
  [ d3 , f3 , ] cmn-raw chord e , [ d3 , bes3 , ] cmn-raw chord q pedal-end , barline ,
  bes2 q pedal-start , [ d3 , f3 , ] cmn-raw chord e ,
  [ d3 , f3 , ] cmn-raw chord e , [ d3 , bes3 , ] cmn-raw chord q pedal-end , barline ,
  ees2 q pedal-start , [ g3 , bes3 , ] cmn-raw chord e ,
  [ g3 , bes3 , ] cmn-raw chord e , [ g3 , ees4 , ] cmn-raw chord q pedal-end , barline ,
  f2 q pedal-start , [ a2 , c3 , ] cmn-raw chord e ,
  [ a2 , c3 , ] cmn-raw chord e , [ c3 , a3 , ] cmn-raw chord q pedal-end , barline ,
  bes2 q pedal-start , [ d3 , f3 , ] cmn-raw chord e ,
  [ d3 , f3 , ] cmn-raw chord e , [ d3 , bes3 , ] cmn-raw chord q pedal-end , barline ,
  bes2 q pedal-start , [ f3 , d4 , ] cmn-raw chord e ,
  [ f3 , d4 , ] cmn-raw chord e , [ d3 , bes3 , ] cmn-raw chord q pedal-end , barline ,
  bes2 q pedal-start , [ d3 , f3 , ] cmn-raw chord e ,
  [ d3 , f3 , ] cmn-raw chord e , [ d3 , bes3 , ] cmn-raw chord q pedal-end , barline ,
  f2 q pedal-start , [ a2 , c3 , ] cmn-raw chord h pedal-end , ] voice
1array bass-staff
2array piano-staff 1array <score>
f4 >>tonic "major" >>mode { 3 4 } >>time
] with-tonic
```

中間部2案とも、調律表は septimal の平均偏差が
最小で triadic が僅差で続き、fifth-chain は
8小節の範囲では明らかに後退する。なお septimal と
triadic の差が出るのは、主音ヘに対する変化音の
綴りだけである。この曲では中間部案1のロ自然音
（主音から増四度）が該当し、変ロ音はどちらの表でも
完全四度 4/3 で変わらない。表の最終選択は全体を
通して判断し、完成形の節に記録した。

## 完成形（全28小節）

中間部は案1（ニ短調）が選ばれた。再現部 A' は
提示部の字面の繰り返しではなく、保持音にプラルと
ターンの装飾を置き、下降に八分音符の埋めを入れ、
答えの句の頂点をヘ音（f5）まで高くし、左手を
八分音符の分散和音に変えた変奏である。結尾は
動機の尾（イ—ト—ヘ）を付点二分音符に拡大し、
rit. の中で主音にフェルマータを置き、最後の
1小節は和音の残響だけを残す。

完成形の正本は `examples/night-piece.factor` で、
下の譜例はそれを読み込んで組版・再生している。

```factor-music tempo=56
<< "examples/night-piece.factor" run-file >>
"piece" "night-piece" lookup-word execute( -- score )
```

### 調律表の決定

全体（同時音97件）で比べると、septimal は
平均偏差1.41セント、triadic は1.48セントで、
完全な三和音は両表とも19/29と同数である。
meantone は平均3.72セント（最大10.75）、
fifth-chain は5.69セントで後退する。

上位2表の差は第14小節のロ自然音だけである。
septimal では主音ヘから 7/5、triadic では 45/32 で、
ト長調和音の第三音としては septimal の 63/50 が
純正な長三度 5/4 に近い（triadic は 81/64 で
シントニック・コンマ分高い）。差は7.7セントで、
聞き分けは難しい水準だが、数値と和音の閉じ具合の
両方で septimal が上回るため、septimal を採用した。
残るコンマの置き場所は第4小節の属和音で、ト音が
どちらの表でもコンマ分低く、これは半終止の
開いた響きとして残してある。

差が出る第13〜16小節で上位2表を聴き比べる。
楽譜は一度だけ示し、再生ボタンが表ごとに並ぶ。

```factor-music tempo=56 bars=12-16 compare=septimal,triadic
<< "examples/night-piece.factor" run-file >>
"piece" "night-piece" lookup-word execute( -- score )
```

### 全体の和声チェック

誤り0件、注意1件、情報2件である。注意は
第14小節のイ音で、バスのト音に対する七度が
下行二度で解決しないという指摘だが、これは
ト—イ—ロと上行する旋律の経過音であり、
意図して残した。情報2件は第4小節の属和音の
コンマ配置（上記）である。

```factor-music-check
<< "examples/night-piece.factor" run-file >>
"piece" "night-piece" lookup-word execute( -- score )
```

### 題名

題名は **「夜の窓辺」** に決まった。明るさの残る
ヘ長調の提示部と、ニ短調で影が差す中間部、
装飾されて戻る再現部が、窓の外の明かりと
室内の静けさの往復に読めるためである。
他の候補だった「ヘ長調の夜想曲」「静かな帰り道」は
経緯としてここに残す。


## 経緯：動機の三案

以下は最初の提示である。案Aが選ばれ、案B・案Cは
記録として残す。

案Aはヘ長調。主音三和音の弧で始まり、2小節目で
変ロ長調の和音に長七度の音が重なる色を置き、
属和音で開いて終わる。明るさの残る夜である。

案Bはニ短調。付点のリズムで降りてきて、
4小節目の導音で属和音に引っかかったまま終わる。
問いかけの強い、少し不安な夜である。

案Cはイ短調、セプティマル表。属音の保持から
減五度（7/5）へ半音下がる翳りと、最後の
倍音七度（7/4、ト自然音）が主音ペダルの上に残る。
いちばん暗く、純正律の色が前に出る案である。

```factor-music variant=night/a-f-major tempo=56 date=2026-12-16 note="案A ヘ長調。明るさの残る夜"
f4 [
[ a4 q pp slur-start , c5 h , barline ,
  bes4 q , a4 q , g4 q , barline ,
  a4 q , f4 q , a4 q , barline ,
  c5 h. slur-end , ] voice
1array treble-staff
[ [ f2 , c3 , ] cmn-raw chord h pedal-start ,
  [ f3 , a3 , ] cmn-raw chord q , barline ,
  [ bes2 , f3 , ] cmn-raw chord h ,
  [ bes2 , f3 , ] cmn-raw chord q , barline ,
  [ f2 , c3 , ] cmn-raw chord h ,
  [ f3 , a3 , ] cmn-raw chord q , barline ,
  [ c3 , g3 , ] cmn-raw chord h. pedal-end , ] voice
1array bass-staff
2array piano-staff 1array <score>
f4 >>tonic "major" >>mode { 3 4 } >>time
"Night piece, idea A" score-title
] with-tonic
```

```factor-music variant=night/b-d-minor tempo=56 date=2026-12-16 note="案B ニ短調。問いかけの強い夜"
d4 [
[ d5 q. pp slur-start , c5 e , bes4 q , barline ,
  a4 h. , barline ,
  f4 q , a4 q , d5 q , barline ,
  cis5 h. slur-end , ] voice
1array treble-staff
[ [ d3 , a3 , ] cmn-raw chord h pedal-start ,
  [ d3 , f3 , ] cmn-raw chord q , barline ,
  [ bes2 , f3 , ] cmn-raw chord h. , barline ,
  [ d3 , a3 , ] cmn-raw chord h ,
  [ d3 , f3 , ] cmn-raw chord q , barline ,
  [ a2 , e3 , ] cmn-raw chord h. pedal-end , ] voice
1array bass-staff
2array piano-staff 1array <score>
d4 >>tonic "minor" >>mode { 3 4 } >>time
"Night piece, idea B" score-title
] with-tonic
```

```factor-music variant=night/c-a-minor-septimal tempo=52 date=2026-12-16 note="案C イ短調・セプティマル。7-limit の翳り"
a4 [ septimal-tuning [
[ e5 h. pp slur-start , barline ,
  ees5 q , d5 q , c5 q , barline ,
  b4 h , a4 q , barline ,
  g4 h. slur-end , ] voice
1array treble-staff
[ [ a2 , e3 , ] cmn-raw chord h pedal-start ,
  [ a2 , c3 , ] cmn-raw chord q , barline ,
  [ a2 , e3 , ] cmn-raw chord h. , barline ,
  [ e2 , b2 , ] cmn-raw chord h ,
  [ a2 , e3 , ] cmn-raw chord q , barline ,
  [ a2 , e3 , ] cmn-raw chord h. pedal-end , ] voice
1array bass-staff
2array piano-staff 1array <score>
a4 >>tonic "minor" >>mode "septimal" >>tuning-name
{ 3 4 } >>time "Night piece, idea C" score-title
] with-tuning ] with-tonic
```

### 動機三案の和声チェック

各案に対する機械的な点検である。ピアノ書法では
四部書法の定石がそのまま誤りを意味しないが、
平行の有無とコンマの置き場所の確認に使う。

案A：

```factor-music-check
f4 [
[ a4 q pp slur-start , c5 h , barline ,
  bes4 q , a4 q , g4 q , barline ,
  a4 q , f4 q , a4 q , barline ,
  c5 h. slur-end , ] voice
1array treble-staff
[ [ f2 , c3 , ] cmn-raw chord h pedal-start ,
  [ f3 , a3 , ] cmn-raw chord q , barline ,
  [ bes2 , f3 , ] cmn-raw chord h ,
  [ bes2 , f3 , ] cmn-raw chord q , barline ,
  [ f2 , c3 , ] cmn-raw chord h ,
  [ f3 , a3 , ] cmn-raw chord q , barline ,
  [ c3 , g3 , ] cmn-raw chord h. pedal-end , ] voice
1array bass-staff
2array piano-staff 1array <score>
f4 >>tonic "major" >>mode { 3 4 } >>time
] with-tonic
```

案B：

```factor-music-check
d4 [
[ d5 q. pp slur-start , c5 e , bes4 q , barline ,
  a4 h. , barline ,
  f4 q , a4 q , d5 q , barline ,
  cis5 h. slur-end , ] voice
1array treble-staff
[ [ d3 , a3 , ] cmn-raw chord h pedal-start ,
  [ d3 , f3 , ] cmn-raw chord q , barline ,
  [ bes2 , f3 , ] cmn-raw chord h. , barline ,
  [ d3 , a3 , ] cmn-raw chord h ,
  [ d3 , f3 , ] cmn-raw chord q , barline ,
  [ a2 , e3 , ] cmn-raw chord h. pedal-end , ] voice
1array bass-staff
2array piano-staff 1array <score>
d4 >>tonic "minor" >>mode { 3 4 } >>time
] with-tonic
```

案C：

```factor-music-check
a4 [ septimal-tuning [
[ e5 h. pp slur-start , barline ,
  ees5 q , d5 q , c5 q , barline ,
  b4 h , a4 q , barline ,
  g4 h. slur-end , ] voice
1array treble-staff
[ [ a2 , e3 , ] cmn-raw chord h pedal-start ,
  [ a2 , c3 , ] cmn-raw chord q , barline ,
  [ a2 , e3 , ] cmn-raw chord h. , barline ,
  [ e2 , b2 , ] cmn-raw chord h ,
  [ a2 , e3 , ] cmn-raw chord q , barline ,
  [ a2 , e3 , ] cmn-raw chord h. pedal-end , ] voice
1array bass-staff
2array piano-staff 1array <score>
a4 >>tonic "minor" >>mode "septimal" >>tuning-name
{ 3 4 } >>time
] with-tuning ] with-tonic
```

### 展開の手がかり

各案の旋律だけを取り出し、動機展開の候補生成で
罰点の最も低い案（原案への近さの順）を一つずつ
示す。展開の材料としては、順位が中位の模倣や
反復進行も候補になる。

```factor-music variant=develop-night/a tempo=56 note="案A旋律の展開候補・首位"
f4 [
[ a4 q , c5 h , barline ,
  bes4 q , a4 q , g4 q , barline ,
  a4 q , f4 q , a4 q , barline ,
  c5 h. , ] voice motive-candidates first score>>
] with-tonic
```

```factor-music variant=develop-night/b tempo=56 note="案B旋律の展開候補・首位"
d4 [
[ d5 q. , c5 e , bes4 q , barline ,
  a4 h. , barline ,
  f4 q , a4 q , d5 q , barline ,
  cis5 h. , ] voice motive-candidates first score>>
] with-tonic
```

```factor-music variant=develop-night/c tempo=52 note="案C旋律の展開候補・首位"
a4 [ septimal-tuning [
[ e5 h. , barline ,
  ees5 q , d5 q , c5 q , barline ,
  b4 h , a4 q , barline ,
  g4 h. , ] voice motive-candidates first score>>
] with-tuning ] with-tonic
```

生成方法:

```
python3 tools/factor-music-md.py examples/night-piece-notebook.md -o night-piece-notebook.html
```
