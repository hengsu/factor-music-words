---
title: 異名同音再解釈転調 — 転調の費用をコンマで測る
date: 2026-12-17
revised: 2026-12-17
note: music.notation.modulation の経路列挙・コンマ定量化・disposition の実例
history:
- 2026-12-17: OMT2拡張4として再解釈転調の費用測定と生成を実装
---

# 異名同音再解釈転調

遠い調への転調の手段は大きく4つある（Open Music Theory v2
の半音階的転調の節）。借用によるピボット和音の拡張、
共通音転調、属七↔増六の再解釈、減七の再解釈である。
後ろの3つは異名同音の同一視に依存する。Ger+6 は属七であり、
減七和音は4つの導音であり、A♭ は G♯ である。平均律では
同一視は正確で、転調は無料である。比のモデルでは同一視は
存在しない。旧調の主音アンカーで解決した綴りは一つの比、
新調のアンカーで解決し直した読み替えは別の比で、その商が
転調の費用になる。`music.notation.modulation` は2調の間の
経路を列挙し、各経路に値段を付ける。

測り方は次の通りである。経路は読み替え前後の綴り付き音を
対にし、1音をピボットとして物理的な比を固定する（両アンカー
間の自由な共通因子はこれで決まる）。各音は商（後／前）を
正確な比、セント、シントニックコンマ 81/80 の冪＋セント
残差の分解で持つ。要約は3つの量を分けて持つ。総移動
（各音の移動セントの絶対値の和）が実際に歌い手・弦楽器が
動く量、最大が最悪の1音、純商（商の積）が和音全体の
符号付きのずれである。純商は打ち消し合ってほぼ0でも
総移動は大きいことがあるので、経路の順位は総移動で付ける。

## ドイツ増六→属七（ハ長調→変ニ長調）

Ger+6（A♭–C–E♭–F♯）を A♭7 と読み替えると変ニ長調の
属七になる。バス A♭ をピボットに固定した実測がこれである
（セントは小数1桁）。

| 調律表 | 総移動 | 最大 | 純商 | 動く音 |
|---|---|---|---|---|
| triadic | 41.1 | 21.5 | 32768/32805（−2.0） | E♭ −21.5、F♯→G♭ +19.6 |
| fifth-chain | 19.6 | 19.6 | 2048/2025（+19.6） | F♯→G♭ +19.6 のみ |
| septimal | 54.5 | 27.3 | (64/63)²（+54.5） | E♭ +27.3、F♯→G♭ +27.3 |
| meantone | 41.1 | 41.1 | +41.1（2コンマ−2.0残差） | F♯→G♭ +41.1 のみ |
| 平均律 | 0 | 0 | 1 | なし |

読みどころは3つある。第一に triadic では2音が反対向きに
ほぼ1コンマずつ動き、純商は−2.0セントしかない。「費用ゼロ
に近い」と読むと実態を見誤る。第二に fifth-chain が最も
安い。変ニ長調の第2音 E♭ の置き場所（9/8 系）が旧調の
E♭ と一致し、動くのは読み替え音だけになる。第三に
septimal が最も高い。旧調では E♭ が 7/6（septimal の
短三度）、新調では第2音として 10/9 系に置かれ、その差が
septimal コンマ 64/63（27.3セント）で、属七の第七音も
同じだけ動く。属七が 4:5:6:7 に閉じるのは根音アンカーで
読んだ場合で、主音アンカーの表では閉じない、というのが
この数値の意味である。meantone では音程がアンカーに
依存しないので動くのは読み替え音だけで、その移動は
異名同音のディエシス 41.1セントに等しい。

逆向き（属七→Ger+6、ハ長調→ロ長調）も同じ総移動 41.1 で、
各音の商はちょうど逆数になる。経路を連結すると純商は
乗算される。どちらもテストで確認している。

下の楽譜は読み替え前・読み替え後・新主和音の3小節で、
調号変更が読み替えの小節に付く。調律表比較で響きの幅の
違いを聞き比べられる。

```factor-music variant=modulation/ger-retune tempo=60 compare=triadic,fifth-chain,septimal,meantone note="Ger+6 = V7（ハ長調→変ニ長調、retune）"
c4 "major" key-signature boa
des4 "major" key-signature boa "triadic"
german-sixth-modulation "retune" modulation-score drop
```

```factor-music-check
c4 "major" key-signature boa
des4 "major" key-signature boa "triadic"
german-sixth-modulation "retune" modulation-score drop
```

## ずれの処分（disposition）

読み替え後の和音をどう鳴らすかは選択である。`hold` は
旧い比のまま新綴りで鳴らし、ずれを譜面の比に明示する。
`comma` は各音を最も近いシントニックコンマの冪だけ動かす
（comma-up / comma-down）。`retune` は新調の理想比へ
正確に動く。`anchored` はピボット音に表を再アンカーして
解決し直す。残差（新調の理想に対するずれ）の総量は
次の通りである。

| 調律表 | hold | comma | retune | anchored |
|---|---|---|---|---|
| triadic | 41.1 | 2.0 | 0 | 48.8 |
| fifth-chain | 19.6 | 2.0 | 0 | 21.5 |
| septimal | 54.5 | 11.5 | 0 | 48.8 |
| meantone | 41.1 | 2.0 | 0 | 0 |

コンマ明示はほぼ全てのずれを吸収し、残るのは2.0セント
だけである。例外は septimal で、そのコンマは 81/80 で
なく 64/63 のため、シントニックコンマでは 11.5セント
残る。anchored は万能ではない。triadic では hold より
悪くなり、meantone ではアンカー依存性がないため retune
と一致する。septimal で anchored が効くのは第七音で、
根音アンカーでは 7/4 になって増六度の響きから動かずに
済むが、E♭ の置き場所のずれは残る。

## 減七の再解釈

vii°7 はどの構成音も導音に読める。ハ長調の B–D–F–A♭ を
変ホ長調の vii°7（D–F–A♭–C♭）と読み替えると、総移動は
triadic で 62.6セント（B→C♭ +19.6、F −21.5、A♭ −21.5、
ピボットの D は不動）。イ短調への読み替え（A♭→G♯）も
62.6、三全音先の嬰ヘ長調へは 82.1セントかかる。綴りが
経路を決めるので、変ト長調と書けば読み替えは
B→C♭、D→E♭♭ となり、同じ 82.1 でも動く音が違う。

```factor-music variant=modulation/dim7-hold tempo=60 compare=triadic,septimal note="vii°7 = vii°7（ハ長調→変ホ長調、hold）"
c4 "major" key-signature boa
ees4 "major" key-signature boa "triadic"
diminished7-modulation "hold" modulation-score drop
```

## 共通音転調（献呈型）

シューマン「献呈」型の読み替え、A♭ を G♯ と読んで
ホ長調の第3音にする経路は、共通音を固定し、含意される
新主音 E の置き場所で測る。費用は全調律表で 41.1セント、
商は 128/125（2コンマ−2.0残差）である。異名同音の
ディエシスそのものが値段になる。

一方、両調に固有な共通音は無料のことが多い。ハ長調から
変イ長調へ C を共通音に移る経路は triadic で総移動0で
ある。ただし調律表次第で無料でなくなる。septimal では
E♭ の置き場所が 7/6 のため、ハ長調→変ホ長調の共通音
経路はすべて有料になり、最安は D を共通音とする
27.3セント（septimal コンマ 64/63）である。

```factor-music variant=modulation/widmung tempo=60 note="共通音 A♭→G♯（ハ長調→ホ長調、comma）"
[let c4 "major" key-signature boa
     e4 "major" key-signature boa "triadic"
     common-tone-modulations
     [ label>> "共通音 A♭" head? ] filter first :> path
     path "comma" modulation-score drop ]
```

## ピボット和音

両調に同じ綴りで固有な三和音は、再アンカーだけが費用に
なる。ハ長調→ト長調では triadic は V = I に1コンマ
（D が旧調で 10/9、新調で属音の五度）かかり、他は無料。
fifth-chain では逆に I = IV に1コンマかかる。コンマを
どこに置くかという調律表の選択が、そのまま「どのピボット
和音が無料か」を決める。

```factor-music variant=modulation/pivot tempo=60 note="ピボット V = I（ハ長調→ト長調、fifth-chain では無料）"
[let c4 "major" key-signature boa
     g4 "major" key-signature boa "triadic"
     pivot-chord-modulations
     [ label>> "V = I" = ] filter first :> path
     path "retune" modulation-score drop ]
```

## 列挙と制限

`modulation-paths` は上記すべてを総移動順に返す。ハ長調→
変ニ長調の最安は共通音 C（または F）の無料経路で、
Ger+6 経路はその次に来る。無料経路があることと、和声的に
強い経路であることは別問題で、順位は費用の順位でしかない。

制限も明記する。経路は主音レベルのものだけ（副属和音の
再解釈は入れていない。値付けの仕組み自体は同じに使える）。
ピボット和音は三和音まで（七の和音のピボットなし）。
借用ピボットの拡張は短調の和声的 V・vii° まで。共通音の
異名同音読み替えは借用度数（♭3・♭6・♭7・♯4）からだけ
列挙する。綴りが調律表の範囲（変化記号 ±2）を超える
候補は落とす。同じ調への経路は空列を返す。

生成は `python3 tools/factor-music-md.py examples/modulation.md -o modulation.html`。
単体テストは `music/notation/modulation/modulation-tests.factor`
（商の正確な値、逆経路の逆数、合成の乗算、disposition 残差、
骨格・楽譜生成）。
