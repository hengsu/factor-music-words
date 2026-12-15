---
title: 和声・純正律チェック — 欠陥のある進行と修正案
date: 2026-12-15
revised: 2026-12-15
note: music.notation.harmony と factor-music-check ブロックの実例
history:
- 2026-12-15: 平行五度・平行八度を含む進行と修正案を比較
---

# 和声・純正律チェック — 欠陥のある進行と修正案

四部書法の定石（平行・直接の完全音程、声部交差・重なり、
間隔、導音と七度の解決、増音程の旋律）と、純正律の
コンマ配置を、書いた楽譜に対して機械的に点検する。
指摘は小節・拍・声部・音名つきで表になる。定石は
様式依存なので、指摘は「誤り」ではなく点検の入口である。

まず、平行五度と平行八度を含む進行である。ソプラノと
テノール、ソプラノとバスが同方向に完全五度へ進み、
テノールとバスは平行八度になる。

```factor-music variant=harmony/flawed tempo=72 note="欠陥のある進行"
:: satb ( s a t b -- score )
    s 1array treble-staff a 1array treble-staff
    t 1array bass-staff b 1array bass-staff
    4array choir-group 1array <score> c4 >>tonic ;
[ g4 h , a4 h , ] voice
[ e4 h , f4 h , ] voice
[ c4 h , d4 h , ] voice
[ c3 h , d3 h , ] voice satb
```

```factor-music-check
:: satb ( s a t b -- score )
    s 1array treble-staff a 1array treble-staff
    t 1array bass-staff b 1array bass-staff
    4array choir-group 1array <score> c4 >>tonic ;
[ g4 h , a4 h , ] voice
[ e4 h , f4 h , ] voice
[ c4 h , d4 h , ] voice
[ c3 h , d3 h , ] voice satb
```

修正案では、ソプラノを反進行にし、内声の動きを
変えて平行を避ける。属和音の D はハ長調の調律表では
10/9 で、属三和音が完全には閉じないため、コンマ配置の
情報が残る。これは声部進行の誤りではなく、コンマを
どこに置くかという調律の選択である。

```factor-music variant=harmony/corrected tempo=72 note="修正案"
:: satb ( s a t b -- score )
    s 1array treble-staff a 1array treble-staff
    t 1array bass-staff b 1array bass-staff
    4array choir-group 1array <score> c4 >>tonic ;
[ e5 h , d5 h , e5 h , ] voice
[ g4 h , g4 h , g4 h , ] voice
[ c4 h , b3 h , c4 h , ] voice
[ c3 h , g2 h , c3 h , ] voice satb
```

```factor-music-check
:: satb ( s a t b -- score )
    s 1array treble-staff a 1array treble-staff
    t 1array bass-staff b 1array bass-staff
    4array choir-group 1array <score> c4 >>tonic ;
[ e5 h , d5 h , e5 h , ] voice
[ g4 h , g4 h , g4 h , ] voice
[ c4 h , b3 h , c4 h , ] voice
[ c3 h , g2 h , c3 h , ] voice satb
```

生成方法:

```
python3 tools/factor-music-md.py examples/harmony-check.md -o harmony-check.html
```
