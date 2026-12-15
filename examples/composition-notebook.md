---
title: 作曲ノート — 動機の推敲
date: 2026-12-15
revised: 2026-12-15
note: 推敲ループの試作。案を並べて聴き比べる
history:
- 2026-12-15: 動機の初稿と、反転案・リズム案を追加
---

# 作曲ノート — 動機の推敲

短い動機を一つ作り、案を並べて聴き比べるためのノートである。
下の三つのブロックは同じ箇所の三案で、ラベルを押すと
楽譜と再生が切り替わる。印刷すると全案が並ぶ。

動機はハ長調、4/4、二小節。[[bar:1]]で上昇して
[[bar:2]]で下降して閉じる、という素朴な弧である。

```factor-music variant=motive/original tempo=96 date=2026-12-15 note="初稿。上昇して下降する弧"
: motive ( -- voice )
    [ c5 q , e5 , g5 , e5 , barline ,
      a5 q , g5 , e5 , d5 , ] voice ;
motive 1array treble-staff 1array <score>
{ 4 4 } >>time "Motive" score-title
```

```factor-music variant=motive/inversion tempo=96 date=2026-12-15 note="e5 を軸に音階反転"
: motive ( -- voice )
    [ c5 q , e5 , g5 , e5 , barline ,
      a5 q , g5 , e5 , d5 , ] voice ;
motive 37 diatonic-invert-voice
1array treble-staff 1array <score>
{ 4 4 } >>time "Motive inverted" score-title
```

```factor-music variant=motive/rhythm tempo=96 date=2026-12-15 note="同じ音高、付点と八分で跳ねさせる"
[ c5 q. , e5 e , g5 q , e5 , barline ,
  a5 e , g5 e , e5 q , d5 h , ] voice
1array treble-staff 1array <score>
{ 4 4 } >>time "Motive rhythm" score-title
```

## 聴き比べのメモ

[[variant:motive/inversion]]は弧が逆向きになり、
[[bar:2]]の閉じ方が弱くなる代わりに、次のフレーズへの
問いかけとしては使えそうである。[[variant:motive/rhythm]]は
音高が同じでも推進力が増す。次は、反転案を属調へ
移調した案と、原案の後半だけを差し替えた案を足す。

生成方法:

```
python3 tools/factor-music-md.py examples/composition-notebook.md -o composition-notebook.html
```
