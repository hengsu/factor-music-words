---
title: 非和声音の運動分類 — なぜその音が外れているか
date: 2026-12-17
revised: 2026-12-17
note: music.notation.nonchord と roman・harmony への統合の実例
history:
- 2026-12-17: OMT2拡張1として分類・採点割引・未解決指摘を実装
---

# 非和声音の運動分類

和音から外れた音は、音そのものではなく「どう来て、どう
去るか」で分類する（Open Music Theory v2 の非和声音の節）。
`music.notation.nonchord` は接近と離脱の運動
（順次／跳躍／静止と方向）と拍の強弱から8種を判定する。

| 種類 | 接近 | 離脱 | 例 |
|---|---|---|---|
| 経過音 PT | 順次 | 順次（同方向） | E–D–C |
| 刺繍音 NT | 順次 | 順次（逆方向） | E–D–E |
| 倚音 APP | 跳躍 | 順次（逆方向） | A–F–E（強拍） |
| 逸音 ESC | 順次 | 跳躍（逆方向） | E–D–G |
| 掛留音 SUS | 静止（準備） | 順次下行 | F–F–E |
| 遅延音 RET | 静止 | 順次上行 | D–D–E |
| 先行音 ANT | 順次等 | 静止 | 次の和音の音が早く来る |
| 保続音 PED | 静止 | 静止 | 和声が変わっても残る |

強拍／弱拍は拍子の拍に乗っているかで決まる（3/4 の2拍目も
強拍、細分は弱拍）。分類には解決先への正確な比が付く。
経過音 D から C への解決は調律表次第で 9/10 にも 8/9 にも
なり、平均律の理論では書けない情報である。

まず経過音と刺繍音である。ハ長調の主和音の上で旋律が
E–D–C と降り、次小節で E–D–E と戻る。D はどちらも
非和声音だが、運動が違う。

```factor-music variant=nonchord/pt-nt tempo=72 note="経過音と刺繍音"
:: satb ( s a t b -- score )
    s 1array treble-staff a 1array treble-staff
    t 1array bass-staff b 1array bass-staff
    4array choir-group 1array <score> c4 >>tonic
    "major" >>mode { 4 4 } >>time ;
[ e5 q , d5 q , c5 h , barline ,
  e5 q , d5 q , e5 h , ] voice
[ e4 w , barline , e4 w , ] voice
[ c4 w , barline , c4 w , ] voice
[ c3 w , barline , c3 w , ] voice satb
```

チェック表の下のローマ数字は I のままで、D を含むだけの
和音へは引かれない。候補採点では、候補和音の装飾と
分類できた非和声音は弱拍1・強拍2に割り引かれる
（説明できない非和声音は4）。`roman-summary` の説明文では
残差が「非和声音 D5（経過音 PT、強拍、C5へ解決 比9/10）」
と名指しされる。

```factor-music-check
:: satb ( s a t b -- score )
    s 1array treble-staff a 1array treble-staff
    t 1array bass-staff b 1array bass-staff
    4array choir-group 1array <score> c4 >>tonic
    "major" >>mode { 4 4 } >>time ;
[ e5 q , d5 q , c5 h , barline ,
  e5 q , d5 q , e5 h , ] voice
[ e4 w , barline , e4 w , ] voice
[ c4 w , barline , c4 w , ] voice
[ c3 w , barline , c3 w , ] voice satb
```

次に倚音と逸音である。A から F へ跳躍して強拍に乗り、
E へ順次で解決するのが倚音、E–D と順次で降りて G へ
跳躍で去るのが逸音である。

```factor-music variant=nonchord/app-esc tempo=72 note="倚音と逸音"
:: satb ( s a t b -- score )
    s 1array treble-staff a 1array treble-staff
    t 1array bass-staff b 1array bass-staff
    4array choir-group 1array <score> c4 >>tonic
    "major" >>mode { 4 4 } >>time ;
[ a4 q , f5 q , e5 h , barline ,
  e5 q , d5 q , g5 h , ] voice
[ e4 w , barline , e4 w , ] voice
[ g3 w , barline , g3 w , ] voice
[ c3 w , barline , c3 w , ] voice satb
```

掛留音は準備―掛留―解決の三相である。F がヘ長調の和音で
準備され、バスが C に移っても残って強拍の4度になり、
E へ降りて解決する。

```factor-music variant=nonchord/sus tempo=72 note="掛留音 4–3 の解決"
:: satb ( s a t b -- score )
    s 1array treble-staff a 1array treble-staff
    t 1array bass-staff b 1array bass-staff
    4array choir-group 1array <score> c4 >>tonic
    "major" >>mode { 4 4 } >>time ;
[ f4 h , f4 q , e4 q , ] voice
[ a3 h , e4 h , ] voice
[ c4 h , g3 h , ] voice
[ f2 h , c3 h , ] voice satb
```

同じ掛留が跳躍で去ると、和声チェックが
`unresolved-suspension` として指摘する。指摘の条件は
意図的に狭い：和声自体が変わり、バスがその三度・五度で
根音と確定し、強拍の4度・9度である場合だけである。
バス上の4度は第2転回の和声音であることも多く、
検証曲（BWV 244 コラール、夜の窓辺、野ばら）では
この条件で未解決の掛留・倚音とも0件だった。
未解決の掛留・倚音は roman の残差にも名指しされるが、
採点の割引は受けない。

```factor-music-check
:: satb ( s a t b -- score )
    s 1array treble-staff a 1array treble-staff
    t 1array bass-staff b 1array bass-staff
    4array choir-group 1array <score> c4 >>tonic
    "major" >>mode { 4 4 } >>time ;
[ f4 h , f4 q , c5 q , ] voice
[ a3 h , e4 h , ] voice
[ c4 h , g3 h , ] voice
[ f2 h , c3 h , ] voice satb
```

最後に、分類と文脈平滑化が直した実例の型である。
ヘ長調の主和音の間に根音のない A–C だけのスライスが
3つ並ぶ。単独では iii と読めるが、前後の主和音の
部分集合として読む平滑化を不動点まで繰り返すと、
中央も含めてすべて I6 になる（夜の窓辺17小節で
実際に iii と誤読していた箇所）。平滑化は各スライス
最大1回だけ移動する。無印で繰り返すと、平滑化済みの
スライスが反対側の隣に奪い返されて振動するためである。

```factor-music variant=nonchord/rootless tempo=72 note="根音なし主和音の連続"
[ a4 w , barline , a4 w , barline , a4 w , barline ,
  a4 w , barline , a4 w , ] voice
1array treble-staff
[ f2 w , barline , [ a2 , c3 , ] cmn-raw chord w ,
  barline , [ a2 , c3 , ] cmn-raw chord w , barline ,
  [ a2 , c3 , ] cmn-raw chord w , barline ,
  f2 w , ] voice
1array bass-staff
2array piano-staff 1array <score> f4 >>tonic
"major" >>mode { 4 4 } >>time
```

```factor-music-check
[ a4 w , barline , a4 w , barline , a4 w , barline ,
  a4 w , barline , a4 w , ] voice
1array treble-staff
[ f2 w , barline , [ a2 , c3 , ] cmn-raw chord w ,
  barline , [ a2 , c3 , ] cmn-raw chord w , barline ,
  [ a2 , c3 , ] cmn-raw chord w , barline ,
  f2 w , ] voice
1array bass-staff
2array piano-staff 1array <score> f4 >>tonic
"major" >>mode { 4 4 } >>time
```

生成は `python3 tools/factor-music-md.py examples/nonchord.md -o nonchord.html`。
分類の単体テストは `music/notation/nonchord/nonchord-tests.factor`
（全8種、強拍／弱拍、解決比、装飾判定）。
