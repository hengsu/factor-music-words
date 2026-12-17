---
title: ハイパーメーターとフレーズ拡張 — 重なり（4=1）と反復
date: 2026-12-17
revised: 2026-12-17
note: music.notation.form-plan のハイパーメーター・elision・repetition の実例
history:
- 2026-12-17: OMT2拡張5としてハイパーメーターとフレーズ拡張を実装
---

# ハイパーメーターとフレーズ拡張

記譜された拍子の上には、記譜されない強弱の周期がある
（Open Music Theory v2 のハイパーメーター）。4小節周期が
最頻出で、次いで2小節、3小節は稀である。ハイパー拍1は
始まり、最後のハイパー拍は終わりで終止はここに来る。
4小節周期の3は終止へ向かう推進である。周期の乱れは
2種ある。再解釈（elision）では1小節が前の周期の4と
次の周期の1を兼ね、周期が1小節縮む。反復
（repetition）ではハイパー拍3–4等が繰り返され、周期が
伸びる。

`music.notation.form-plan` の各セクションは周期
（2・3・4小節、既定4）と開始位相を持ち、位相は
ハイパー拍の数え方で伝播する。重なった小節は両方の
セクションで数えるので、elision の次のセクションは
共有小節でハイパー拍1から始まり、その後ろの位相も
ずれない。反復した尾部は元のハイパー拍を名乗り直す
（1–2に進まない）ので、後続もずれない。

| 周期 | ハイパー拍の役割 |
|---|---|
| 2 | beginning, ending |
| 3 | beginning, middle, ending |
| 4 | beginning, middle, drive, ending |

## 重なり（elision、4=1）

主調で完全終止する4小節セクションを2つ並べ、境界を
重ねたものである。配分は8小節、鳴るのは7小節で、
第2セクションは第4小節から始まる。第4小節は
A のハイパー拍4（ending）であり A2 のハイパー拍1
（beginning）である。和声骨格の読み戻しは
I–vi–V–I–vi–V–I で、共有小節の I が終止の到達点と
次の開始を兼ねる。動機充填（「夜の窓辺」冒頭、
ヘ長調・3/4・septimal）でも7小節で鳴り、validate・
harmony error はともに0である。

```factor-music variant=hypermeter/elision tempo=56 note="elision 4=1（配分8小節、鳴るのは7小節）"
: motive ( -- voice )
    [ a4 q pp , c5 h , barline ,
      bes4 q , a4 q , g4 q , barline ,
      a4 q , f4 q , a4 q , barline ,
      c5 h. , ] voice ;
: plan ( -- plan )
    f4 "major" "custom"
    { { "A" 4 "I" "perfect" "theme" }
      { "A2" 4 "I" "perfect" "theme" } }
    form-plan-of { 3 4 } plan-meter 56 plan-tempo
    "septimal" plan-tuning 0 plan-extend/elision ;
f4 [ septimal-tuning [ plan motive "oom-pah" plan-realize ] with-tuning ] with-tonic
```

```factor-music-check
: motive ( -- voice )
    [ a4 q pp , c5 h , barline ,
      bes4 q , a4 q , g4 q , barline ,
      a4 q , f4 q , a4 q , barline ,
      c5 h. , ] voice ;
: plan ( -- plan )
    f4 "major" "custom"
    { { "A" 4 "I" "perfect" "theme" }
      { "A2" 4 "I" "perfect" "theme" } }
    form-plan-of { 3 4 } plan-meter 56 plan-tempo
    "septimal" plan-tuning 0 plan-extend/elision ;
f4 [ septimal-tuning [ plan motive "oom-pah" plan-realize ] with-tuning ] with-tonic
```

重なりが常に成立するわけではない。共有小節の和音が
両セクションで一致しなければ `form-plan-issues` が
指摘する。実測では、周期（period）の前件（半終止の
V）と後件の冒頭（I）の重なり、三部形式 A の閉じ
（I）と B（vi）の冒頭（vi の主和音）の重なりは、
どちらも共有和音の不一致として1件ずつ指摘された。
標準形式のセクション境界は、終止の到達点が次の
開始和音と一致する場合にだけ elision できる、という
のが骨格生成の側の帰結である。

## 反復（repetition）

三部形式 A の末尾2小節（ハイパー拍3–4）を繰り返すと
A は6小節になり、全体は12小節から14小節へ伸びる。
A のハイパー拍は 1 2 3 4 3 4 で、B と A' は
1 2 3 4 のままである。骨格では終止対 V–I が2度鳴り、
動機充填では動機の末尾2小節が、スキーマ充填では
終止スキーマを含む末尾がそのまま繰り返される。
validate・harmony error は0である。

```factor-music variant=hypermeter/repetition tempo=56 note="反復拡張した三部形式（14小節）"
: motive ( -- voice )
    [ a4 q pp , c5 h , barline ,
      bes4 q , a4 q , g4 q , barline ,
      a4 q , f4 q , a4 q , barline ,
      c5 h. , ] voice ;
: plan ( -- plan )
    f4 "major" { 4 4 4 } ternary-plan
    { 3 4 } plan-meter 56 plan-tempo "septimal" plan-tuning
    0 plan-extend/repeat-tail ;
f4 [ septimal-tuning [ plan motive "oom-pah" plan-realize ] with-tuning ] with-tonic
```

```factor-music-check
: motive ( -- voice )
    [ a4 q pp , c5 h , barline ,
      bes4 q , a4 q , g4 q , barline ,
      a4 q , f4 q , a4 q , barline ,
      c5 h. , ] voice ;
: plan ( -- plan )
    f4 "major" { 4 4 4 } ternary-plan
    { 3 4 } plan-meter 56 plan-tempo "septimal" plan-tuning
    0 plan-extend/repeat-tail ;
f4 [ septimal-tuning [ plan motive "oom-pah" plan-realize ] with-tuning ] with-tonic
```

スキーマ充填でも同じである。周期の後件を反復拡張
すると10小節になり、骨格の読み戻しは
I–vi–I–V–I–vi–V–I–V–I、スキーマ列は Prinner →
Cadenza Semplice → repeat-tail である。

```factor-music variant=hypermeter/repeat-schema tempo=72 note="反復拡張した周期、スキーマ充填（10小節）"
c4 "major" { 4 4 } period-plan
1 plan-extend/repeat-tail plan-realize/schema
```

## 判定と推定

`form-plan-issues` は、フレーズ長のセクション
（周期以上の小節数）について、終止が最終ハイパー拍に
来ていることと、核（反復尾部を除いた小節数）が周期を
整数個埋めることを検査する。文（sentence）の2小節
単位は周期内の下位フレーズとして検査対象から外れる。
既存形式（三部・ロンド・ソナタ・文）はすべて指摘0件で、
生成結果も不変である。逆に 6+4 小節の周期をそのまま
置くと、両終止がハイパー拍2に来ることと核が周期を
埋めないことで3件指摘される。6小節を反復拡張として
読む（4小節＋尾部2小節の繰り返し）と指摘は0件になる。
「不規則な6小節」と「反復で伸びた4小節」の区別が、
操作として明示される点が要である。

分析側は `hypermeter-estimate` が終止到達小節の列
（`roman-cadences` の小節番号）から周期と位相の読みを
順位付ける。終止が最終ハイパー拍に来る回数が多い順で、
同点では頻出順に4・2・3小節周期を優先する。

| 終止小節 | 最良の読み | 次点 |
|---|---|---|
| 4, 8, 12 | 周期4・位相0（3/3） | 周期2・位相0（3/3） |
| 3, 6, 9 | 周期3・位相0（3/3） | 周期2・位相1（2/3） |
| 5, 21（夜の窓辺） | 周期4・位相3（2/2） | 周期2・位相1（2/2） |

「夜の窓辺」（28小節）の終止は第5・21小節の不完全
終止2件だけで、どちらも4で割って1余る。位相3の読み
ではこの2小節がハイパー拍4（終わり）になるが、
同じ小節は位相0ではハイパー拍1（始まり）であり、
4=1 の重なりとして読む余地がある。単一の位相では
「終わりであり始まりである」ことを述べられないので、
推定は終わりの側だけを読む。最終小節（第28小節）に
終止が検出されないことも含め、推定は終止検出の質に
依存する。

制限も明記する。周期はセクションごとに持てるが、
`plan-hypermeter` は全セクション一括で設定する
（周期の切り替え自体は位相伝播で扱えるが、専用の
操作はない）。反復はセクションごとに1回までで、
尾部は核以下でなければならない。elision の共有小節は
前のセクションの素材（終止和音・動機・スキーマ）を
保持し、次のセクションの冒頭素材は落ちる。重なり
小節の和音をどちらの調文脈で解決するか（比の取り方）
は主調アンカーのまま変えていない。anchored retuning の
アンカー移動点として共有小節を指定する接続は未実装で
ある。ハイパーメーター自体は律法非依存で、純正律の
追加情報はこの接続の側にある。

生成は `python3 tools/factor-music-md.py examples/hypermeter.md -o hypermeter.html`。
単体テストは `music/notation/form-plan/form-plan-tests.factor`
（役割・位相伝播・重なりと反復の小節数と読み戻し・
共有和音の不一致・推定の順位・不正な拡張の throw）。
