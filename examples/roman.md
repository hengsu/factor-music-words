---
title: ローマ数字分析 — 和音の役割を読む
date: 2026-12-16
revised: 2026-12-16
note: music.notation.roman の実例
history:
- 2026-12-16: 夜の窓辺・コラール・生成進行の読み
---

# ローマ数字分析

和音に、調の中での役割の番号を付ける
`music.notation.roman` の実例である。判定は候補和音の
照合で、非和声音・欠落・確信度を一緒に返す。二次属和音は
次和音への解決がある場合だけ付け、解決がなければ
半音的和音のままにする。終止は小節レベルの代表和音で、
フレーズ境界（小節頭・フェルマータ・最終和音）だけを見る。

まず入力側である。進行文字列 `I V vi IV` をヘ長調の
和声骨格に変換し、ブロック和音で実現したものである。
読み戻すと小節ごとに同じ数字が返る（最後の IV は
声部進行の都合で第一転回形 IV6 になる）。

```factor-music variant=roman/generated tempo=72 note="I-V-vi-IV の実現"
f4 [ septimal-tuning [
    "I V vi IV" f3 "major" roman>skeleton
    <accompaniment-options> { 4 4 } accompaniment-meter
    block-chord-voice 1array bass-staff 1array <score>
    f4 >>tonic "major" >>mode { 4 4 } >>time
    "I-V-vi-IV" score-title
] with-tuning ] with-tonic
```

同じ楽譜のチェックである。和声・純正律の指摘表の下に、
ローマ数字の進行表と終止が付く。

```factor-music-check
f4 [ septimal-tuning [
    "I V vi IV" f3 "major" roman>skeleton
    <accompaniment-options> { 4 4 } accompaniment-meter
    block-chord-voice 1array bass-staff 1array <score>
    f4 >>tonic "major" >>mode { 4 4 } >>time
] with-tuning ] with-tonic
```

次に「夜の窓辺」である。調号は終始フラット1つで、
中間部（9–16小節）はニ短調だが調号変更はない。
単一調（ヘ長調）で読むと中間部は vi 中心の読みになり、
12小節のイ長和音は V/vi と読める。キー区間を明示して
9–16小節をニ短調で読むと、同じ場所が i–VI–i–V と
主調の言葉になる。どちらが正しいかではなく、転調を
宣言するかしないかで読みが変わる、という実例である。

```factor-music variant=roman/night tempo=56 note="夜の窓辺（完成形）"
<< "examples/night-piece.factor" run-file >>
"piece" "night-piece" lookup-word execute( -- score )
```

チェック表のローマ数字は単一調の読みである。
通過音のスライスは小節レベルの代表和音に畳まれるが、
旋律の経過音が作る短い和音（2小節目の ii42 など）は
残ることがある。確信度と非和声音の内訳は
`roman-summary` が出す。

```factor-music-check
<< "examples/night-piece.factor" run-file >>
"piece" "night-piece" lookup-word execute( -- score )
```

最後に BWV 244 コラールである。楽譜の主音文脈は
調律の都合で平行長調のヘ長調だが、曲はニ短調なので、
ニ短調を明示して読む。フレーズ終わりのフェルマータが
終止判定の境界になる。

```factor-music-check
<< "examples/bach-chorale-notation.factor" run-file >>
"piece" "bach-chorale.notation" lookup-word
execute( -- score ) clone d4 >>tonic "minor" >>mode
```

生成は `python3 tools/factor-music-md.py examples/roman.md -o roman.html`。
判定の内訳と往復の実測は `examples/roman-demo.factor` が出す。
