---
title: 増六和音と共通音和音 — 根音のない和音を文脈で読む
date: 2026-12-17
revised: 2026-12-17
note: music.notation.roman の It+6/Fr+6/Ger+6/CT°7/CT+6 と純正律セント差の実例
history:
- 2026-12-17: OMT2拡張2として特殊和音の文脈判定・入力トークン・セント報告を実装
---

# 増六和音と共通音和音

増六和音には根音がない（Open Music Theory v2 の増六和音の節）。
同一性は構成音集合ではなく、↓^6 と ↑^4 が外側へ開いて
^5 へ解決することで決まる。内声の違いで種類が決まる。

| 種類 | 構成（度数） | ハ調 | 解決先 |
|---|---|---|---|
| イタリア It+6 | ↓^6, ^1, ↑^4 | A♭–C–F♯ | V（または終止的6/4） |
| フランス Fr+6 | ↓^6, ^1, ^2, ↑^4 | A♭–C–D–F♯ | V（または終止的6/4） |
| ドイツ Ger+6 | ↓^6, ^1, ↓^3, ↑^4 | A♭–C–E♭–F♯ | V（または終止的6/4） |
| 共通音増六 CT+6 | Ger+6 と同じ音集合 | A♭–C–E♭–F♯ | 前後同一の主和音を装飾 |
| 共通音減七 CT°7 | 根音, ↓3, ↓5, 6（装飾先の根音上） | C–E♭–G♭–A | 前後同一の I（または V）を装飾 |

`music.notation.roman` はこれを二次属和音と同じ文脈パスで読む。
綴りの度数集合が型に一致し、かつ文脈（次が属機能和音、または
V へ進む終止的6/4。前後が同一和音なら共通音和音）が揃った
場合だけ特殊ラベルを与える。型だけあって文脈のない和音は
通常の数字のまま残り、説明文に理由が付く。綴りが区別するので、
G♭ と書かれた ♭VI7 は V へ解決しても Ger+6 とは読まれない。

まず四声の実例である。ハ短調で i–Ger+6–i64–V–i。
Ger+6 の ↓^3（E♭）と ^1（C）を保ったままバスだけ
↓^6（A♭）から ^5（G）へ移るのが終止的6/4 で、
そこから E♭→D、C→B と降りて V になる。

```factor-music variant=aug6/cadential tempo=60 note="i–Ger+6–i64–V–i（ハ短調）"
:: satb ( s a t b -- score )
    s 1array treble-staff a 1array treble-staff
    t 1array bass-staff b 1array bass-staff
    4array choir-group 1array <score> c4 >>tonic
    "minor" >>mode { 4 4 } >>time ;
[ ees4 w , barline , ees4 w , barline , ees4 w , barline ,
  d4 w , barline , ees4 w , ] voice
[ c4 w , barline , c4 w , barline , c4 w , barline ,
  b3 w , barline , c4 w , ] voice
[ g3 w , barline , fis3 w , barline , g3 w , barline ,
  g3 w , barline , g3 w , ] voice
[ c3 w , barline , aes2 w , barline , g2 w , barline ,
  g2 w , barline , c3 w , ] voice satb
```

チェック表の下のローマ数字は i Ger+6 i64 V i と読める。
Ger+6 の説明文には増六度の比とセントが付く（後述）。

```factor-music-check
:: satb ( s a t b -- score )
    s 1array treble-staff a 1array treble-staff
    t 1array bass-staff b 1array bass-staff
    4array choir-group 1array <score> c4 >>tonic
    "minor" >>mode { 4 4 } >>time ;
[ ees4 w , barline , ees4 w , barline , ees4 w , barline ,
  d4 w , barline , ees4 w , ] voice
[ c4 w , barline , c4 w , barline , c4 w , barline ,
  b3 w , barline , c4 w , ] voice
[ g3 w , barline , fis3 w , barline , g3 w , barline ,
  g3 w , barline , g3 w , ] voice
[ c3 w , barline , aes2 w , barline , g2 w , barline ,
  g2 w , barline , c3 w , ] voice satb
```

終止的6/4 を挟む理由は声部連結にある。Ger+6 から V へ
直接つなぐと、↓^6–↓^3 の完全五度（A♭–E♭）が
^5–^2 の完全五度（G–D）へ平行する。`music.notation.harmony`
の平行五度指摘は、この形を Ger+6 → V として名指しし、
終止的6/4 を挟む定石を添える。

```factor-music-check
:: satb ( s a t b -- score )
    s 1array treble-staff a 1array treble-staff
    t 1array bass-staff b 1array bass-staff
    4array choir-group 1array <score> c4 >>tonic
    "major" >>mode { 4 4 } >>time ;
[ fis4 w , barline , g4 w , barline , e4 w , ] voice
[ c4 w , barline , b3 w , barline , c4 w , ] voice
[ ees3 w , barline , d3 w , barline , e3 w , ] voice
[ aes2 w , barline , g2 w , barline , c3 w , ] voice satb
```

入力側は進行文字列に `It+6` `Fr+6` `Ger+6` `CT+6`
`CT°7`（ASCII では `CTdim7`、属和音の装飾は `CT°7/V`）と
書ける。伴奏の質 `italian-sixth` `french-sixth`
`german-sixth` `common-tone-augmented-sixth`
`common-tone-diminished7` になり、骨格を読み戻すと
同じラベルが返る（特殊ラベルには進行内の文脈が要る）。

```factor-music variant=aug6/skeleton tempo=60 compare=triadic,septimal,meantone note="N6–Ger+6–I64–V–I の骨格実現、調律表比較"
c4 [ triadic-tuning [
    "N6 Ger+6 I64 V I" c3 "major" roman>skeleton
    <accompaniment-options> { 4 4 } accompaniment-meter
    block-chord-voice 1array bass-staff 1array <score>
    c4 >>tonic "major" >>mode { 4 4 } >>time
    "N6-Ger+6-I64-V-I" score-title
] with-tuning ] with-tonic
```

```factor-music-check
c4 [ triadic-tuning [
    "N6 Ger+6 I64 V I" c3 "major" roman>skeleton
    <accompaniment-options> { 4 4 } accompaniment-meter
    block-chord-voice 1array bass-staff 1array <score>
    c4 >>tonic "major" >>mode { 4 4 } >>time
] with-tuning ] with-tonic
```

ここが比モデルの本題である。Ger+6 と異名同音の属七
（A♭7）は平均律では同一だが、比では別物である。
↓^6–↑^4 の増六度と ↓^6–↓^7 の短七度は、調律表ごとに
次のように分かれる（`augmented-sixth-ratio` と
`enharmonic-seventh-ratio` の実測。セントは四捨五入）。

| 調律表 | 増六度 ↓^6–↑^4 | 短七度 ↓^6–↓^7 | 差 |
|---|---|---|---|
| triadic | 225/128、977セント | 16/9、996セント | 20セント |
| fifth-chain | 225/128、977セント | 16/9、996セント | 20セント |
| septimal | 7/4、969セント | 25/14、1004セント | 35セント |
| meantone | 966セント | 1007セント | 41セント |
| 平均律 | 1000セント | 1000セント | 0 |

「外へ開く」牽引の幅が調律表で変わる。septimal では
↑^4 が 7/5 になる分だけ増六度が狭く、属七として読めば
7/4 の倍音七度に閉じる側と開く側の差が最も大きい。
上の骨格実現の調律表比較で、Ger+6 の響きの幅の違いを
聞き比べられる。分析の説明文も、楽譜の `tuning-name`
（なければ現在の調律文脈）で比とセントを報告する。

共通音和音は同じ音集合でも機能が装飾である。
I–CT°7–I では主和音の根音 C が残り、他声部が
刺繍音的に往復する。I–CT+6–I はドイツ増六の音集合が
主和音の装飾として働く例で、前後が同一和音であることが
判定条件になる。

```factor-music variant=aug6/common-tone tempo=60 note="I–CT°7–I–CT+6–I の骨格実現"
c4 [ triadic-tuning [
    "I CT°7 I CT+6 I" c3 "major" roman>skeleton
    <accompaniment-options> { 4 4 } accompaniment-meter
    block-chord-voice 1array bass-staff 1array <score>
    c4 >>tonic "major" >>mode { 4 4 } >>time
    "I-CT-I-CT-I" score-title
] with-tuning ] with-tonic
```

```factor-music-check
c4 [ triadic-tuning [
    "I CT°7 I CT+6 I" c3 "major" roman>skeleton
    <accompaniment-options> { 4 4 } accompaniment-meter
    block-chord-voice 1array bass-staff 1array <score>
    c4 >>tonic "major" >>mode { 4 4 } >>time
] with-tuning ] with-tonic
```

制限も明記する。型照合は綴り音級集合の完全一致なので、
Ger+6 の上に装飾音が乗ったスライスは特殊ラベルにならない
（非和声音分類との統合は将来課題）。文脈のない特殊形は
通常数字のまま理由を説明文に付ける。CT+6 は主和音の
装飾だけ、CT°7 の前後は I か V だけを読む。スイス増六
（↓^6, ^1, ↑^2, ↑^4）は入れていない。転回形でも
ラベルは Ger+6 等のままで、バス位置は inversion
スロットに残る。

生成は `python3 tools/factor-music-md.py examples/augmented-sixth.md -o augmented-sixth.html`。
単体テストは `music/notation/roman/roman-tests.factor`
（往復、♭VI7 の誤読なし、文脈なしの形、セント実測）、
`music/notation/harmony/harmony-tests.factor`
（Ger+6→V の平行五度と終止的6/4 での解消）。
