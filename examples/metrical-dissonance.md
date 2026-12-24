---
title: 拍節的不協和 — グルーピング型と転位型
date: 2026-12-24
revised: 2026-12-24
note: music.notation.metrical の実例（OMT2拡張7）
history:
- 2026-12-24: OMT2拡張7として拍節的不協和の判定を実装
---

# 拍節的不協和

記譜された拍子の上に、別の周期の層が重なると
拍節的不協和になる（Krebs、Open Music Theory v2）。
周期の比が整数でないものがグルーピング型
（3対2、3対4、4/4の中の3拍オスティナート）、
同じ周期が位相だけずれたものが転位型である。

`music.notation.metrical` は声部ごとの発音位置から
等間隔の連なり（4音以上）を層として推定し、
層同士と、周期2拍以上の層については記譜拍子との
関係を報告する。再一致周期は有理数の最小公倍数で
正確に出る。変化に富むリズムは層を作らず、何も
報告しない。知覚されるグルーピングを推測しない
ための、意図的に狭い推定である。

## 3対2（グルーピング型）

四分音符の層（周期1）と付点四分音符の層（周期3/2）。
再一致は3拍ごとである。

```factor-music tempo=96 note="3対2"
[ c5 q , d5 q , e5 q , f5 q , barline ,
  g5 q , a5 q , g5 q , f5 q , barline ,
  e5 q , d5 q , c5 q , d5 q , ] voice 1array treble-staff
[ c4 q. , e4 q. , barline , g4 q. , e4 q. , barline ,
  c4 q. , e4 q. , g4 q. , ] voice 1array bass-staff
2array piano-staff 1array <score> c4 >>tonic { 4 4 } >>time
```

## ヘミオラ（3/4の中の二分音符層）

二分音符の層（周期2）が3/4の小節（周期3）と衝突し、
6拍で再一致する。

```factor-music tempo=96 note="ヘミオラ"
[ c5 h , d5 q , barline , e5 h , d5 q , barline ,
  c5 h , d5 q , barline , e5 h , d5 q , ] voice
  1array treble-staff
[ c4 h , e4 h , barline , g4 h , e4 h , barline ,
  c4 h , e4 h , barline , g4 h , e4 h , ] voice
  1array bass-staff
2array piano-staff 1array <score> c4 >>tonic { 3 4 } >>time
```

## 転位型

同じ二分音符周期が四分音符分ずれた層。

```factor-music tempo=96 note="転位型"
[ c5 h , d5 h , barline , e5 h , d5 h , barline ,
  c5 h , d5 h , ] voice 1array treble-staff
[ r q , c4 h , e4 q , barline , r q , g4 h , e4 q ,
  barline , r q , c4 h , e4 q , ] voice 1array bass-staff
2array piano-staff 1array <score> c4 >>tonic { 4 4 } >>time
```
