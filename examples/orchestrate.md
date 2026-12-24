---
title: 管弦楽の継起 — dovetailing とパート配分
date: 2026-12-24
revised: 2026-12-24
note: music.notation.orchestrate の実例（OMT2拡張9）
history:
- 2026-12-24: OMT2拡張9として継起原則の部品を実装
---

# 管弦楽の継起

線の受け渡し（dovetailing）とパート配分
（Open Music Theory v2）を実装した
`music.notation.orchestrate` の実例である。
音域表は実用音域（極端な音ではない、移調楽器は実音）の
最小表で、使う楽器だけ足す方針である。判定は実音の
半音位置で行うので調律表に依存しない。

`dovetail-plan` は小節ごとに担当パートを決める。
継続性を優先し、音域が強いる所でだけ受け渡す。
どのパートにも入らない小節は `f` として報告され、
隠されない。`dovetail-voice` は受け渡しの小節を
前任パートにも重ねて鳴らす（1小節の重なりが継ぎ目を覆う）。

和音の配分は低い音から貪欲に割り当て、
`chord-complete?` がセクション内で和音が揃うかを検査する。
アタック―サステインは各小節の最初の音と残りを分ける。

## ヴァイオリンからチェロへの受け渡し

前半はヴァイオリン域、後半は G3 より下でチェロへ移る。
3小節目は両方が鳴る（重なり）。

```factor-music tempo=96 note="dovetail: violin → cello"
: line ( -- voice )
    [ c6 q , d6 q , e6 q , d6 q , barline ,
      c6 h , b5 h , barline ,
      c3 q , d3 q , e3 q , d3 q , barline ,
      c3 h , b2 h , ] voice ;
line { "violin" "cello" } dovetail-voice
[ 1array treble-staff ] map piano-staff
1array <score> c4 >>tonic { 4 4 } >>time
```
