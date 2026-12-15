# ベートーヴェン Op.111 アリエッタ冒頭

ピアノソナタ第32番ハ短調 Op.111 の第2楽章「アリエッタ」
（Adagio molto semplice e cantabile）は、ハ長調、9/16拍子で
書かれた主題と変奏である。主題は16小節で、前半8小節と後半
8小節がそれぞれ反復される。トーマス・マンの『ドクトル・
ファウストゥス』でクレッチュマルが Op.111 について講義する
場面でも知られる楽章で、「なぜ第3楽章がないのか」という
問いと結びつけて語られてきた。

この文書は、文章の合間に楽譜を埋め込む最小実証である。
原本はこの Markdown で、楽譜の部分は Factor の記譜 DSL の
コードブロックとして書かれている。生成すると、LilyPond で
組版した五線譜の画像、純正律の比率そのままで合成した再生
音声（MP3。iPad Safari の `<audio>` は MIDI を再生できない
ため、音声形式で埋め込む）、同じ楽譜の ABC テキストがその場に
入り、DSL の原本も折りたたみで残る。再生速度はブロックの
`tempo=40`（四分音符換算。付点八分が拍で約60）で指定する。

## 冒頭の動機

主題は付点八分音符の弱起で始まる。右手上声部は
c''（八分）から g'（十六分）へ下り、左手は深い C と G の
和音で弱起を支える。9/16 は付点八分三つ分の小節で、
弱起もその一つ分（3/16）である。

```factor-music tempo=40
[ c5 e slur-start , g4 s , barline ,
  g4 q. , d5 e , g4 s slur-end , barline ,
  g4 q. , g4 e. , ] voice stem-up
[ e4 e. piano slur-start , barline ,
  e4 e. , f4 e. , d4 e. slur-end , barline ,
  d4 e. slur-start , e4 e. , f4 e. slur-end , ] voice stem-down
2array treble-staff
[ [ c2 , g2 , ] cmn-raw chord e. , barline ,
  [ c2 , g2 , ] cmn-raw chord e. ,
  [ d2 , g2 , ] cmn-raw chord e. ,
  [ b1 , g2 , ] cmn-raw chord e. , barline ,
  [ b1 , g2 , ] cmn-raw chord e. ,
  [ c2 , g2 , ] cmn-raw chord e. ,
  [ d2 , g2 , ] cmn-raw chord e. , ] voice
1array bass-staff
2array piano-staff 1array <score>
{ 9 16 } >>time 3/16 pickup
```

弱起に左手のバスが付くため、弱起は単なる拍の「蹴り」に
ならず、主和音として重みを持つ。第1小節の左手は
C–D–B と動き、右手上声部の g' の保持と d'' への跳躍が
属和音の色を差し込む。主和音と属和音のどちらが先かという
曖昧さが、この単純な主題の核にある、と読むことができる。

## 上声部だけを取り出す

同じ素材でも、声部だけを書けば旋律の輪郭が見える。
下は右手上声部だけの譜例で、ABC 出力でも 9/16 と弱起が
そのまま保たれることを確認できる。

```factor-music tempo=40
[ c5 e slur-start , g4 s , barline ,
  g4 q. , d5 e , g4 s slur-end , barline ,
  g4 q. , g4 e. , ] voice stem-up
1array treble-staff 1array <score>
{ 9 16 } >>time 3/16 pickup
```

## 出典と検証

音符は KernScores（CCARH）由来の Humdrum データ
[craigsapp/beethoven-piano-sonatas の kern/sonata32-2.krn](https://github.com/craigsapp/beethoven-piano-sonatas/blob/main/kern/sonata32-2.krn)
と照合した。弱起と第1・第2小節について、右手上声部・
右手下声部・左手の全音符（音高と音価）を一音ずつ確認して
いる。作品自体はパブリックドメインである。楽譜の画像は
[IMSLP の Op.111 のページ](https://imslp.org/wiki/Piano_Sonata_No.32_(Beethoven%2C_Ludwig_van))
でも確認できる。

生成方法:

```
python3 tools/factor-music-md.py examples/arietta.md -o arietta.html
```
