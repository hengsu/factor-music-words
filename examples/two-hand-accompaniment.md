---
title: 両手伴奏 — 同じ和声骨格を大譜表で
date: 2026-12-24
note: music.notation.accompaniment 両手テクスチャの実例
history:
- 2026-12-24: 伴奏生成を両手・2声部に拡張
---

# 両手伴奏

和声の骨格（根音＋性質＋拍数）から両手の伴奏を生成する
`accompaniment-hands` / `accompaniment-grand-staff` の実例である。
骨格は「夜の窓辺」冒頭の世界、ヘ長調 I–IV–vi–V7、各3拍、
主音 F・septimal 調律。左手がバス（骨格の音域）、右手が
和音の胴体を受け持つ。右手の音域は骨格全体で一度だけ決まる:
左手の最高音より厳密に上に全音が収まる最小のオクターブ移動
（最低1オクターブ）で、手は交差せず、右手が途中で音域を
跳ばない。骨格の根音が広く散ると右手は高くなる（この骨格では
2オクターブ上）。

ラベルでテクスチャを切り替えて聴き比べられる。和声チェックの
実測（旋律なし、両手だけ）では oom-pah・walking・stride が
指摘なし、alberti と arpeggio に警告が数件、block-chords は
保持バスとの平行完全音程でエラー3件だった。生成は点検を
通すためのものではなく、候補を速く並べて耳とチェックで
選ぶためのものである。

```factor-music variant=two-hand/oom-pah tempo=56 note="oom-pah（左手バス＋右手スタブ）"
: skeleton ( -- seq )
    [ f2 major-chord 3 chord-beats ,
      bes2 major-chord 3 chord-beats ,
      d3 minor-chord 3 chord-beats ,
      c3 dominant7-chord 3 chord-beats , ] progression ;
: opts ( -- options )
    <accompaniment-options> { 3 4 } accompaniment-meter
    "pp" accompaniment-dynamic ;
f4 [ septimal-tuning [
    skeleton "oom-pah" opts accompaniment-grand-staff
    f4 >>tonic "major" >>mode "septimal" >>tuning-name
] with-tuning ] with-tonic
```

```factor-music variant=two-hand/alberti tempo=56 note="アルベルティ（左手保持＋右手分散）"
: skeleton ( -- seq )
    [ f2 major-chord 3 chord-beats ,
      bes2 major-chord 3 chord-beats ,
      d3 minor-chord 3 chord-beats ,
      c3 dominant7-chord 3 chord-beats , ] progression ;
: opts ( -- options )
    <accompaniment-options> { 3 4 } accompaniment-meter
    "pp" accompaniment-dynamic ;
f4 [ septimal-tuning [
    skeleton "alberti" opts accompaniment-grand-staff
    f4 >>tonic "major" >>mode "septimal" >>tuning-name
] with-tuning ] with-tonic
```

```factor-music variant=two-hand/arpeggio tempo=56 note="分散（左手根音→五度＋右手上下行）"
: skeleton ( -- seq )
    [ f2 major-chord 3 chord-beats ,
      bes2 major-chord 3 chord-beats ,
      d3 minor-chord 3 chord-beats ,
      c3 dominant7-chord 3 chord-beats , ] progression ;
: opts ( -- options )
    <accompaniment-options> { 3 4 } accompaniment-meter
    "pp" accompaniment-dynamic ;
f4 [ septimal-tuning [
    skeleton "arpeggio" opts accompaniment-grand-staff
    f4 >>tonic "major" >>mode "septimal" >>tuning-name
] with-tuning ] with-tonic
```

```factor-music variant=two-hand/block-chords tempo=56 note="ブロックコード（左手保持＋右手和音）"
: skeleton ( -- seq )
    [ f2 major-chord 3 chord-beats ,
      bes2 major-chord 3 chord-beats ,
      d3 minor-chord 3 chord-beats ,
      c3 dominant7-chord 3 chord-beats , ] progression ;
: opts ( -- options )
    <accompaniment-options> { 3 4 } accompaniment-meter
    "pp" accompaniment-dynamic ;
f4 [ septimal-tuning [
    skeleton "block-chords" opts accompaniment-grand-staff
    f4 >>tonic "major" >>mode "septimal" >>tuning-name
] with-tuning ] with-tonic
```

```factor-music variant=two-hand/walking tempo=56 note="ウォーキング（左手歩行＋右手スタブ）"
: skeleton ( -- seq )
    [ f2 major-chord 3 chord-beats ,
      bes2 major-chord 3 chord-beats ,
      d3 minor-chord 3 chord-beats ,
      c3 dominant7-chord 3 chord-beats , ] progression ;
: opts ( -- options )
    <accompaniment-options> { 3 4 } accompaniment-meter
    "pp" accompaniment-dynamic ;
f4 [ septimal-tuning [
    skeleton "walking" opts accompaniment-grand-staff
    f4 >>tonic "major" >>mode "septimal" >>tuning-name
] with-tuning ] with-tonic
```

```factor-music variant=two-hand/stride tempo=56 note="ストライド（左手根音・五度＋右手スタブ）"
: skeleton ( -- seq )
    [ f2 major-chord 3 chord-beats ,
      bes2 major-chord 3 chord-beats ,
      d3 minor-chord 3 chord-beats ,
      c3 dominant7-chord 3 chord-beats , ] progression ;
: opts ( -- options )
    <accompaniment-options> { 3 4 } accompaniment-meter
    "pp" accompaniment-dynamic ;
f4 [ septimal-tuning [
    skeleton "stride" opts accompaniment-grand-staff
    f4 >>tonic "major" >>mode "septimal" >>tuning-name
] with-tuning ] with-tonic
```

oom-pah 版の和声・純正律チェックである。

```factor-music-check
: skeleton ( -- seq )
    [ f2 major-chord 3 chord-beats ,
      bes2 major-chord 3 chord-beats ,
      d3 minor-chord 3 chord-beats ,
      c3 dominant7-chord 3 chord-beats , ] progression ;
: opts ( -- options )
    <accompaniment-options> { 3 4 } accompaniment-meter
    "pp" accompaniment-dynamic ;
f4 [ septimal-tuning [
    skeleton "oom-pah" opts accompaniment-grand-staff
    f4 >>tonic "major" >>mode "septimal" >>tuning-name
] with-tuning ] with-tonic
```
