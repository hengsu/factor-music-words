---
title: 動機展開 — 候補生成と順位付け
date: 2026-12-15
revised: 2026-12-15
note: music.notation.develop の実例。候補を生成し、推敲ループで聴き比べる
history:
- 2026-12-15: 動機展開の候補26件を生成し、5案を比較表示
---

# 動機展開 — 候補生成と順位付け

作曲ノートの動機（二小節、ハ長調）に対して、
`music.notation.develop` が展開の候補を26件生成し、
和声（主音三和音）への純正律の適合、音域、跳躍、
旋律の向きの保存、長さから決まる罰点で順位付けする。
罰点の内訳はすべて候補の metrics に出るので、
順位は判断ではなく並べ替えの補助である。

実測の上位は、付点リズム（-0.36）、原案（-0.13）、
装飾付き（-0.13）、2度下への音階移調（0.01）、
逆付点リズム（0.09）だった。厳密反転は調を離れるため
最下位（16.98）である。下では原案と、順位は中位でも
展開として面白い案（属調方向の移調、模倣、反復進行）を
並べて聴き比べる。各ブロックは候補生成をその場で
実行して、ラベルで案を取り出している。

```factor-music variant=develop/original tempo=96 note="原案。罰点 -0.13"
: motive ( -- voice )
    [ c5 q , e5 , g5 , e5 , barline ,
      a5 q , g5 , e5 , d5 , ] voice ;
motive motive-candidates
[ label>> "original" = ] find nip score>>
```

```factor-music variant=develop/dotted tempo=96 note="付点リズム。罰点 -0.36 で首位"
: motive ( -- voice )
    [ c5 q , e5 , g5 , e5 , barline ,
      a5 q , g5 , e5 , d5 , ] voice ;
motive motive-candidates
[ label>> "dotted rhythm" = ] find nip score>>
```

```factor-music variant=develop/degree-plus-2 tempo=96 note="2度上への音階移調。罰点 0.14"
: motive ( -- voice )
    [ c5 q , e5 , g5 , e5 , barline ,
      a5 q , g5 , e5 , d5 , ] voice ;
motive motive-candidates
[ label>> "degree +2" = ] find nip score>>
```

```factor-music variant=develop/imitation tempo=96 note="5度上、一小節遅れの模倣。罰点 3.92"
: motive ( -- voice )
    [ c5 q , e5 , g5 , e5 , barline ,
      a5 q , g5 , e5 , d5 , ] voice ;
motive motive-candidates
[ label>> "imitation at the fifth" = ] find nip score>>
```

```factor-music variant=develop/sequence tempo=96 note="1度ずつ上がる反復進行、三回。罰点 15.11"
: motive ( -- voice )
    [ c5 q , e5 , g5 , e5 , barline ,
      a5 q , g5 , e5 , d5 , ] voice ;
motive motive-candidates
[ label>> "sequence up" = ] find nip score>>
```

## 聴き比べのメモ

[[variant:develop/dotted]]が首位なのは、音高が原案と
同じで和声適合が変わらず、推進力だけが増すためで、
順位付けの理屈と耳が一致する。[[variant:develop/imitation]]と
[[variant:develop/sequence]]は長さと音域の罰点で下位だが、
展開の材料としてはむしろこちらが本命である。罰点は
「原案に近い順」であって「面白い順」ではないことを、
この並びが示している。

生成方法:

```
python3 tools/factor-music-md.py examples/motive-development.md -o motive-development.html
```
