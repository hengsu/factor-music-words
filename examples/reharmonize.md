---
title: リハーモナイゼーション — 置換とシャトル
date: 2026-12-24
revised: 2026-12-24
note: music.notation.reharmonize の実例（OMT2拡張8）
history:
- 2026-12-24: OMT2拡張8として置換・シャトル操作を実装
---

# リハーモナイゼーション

ジャズ／ポピュラーの和音追加と置換（Open Music Theory v2）を、
伴奏の和声骨格に対する変換として実装した
`music.notation.reharmonize` の実例である。骨格が共通表現なので、
ローマ数字文字列から入って、変換して、伴奏生成に渡せる。
挿入は対象和音の拍を割るので、全体の長さは変わらない。

三全音代理は平均律の対称性に依存する。V7 と ♭II7 は
第3音と第7音を異名同音で共有するが、純正律では共有は近似で、
C アンカーの G7 では異名同音ペア（B と C♭）が 125/128、
約41セントずれる。`substitution-cost` がその「費用」を測る。
綴りと解決先が、どちらの和音として鳴るかを決める。

テンション（9・13・♭9・♯11）は伴奏の質として追加した。
比は綴りが調律表で解決した値で、根音アンカーの triadic では
♭9 は 25/12（半音 25/24 側、16/15 ではない）、♯11 は 45/16。
選択は表のものであることを明記して再現性を保つ。

シャトルの色彩音も表が決める。ミクソリディアン I–♭VII の
♭VII 根音は septimal で 7/4、fifth-chain で 9/5 になる。

## 元の進行 I–vi–ii–V

```factor-music variant=reharm/original tempo=96 note="I–vi–ii–V"
: realise ( skeleton -- score )
    <accompaniment-options> block-chord-voice
    1array treble-staff 1array <score>
    c4 >>tonic { 4 4 } >>time ;
"I vi ii V" c4 "major" roman>skeleton realise
```

## vi への副属挿入

```factor-music variant=reharm/secondary tempo=96 note="I–V7/vi–vi–ii–V"
: realise ( skeleton -- score )
    <accompaniment-options> block-chord-voice
    1array treble-staff 1array <score>
    c4 >>tonic { 4 4 } >>time ;
"I vi ii V" c4 "major" roman>skeleton
1 insert-secondary-dominant realise
```

## 終止の三全音代理

```factor-music variant=reharm/tritone tempo=96 note="♭II7–I"
: realise ( skeleton -- score )
    <accompaniment-options> block-chord-voice
    1array treble-staff 1array <score>
    c4 >>tonic { 4 4 } >>time ;
"V7 I" c4 "major" roman>skeleton
0 tritone-substitute realise
```

## ドリアン・シャトル i–IV

```factor-music variant=reharm/shuttle tempo=96 note="i–IV（ドリアン）"
: realise ( skeleton -- score )
    <accompaniment-options> block-chord-voice
    1array treble-staff 1array <score>
    c4 >>tonic { 4 4 } >>time ;
c4 "dorian" 4 shuttle realise
```
