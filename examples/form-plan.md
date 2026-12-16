---
title: 形式の骨格生成 — 同じ動機の三部形式・ロンド・ソナタ
date: 2026-12-16
revised: 2026-12-16
note: music.notation.form-plan の実例
history:
- 2026-12-16: 形式骨格から三形式を実現して比較
---

# 形式の骨格生成

セクションの役割・小節配分・主調に対する調関係・終止型・
フレーズ構造を持つ骨格から曲の形を作る
`music.notation.form-plan` の実例である。動機は
「夜の窓辺」冒頭の4小節、ヘ長調・3/4・septimal 調律で
固定し、形式だけを差し替える。ラベルで切り替えて
聴き比べられる。

各セクションは和声骨格を持ち、最後の2小節が終止
（完全 V–I、半 I–V、偽 V–vi、変格 IV–I）を述べる。
伴奏はその骨格全体に oom-pah を掛けたもので、
セクション頭には調号変更とリハーサルマークが入る。
動機はセクション調へ厳格移調されるので、主調へ戻る
リフレインは動機そのものである。調律は主調アンカーで
解決し、セクション調へ再アンカーしない。属調の
セクションでも音の同一性が保たれる代わり、属七は
主調のコンマ配置のままである。

三部形式は A（ヘ長調、完全終止）–B（ニ短調、半終止）–
A'。ロンドはリフレインとエピソード（属調、次に
下中音調）の交替。ソナタは提示部の第二主題が属調、
再現部では主調に戻り、展開部は下中音調に置かれる。
骨格の一覧は `plan-summary` が出す。

```factor-music variant=form/ternary tempo=56 note="三部形式 ABA（12小節）"
: motive ( -- voice )
    [ a4 q pp , c5 h , barline ,
      bes4 q , a4 q , g4 q , barline ,
      a4 q , f4 q , a4 q , barline ,
      c5 h. , ] voice ;
: plan ( -- plan )
    f4 "major" { 4 4 4 } ternary-plan
    { 3 4 } plan-meter 56 plan-tempo "septimal" plan-tuning ;
f4 [ septimal-tuning [ plan motive "oom-pah" plan-realize ] with-tuning ] with-tonic
```

```factor-music variant=form/rondo tempo=56 note="ロンド ABACA（20小節）"
: motive ( -- voice )
    [ a4 q pp , c5 h , barline ,
      bes4 q , a4 q , g4 q , barline ,
      a4 q , f4 q , a4 q , barline ,
      c5 h. , ] voice ;
: plan ( -- plan )
    f4 "major" { 4 4 4 4 4 } rondo-plan
    { 3 4 } plan-meter 56 plan-tempo "septimal" plan-tuning ;
f4 [ septimal-tuning [ plan motive "oom-pah" plan-realize ] with-tuning ] with-tonic
```

```factor-music variant=form/sonata tempo=56 note="ソナタ形式（20小節）"
: motive ( -- voice )
    [ a4 q pp , c5 h , barline ,
      bes4 q , a4 q , g4 q , barline ,
      a4 q , f4 q , a4 q , barline ,
      c5 h. , ] voice ;
: plan ( -- plan )
    f4 "major" { 4 4 4 4 4 } sonata-plan
    { 3 4 } plan-meter 56 plan-tempo "septimal" plan-tuning ;
f4 [ septimal-tuning [ plan motive "oom-pah" plan-realize ] with-tuning ] with-tonic
```

三部形式の和声・純正律チェックである。生成は点検を
通すためのものではなく、骨格を速く並べて耳と
チェックで選ぶためのものである。

```factor-music-check
: motive ( -- voice )
    [ a4 q pp , c5 h , barline ,
      bes4 q , a4 q , g4 q , barline ,
      a4 q , f4 q , a4 q , barline ,
      c5 h. , ] voice ;
: plan ( -- plan )
    f4 "major" { 4 4 4 } ternary-plan
    { 3 4 } plan-meter 56 plan-tempo "septimal" plan-tuning ;
f4 [ septimal-tuning [ plan motive "oom-pah" plan-realize ] with-tuning ] with-tonic
```

調律表ごとの分析（三部形式）である。

```factor-music-analysis
: motive ( -- voice )
    [ a4 q pp , c5 h , barline ,
      bes4 q , a4 q , g4 q , barline ,
      a4 q , f4 q , a4 q , barline ,
      c5 h. , ] voice ;
: plan ( -- plan )
    f4 "major" { 4 4 4 } ternary-plan
    { 3 4 } plan-meter 56 plan-tempo "septimal" plan-tuning ;
f4 [ septimal-tuning [ plan motive "oom-pah" plan-realize ] with-tuning ] with-tonic
```
