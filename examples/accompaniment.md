---
title: 伴奏・テクスチャ生成 — 同じ和声骨格の聴き比べ
date: 2026-12-16
revised: 2026-12-16
note: music.notation.accompaniment の実例
history:
- 2026-12-16: 和声骨格から8テクスチャを生成して比較
---

# 伴奏・テクスチャ生成

和声の骨格（根音＋性質＋拍数）から伴奏の1声部を生成する
`music.notation.accompaniment` の実例である。骨格は
「夜の窓辺」冒頭の世界、ヘ長調 I–IV–vi–V7、各3拍、
主音 F・septimal 調律で、旋律は固定して左手だけを
差し替える。ラベルでテクスチャを切り替えて聴き比べられる。

和音構成音は現在の主音・調律文脈で解決される。主音上の
属七は septimal で 4:5:6:7 に閉じるが、ここでの V7 は
属度上にあり、第七音は 16/9 側、第五音はシントニック
コンマ低く置かれる。`anchored?` オプションで和音ごとに
根音へ再アンカーすれば各和音は局所的に閉じるが、共通音が
コンマ分ずれる。既定は音の同一性を保つ側である。

転回形は前和音からの移動量最小で選ばれるので、共通音は
その場に残る。oom-pah は「夜の窓辺」左手の形（バス1拍＋
上部構成音の和音）で、和声チェックは指摘なしだった。
アルベルティや上行分散では旋律との平行完全音程が
2件出る。生成は点検を通すためのものではなく、
候補を速く並べて耳とチェックで選ぶためのものである。

```factor-music variant=accompaniment/oom-pah tempo=56 note="oom-pah（バス＋和音）"
: melody ( -- voice )
    [ a4 q pp , c5 h , barline ,
      bes4 q , a4 q , g4 q , barline ,
      a4 q , f4 q , a4 q , barline ,
      c5 h. , ] voice ;
: skeleton ( -- seq )
    [ f2 major-chord 3 chord-beats ,
      bes2 major-chord 3 chord-beats ,
      d3 minor-chord 3 chord-beats ,
      c3 dominant7-chord 3 chord-beats , ] progression ;
: opts ( -- options )
    <accompaniment-options> { 3 4 } accompaniment-meter
    "pp" accompaniment-dynamic ;
:: with-melody ( accompaniment -- score )
    melody 1array treble-staff
    accompaniment 1array bass-staff
    2array piano-staff 1array <score>
    f4 >>tonic "major" >>mode "septimal" >>tuning-name
    { 3 4 } >>time ;
f4 [ septimal-tuning [ skeleton opts oom-pah-voice with-melody ] with-tuning ] with-tonic
```

```factor-music variant=accompaniment/alberti tempo=56 note="アルベルティ・バス"
: melody ( -- voice )
    [ a4 q pp , c5 h , barline ,
      bes4 q , a4 q , g4 q , barline ,
      a4 q , f4 q , a4 q , barline ,
      c5 h. , ] voice ;
: skeleton ( -- seq )
    [ f2 major-chord 3 chord-beats ,
      bes2 major-chord 3 chord-beats ,
      d3 minor-chord 3 chord-beats ,
      c3 dominant7-chord 3 chord-beats , ] progression ;
: opts ( -- options )
    <accompaniment-options> { 3 4 } accompaniment-meter
    "pp" accompaniment-dynamic ;
:: with-melody ( accompaniment -- score )
    melody 1array treble-staff
    accompaniment 1array bass-staff
    2array piano-staff 1array <score>
    f4 >>tonic "major" >>mode "septimal" >>tuning-name
    { 3 4 } >>time ;
f4 [ septimal-tuning [ skeleton opts alberti-voice with-melody ] with-tuning ] with-tonic
```

```factor-music variant=accompaniment/arpeggio-up tempo=56 note="分散和音（上行）"
: melody ( -- voice )
    [ a4 q pp , c5 h , barline ,
      bes4 q , a4 q , g4 q , barline ,
      a4 q , f4 q , a4 q , barline ,
      c5 h. , ] voice ;
: skeleton ( -- seq )
    [ f2 major-chord 3 chord-beats ,
      bes2 major-chord 3 chord-beats ,
      d3 minor-chord 3 chord-beats ,
      c3 dominant7-chord 3 chord-beats , ] progression ;
: opts ( -- options )
    <accompaniment-options> { 3 4 } accompaniment-meter
    "pp" accompaniment-dynamic ;
:: with-melody ( accompaniment -- score )
    melody 1array treble-staff
    accompaniment 1array bass-staff
    2array piano-staff 1array <score>
    f4 >>tonic "major" >>mode "septimal" >>tuning-name
    { 3 4 } >>time ;
f4 [ septimal-tuning [ skeleton opts arpeggio-up-voice with-melody ] with-tuning ] with-tonic
```

```factor-music variant=accompaniment/arpeggio-down tempo=56 note="分散和音（下行）"
: melody ( -- voice )
    [ a4 q pp , c5 h , barline ,
      bes4 q , a4 q , g4 q , barline ,
      a4 q , f4 q , a4 q , barline ,
      c5 h. , ] voice ;
: skeleton ( -- seq )
    [ f2 major-chord 3 chord-beats ,
      bes2 major-chord 3 chord-beats ,
      d3 minor-chord 3 chord-beats ,
      c3 dominant7-chord 3 chord-beats , ] progression ;
: opts ( -- options )
    <accompaniment-options> { 3 4 } accompaniment-meter
    "pp" accompaniment-dynamic ;
:: with-melody ( accompaniment -- score )
    melody 1array treble-staff
    accompaniment 1array bass-staff
    2array piano-staff 1array <score>
    f4 >>tonic "major" >>mode "septimal" >>tuning-name
    { 3 4 } >>time ;
f4 [ septimal-tuning [ skeleton opts arpeggio-down-voice with-melody ] with-tuning ] with-tonic
```

```factor-music variant=accompaniment/block-chords tempo=56 note="ブロック和音"
: melody ( -- voice )
    [ a4 q pp , c5 h , barline ,
      bes4 q , a4 q , g4 q , barline ,
      a4 q , f4 q , a4 q , barline ,
      c5 h. , ] voice ;
: skeleton ( -- seq )
    [ f2 major-chord 3 chord-beats ,
      bes2 major-chord 3 chord-beats ,
      d3 minor-chord 3 chord-beats ,
      c3 dominant7-chord 3 chord-beats , ] progression ;
: opts ( -- options )
    <accompaniment-options> { 3 4 } accompaniment-meter
    "pp" accompaniment-dynamic ;
:: with-melody ( accompaniment -- score )
    melody 1array treble-staff
    accompaniment 1array bass-staff
    2array piano-staff 1array <score>
    f4 >>tonic "major" >>mode "septimal" >>tuning-name
    { 3 4 } >>time ;
f4 [ septimal-tuning [ skeleton opts block-chord-voice with-melody ] with-tuning ] with-tonic
```

```factor-music variant=accompaniment/walking-bass tempo=56 note="ウォーキング・バス"
: melody ( -- voice )
    [ a4 q pp , c5 h , barline ,
      bes4 q , a4 q , g4 q , barline ,
      a4 q , f4 q , a4 q , barline ,
      c5 h. , ] voice ;
: skeleton ( -- seq )
    [ f2 major-chord 3 chord-beats ,
      bes2 major-chord 3 chord-beats ,
      d3 minor-chord 3 chord-beats ,
      c3 dominant7-chord 3 chord-beats , ] progression ;
: opts ( -- options )
    <accompaniment-options> { 3 4 } accompaniment-meter
    "pp" accompaniment-dynamic ;
:: with-melody ( accompaniment -- score )
    melody 1array treble-staff
    accompaniment 1array bass-staff
    2array piano-staff 1array <score>
    f4 >>tonic "major" >>mode "septimal" >>tuning-name
    { 3 4 } >>time ;
f4 [ septimal-tuning [ skeleton opts walking-bass-voice with-melody ] with-tuning ] with-tonic
```

```factor-music variant=accompaniment/countermelody tempo=56 note="対旋律"
: melody ( -- voice )
    [ a4 q pp , c5 h , barline ,
      bes4 q , a4 q , g4 q , barline ,
      a4 q , f4 q , a4 q , barline ,
      c5 h. , ] voice ;
: skeleton ( -- seq )
    [ f2 major-chord 3 chord-beats ,
      bes2 major-chord 3 chord-beats ,
      d3 minor-chord 3 chord-beats ,
      c3 dominant7-chord 3 chord-beats , ] progression ;
: opts ( -- options )
    <accompaniment-options> { 3 4 } accompaniment-meter
    "pp" accompaniment-dynamic ;
:: with-melody ( accompaniment -- score )
    melody 1array treble-staff
    accompaniment 1array bass-staff
    2array piano-staff 1array <score>
    f4 >>tonic "major" >>mode "septimal" >>tuning-name
    { 3 4 } >>time ;
f4 [ septimal-tuning [ skeleton opts melody accompaniment-melody countermelody-voice with-melody ] with-tuning ] with-tonic
```

```factor-music variant=accompaniment/pedal tempo=56 note="ペダル・ポイント"
: melody ( -- voice )
    [ a4 q pp , c5 h , barline ,
      bes4 q , a4 q , g4 q , barline ,
      a4 q , f4 q , a4 q , barline ,
      c5 h. , ] voice ;
: skeleton ( -- seq )
    [ f2 major-chord 3 chord-beats ,
      bes2 major-chord 3 chord-beats ,
      d3 minor-chord 3 chord-beats ,
      c3 dominant7-chord 3 chord-beats , ] progression ;
: opts ( -- options )
    <accompaniment-options> { 3 4 } accompaniment-meter
    "pp" accompaniment-dynamic ;
:: with-melody ( accompaniment -- score )
    melody 1array treble-staff
    accompaniment 1array bass-staff
    2array piano-staff 1array <score>
    f4 >>tonic "major" >>mode "septimal" >>tuning-name
    { 3 4 } >>time ;
f4 [ septimal-tuning [ skeleton f2 opts pedal-voice with-melody ] with-tuning ] with-tonic
```

oom-pah 版の和声・純正律チェックである。

```factor-music-check
: melody ( -- voice )
    [ a4 q pp , c5 h , barline ,
      bes4 q , a4 q , g4 q , barline ,
      a4 q , f4 q , a4 q , barline ,
      c5 h. , ] voice ;
: skeleton ( -- seq )
    [ f2 major-chord 3 chord-beats ,
      bes2 major-chord 3 chord-beats ,
      d3 minor-chord 3 chord-beats ,
      c3 dominant7-chord 3 chord-beats , ] progression ;
: opts ( -- options )
    <accompaniment-options> { 3 4 } accompaniment-meter
    "pp" accompaniment-dynamic ;
:: with-melody ( accompaniment -- score )
    melody 1array treble-staff
    accompaniment 1array bass-staff
    2array piano-staff 1array <score>
    f4 >>tonic "major" >>mode "septimal" >>tuning-name
    { 3 4 } >>time ;
f4 [ septimal-tuning [ skeleton opts oom-pah-voice with-melody ] with-tuning ] with-tonic
```

調律表ごとの分析（oom-pah 版）である。septimal の
平均偏差が最も小さいとは限らない点も含め、数値は
生成のたびに再計算される。

```factor-music-analysis
: melody ( -- voice )
    [ a4 q pp , c5 h , barline ,
      bes4 q , a4 q , g4 q , barline ,
      a4 q , f4 q , a4 q , barline ,
      c5 h. , ] voice ;
: skeleton ( -- seq )
    [ f2 major-chord 3 chord-beats ,
      bes2 major-chord 3 chord-beats ,
      d3 minor-chord 3 chord-beats ,
      c3 dominant7-chord 3 chord-beats , ] progression ;
: opts ( -- options )
    <accompaniment-options> { 3 4 } accompaniment-meter
    "pp" accompaniment-dynamic ;
:: with-melody ( accompaniment -- score )
    melody 1array treble-staff
    accompaniment 1array bass-staff
    2array piano-staff 1array <score>
    f4 >>tonic "major" >>mode "septimal" >>tuning-name
    { 3 4 } >>time ;
f4 [ septimal-tuning [ skeleton opts oom-pah-voice with-melody ] with-tuning ] with-tonic
```
