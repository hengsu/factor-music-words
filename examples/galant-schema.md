---
title: ガラント・スキーマ連鎖 — 型としての保存と音響のずれ
date: 2026-12-17
revised: 2026-12-17
note: music.notation.schema の22スキーマ、連鎖、form-plan充填、純正律偏差の実例
history:
- 2026-12-17: OMT2拡張3としてスキーマ表・実現・連鎖・偏差報告を実装
---

# ガラント・スキーマ連鎖

ガラント・スキーマは、旋律の度数列＋低音の度数列＋拍の
強弱配置（S=強、W=弱）で定義される定型である
（Open Music Theory v2 のガラント・スキーマの部）。
実現（装飾・音域・音色）は自由で、原型は抽象的に存在する。
`music.notation.schema` はこれをデータ表として持ち、
2声部への実現、連鎖による文の組み立て、伴奏用の和声骨格、
そして純正律での偏差報告までを担う。

収録は22型である。度数は主音からの度数で、♭・♯は
長音階に対する絶対的な変化（Monte の ♭7・♭6、Fonte の
♯1、Indugio・Monte・Converging Cadence の ♯4）を示す。
無印の度数は調に順応し、短調では3・6が下がるが、
7は導音として自然のままである。和声は意図した進行で、
長調のものを示す（短調では i・iv・VI 等に置き換わる）。

| 機能 | スキーマ | 旋律 | 低音 | 拍 | 和声 |
|---|---|---|---|---|---|
| opening | Romanesca | 1–5–1–1 | 1–7–6–3 | SWSW | I V6 vi I6 |
| opening | Do-Re-Mi | 1–2–3 | 1–7–1 | SWS | I V6 I |
| opening | Sol-Fa-Mi | 5–4–4–3 | 1–2–7–1 | WSWS | I ii V65 I |
| opening | Meyer | 1–7–4–3 | 1–2–7–1 | WSWS | I V43 V65 I |
| opening | Aprile | 1–7–2–1 | 1–2–7–1 | SWSW | I V43 V65 I |
| opening | Jupiter | 1–2–4–3 | 1–7–5–1 | SWSW | I V65 V7 I |
| opening | Pastorella | 3–2–4–3 | 1–5–5–1 | SWSW | I V V7 I |
| responding | Prinner | 6–5–4–3 | 4–3–2–1 | SWSW | IV I6 ii I |
| connecting | Modulating Prinner | 3–2–1–7 | 1–7–6–5 | SWSW | I V6 vi V6 |
| connecting | Fonte | 5–4–4–3 | ♯1–2–7–1 | WSWS | V65/ii ii V65 I |
| connecting | Monte | 1-♭7–♭6–2-1–7 | 3–4–♯4–5 | SWSW | I6 iv V6/V V6 |
| connecting | Ponte | 5–7–2 | 5–5–5 | SWS | V V V |
| pre-cadential | Fenaroli | 4–3–7–1 | 7–1–2–3 | SWSW | V65 I V43 I6 |
| pre-cadential | Indugio | 2–4–6–1–7 | 4–4–4–♯4–5 | SWSWS | ii6 IV IV vii°/V V6 |
| pre-cadential | Passo Indietro | 7–1 | 4–3 | SW | V42 I6 |
| pre-cadential | Comma | 4–3 | 7–1 | WS | V65 I |
| pre-cadential | Converging Cadence | 3–2–1–7 | 3–4–♯4–5 | WSWS | I6 ii6 vii°/V V6 |
| cadential | Cadenza Semplice | 1–2–2–1 | 3–4–5–1 | SWSW | I6 ii6 V I |
| cadential | Cadenza Composta | 1–2–3–2–1 | 3–4–5–5–1 | SWSWS | I6 ii6 I64 V I |
| cadential | Cadenza Doppia | 4–3–2–1 | 5–5–5–1 | SWSW | V7 I64 V I |
| cadential | Deceptive Cadence | 1–2–2–1 | 3–4–5–6 | SWSW | I6 ii6 V vi |
| post-cadential | Quiescenza | ♭7–6–7–1 | 1–1–1–1 | SWSW | I7 vi6 IM7 I |

Monte の旋律は6音・低音は4音なので、1段目と3段目の
旋律を四分音符2つに割って4段に収めた。Ponte と
Quiescenza の保続低音、Cadenza Doppia の 5…1 は段ごとに
書き下している。1段は4/4の二分音符で、弱拍始まり
（Meyer、Sol-Fa-Mi、Fonte、Comma、Converging Cadence）は
半小節の弱起になり、奇数段の型は最終段が全音符に伸びる。

全22型を長調・短調で実現し、validate と harmony-check の
error が0であること、和声骨格を `skeleton>roman-labels` で
読み戻すと意図した進行と一致することをテストで確認している。
2声部だけでは和声は一意に決まらない（根音のないスライスは
vii° 等に読まれる）ので、進行の読み戻しは骨格側で行うのが
正しい使い方である。

教科書的な文、Romanesca → Prinner → Monte → Ponte →
Cadenza Semplice の連鎖である。調律表を切り替えて
聴き比べられる。

```factor-music variant=schema/chain-major tempo=72 compare=triadic,fifth-chain,septimal,meantone note="Romanesca–Prinner–Monte–Ponte–Cadenza（ハ長調、調律表比較）"
c4 [ triadic-tuning [
    { "romanesca" "prinner" "monte" "ponte"
      "cadenza-semplice" }
    c4 "major" schema-chain-score
    "galant-chain-major" score-title
] with-tuning ] with-tonic
```

```factor-music variant=schema/chain-minor tempo=72 compare=triadic,fifth-chain,septimal,meantone note="同じ連鎖（ハ短調、調律表比較）"
c4 [ triadic-tuning [
    { "romanesca" "prinner" "monte" "ponte"
      "cadenza-semplice" }
    c4 "minor" schema-chain-score
    "galant-chain-minor" score-title
] with-tuning ] with-tonic
```

```factor-music-check
{ "romanesca" "prinner" "monte" "ponte"
  "cadenza-semplice" }
c4 "major" schema-chain-score
```

骨格は伴奏へ渡せる。Prinner の旋律に、骨格から生成した
アルベルティ伴奏を重ねた例である。

```factor-music variant=schema/prinner-accompaniment tempo=72 note="Prinner 旋律＋骨格からのアルベルティ伴奏（ハ長調）"
c4 [ triadic-tuning [ [let
    "prinner" schema-by-name :> schema
    schema c4 "major" schema-realize first 1array
    treble-staff
    schema c4 "major" schema>skeleton
    <accompaniment-options> alberti-voice 1array
    bass-staff 2array piano-staff 1array <score>
    c4 >>tonic "major" >>mode { 4 4 } >>time
    "prinner-accompaniment" score-title ]
] with-tuning ] with-tonic
```

形式の骨格（`music.notation.form-plan`）のセクション充填にも
使える。動機反復の代替として、各セクションをその調での
スキーマ連鎖で満たす。頭部は Prinner → Monte → Fonte →
Romanesca → Modulating Prinner の循環で、閉じはセクションの
終止型が選ぶ（完全終止は Cadenza Semplice、半終止は
V6 で閉じる Modulating Prinner、偽終止は Deceptive Cadence、
変格は Prinner）。Prinner を頭に置くのは、主音八度で閉じた
セクションの次に Romanesca の冒頭八度が来ると平行八度に
なるためである。

```factor-music variant=schema/form-ternary tempo=72 note="三部形式をスキーマ充填で（ヘ長調 3/4、septimal）"
f4 [ septimal-tuning [
    f4 "major" { 4 4 4 } ternary-plan
    { 3 4 } plan-meter 72 plan-tempo "septimal" plan-tuning
    plan-realize/schema
    "ternary-schema" score-title
] with-tuning ] with-tonic
```

```factor-music-check
f4 [ septimal-tuning [
    f4 "major" { 4 4 4 } ternary-plan
    { 3 4 } plan-meter "septimal" plan-tuning
    plan-realize/schema
] with-tuning ] with-tonic
```

ここが比モデルの本題である。型は律法に依存しないが、
響きは依存する。Prinner の平行六度連鎖や Romanesca の
下行五度は、各同時音が一度に純正に閉じることを要求し、
主音に固定した調律表ではコンマの置き場所がどこかに
寄る。`schema-ji-report-of` / `schema-chain-ji-report` は
実現結果について、調律表ごとの平均偏差（analysis の
持続時間重み付き平均、セント）、段ごとにバスへ
再アンカーしたときの偏差と吸収量、そして当時の
ミーントーンとの比較を報告する。上の連鎖（ハ長調・
ハ短調）の実測は次の通りである。

| 調 | 調律表 | 平均偏差 | 最大 | 再アンカー後 | 吸収 | ミーントーン平均／最大 |
|---|---|---|---|---|---|---|
| 長調 | triadic | 3.6 | 21.5 | 1.4 | 2.2 | 3.6／38.0 |
| 長調 | fifth-chain | 7.1 | 48.8 | 2.4 | 4.7 | 3.6／38.0 |
| 長調 | septimal | 3.1 | 21.5 | 1.7 | 1.4 | 3.6／38.0 |
| 長調 | meantone | 3.6 | 38.0 | 3.8 | −0.1 | 3.6／38.0 |
| 短調 | triadic | 5.1 | 48.8 | 0.7 | 4.4 | 3.5／5.4 |
| 短調 | fifth-chain | 2.9 | 21.5 | 4.4 | −1.5 | 3.5／5.4 |
| 短調 | septimal | 6.2 | 48.8 | 0.9 | 5.3 | 3.5／5.4 |
| 短調 | meantone | 3.5 | 5.4 | 3.6 | −0.2 | 3.5／5.4 |

読み取れることは三つある。第一に、ミーントーンは
「型に最も忠実」とは限らない。短調では最大偏差5.4セントと
圧倒的に小さいが、長調では Monte の ♭6 を含む響きが
ウルフ側に触れて最大38.0セントになる。第二に、段ごとの
再アンカーは純正律表では概ね吸収する（長調 triadic で
3.6→1.4、短調 septimal で 6.2→0.9）が、ミーントーンでは
吸収しない。アンカーを動かしても音程の大きさ自体が
変わらないためである。第三に、単体では Romanesca と
Prinner が triadic で偏差0に閉じる一方、Aprile は全段が
コンマ分（21.5セント）ずれ、再アンカーで全て吸収される。
Ponte の属音保続も同様で、14.3セントが0になる。
型の保存と音響のずれ管理は別問題だ、という OMT2 の
注意が数値で裏付けられる。

制限も明記する。原型は装飾なしで素朴に聞こえる。
`music.notation.develop` の装飾候補と組み合わせる前提である。
音域は旋律が主音付近・低音がその八度下に固定され、
保続低音はタイで結ばず段ごとに繰り返す。form-plan 充填では
頭部の最後のスキーマが段の格子に合わせて切り捨てられる
場合があり、変格・半終止の閉じスキーマは近似である。
2声部のローマ数字分析は和声を一意に決めないため、
進行の確認は骨格の読み戻しで行う。

生成は `python3 tools/factor-music-md.py examples/galant-schema.md -o galant-schema.html`。
単体テストは `music/notation/schema/schema-tests.factor`
（全22型×長短調の validate・harmony・読み戻し、連鎖、
偏差の実測値）と `music/notation/form-plan/form-plan-tests.factor`
（スキーマ充填の三部・ロンド・ソナタ）。
