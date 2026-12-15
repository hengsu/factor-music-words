# 演奏層の聴き比べ

記譜は同じでも、演奏層が奏法・スウィング・ブレス・
フレーズを音に反映します。再生ボタンで確認できます。

## 弦楽奏法（pizz. → arco → con sord.）

```factor-music tempo=96
[ e5 q pizzicato forte , d5 , c5 , d5 , barline ,
  e5 q arco down-bow , d5 up-bow , c5 h con-sordino ,
  barline , d5 q senza-sordino , e5 h. , ] voice
1array treble-staff "Violin" named
[ c3 q pizzicato , g2 , c3 , g2 , barline ,
  c3 q arco , g2 , c3 h , barline ,
  g2 q , c3 h. , ] voice
1array bass-staff "Cello" named
2array bracket-group 1array <score>
"String technique" score-title
```

## スウィング（2/3）

譜面は均等な八分音符のまま、裏拍だけ遅れます。

```factor-music tempo=120
[ c5 e , d5 , e5 , d5 , c5 , d5 , e5 q , barline ,
  g4 e , a4 , b4 , a4 , g4 h , ] voice
1array treble-staff 1array <score> 2/3 score-swing
"Swing" score-title
```

## ブレスとフレーズ

ブレス記号の後に四分音符分の間が入り、フレーズ・
スラーは音量を弧形に膨らませます。

```factor-music tempo=84
[ e5 q phrase-slur-start , d5 , c5 , d5 breath ,
  barline , e5 q , d5 , c5 h phrase-slur-end , ] voice
1array treble-staff 1array <score>
"Breath and phrase" score-title
```
