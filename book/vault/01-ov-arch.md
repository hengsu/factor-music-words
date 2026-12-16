# 構造：モデルと射影

構造は一方向です。著述 DSL の引用 → 正準楽譜モデル → 各射影。モデルは score > ensemble-group / staff-group / staff > voice > bar > event > head の階層で、調号・拍子・音部記号の変更、反復と跳躍（D.C./D.S./Coda）、歌詞、移調楽器、パート抽出とキュー音符、合奏の括弧までを持ちます。

射影ごとに失われるものは、生成物の対応表 `CORRESPONDENCE.md` に一元化されています。例えば純正律の比は LilyPond や MusicXML の綴りには載らず、モデル・発音・MIDI ベンドに残ります。対応表は構造化データから生成され、マーク種別の網羅と再生成の同一性がテストで機械検査されます。手書きの表は必ず古くなる、というのがこの体系の文書方針です。

## 証拠

- [code] `music/notation/model/model.factor:32` — 音高は step/semi/ratio の三つ組である
- [doc] `CORRESPONDENCE.md:1` — 射影の損失は対応表に一元化されている
- [code] `music/notation/lilypond/lilypond.factor:73` — LilyPond 射影が存在する

次：[[02-ov-ji|純正律の模型]]
