# 調律表の聴き比べ――実証曲5曲の抜粋で

`TUNING-ANALYSIS.md` は4つの調律表（triadic／fifth-chain／
septimal／meantone）を数値で比べた。この文書は同じ比較を
耳でできるようにする。実証曲5曲から抜粋を取り、同じ抜粋を
4表それぞれで再解決して（`score-retune`）再生する。楽譜は
一度だけ示し、その下に表ごとの再生ボタンと、抜粋そのものに
対する分析表（同時音の数、完全な三和音と七の和音の数、
平均・最大偏差）が並ぶ。分析表の数値は生成のたびに抜粋から
計算されるので、本文の数値と表が食い違ったら表が正しい。

表の性格を一言ずつ。triadic は主音の三和音が閉じるよう
コンマ（81/80、21.51セント）を置き、Bb 度は倍音七度 7/4。
fifth-chain は D と A を五度連鎖側に置く（D 9/8、A 27/16、
Bb 度 9/5）ので、主音から五度で届く和音が閉じる。septimal
は triadic の自然音に 7-limit の変化音（Eb 度 7/6、F# 度
7/5、Bb 度 7/4）を重ね、主音の属七が 4:5:6:7 で閉じる。
meantone は四分コンマ・ミーントーンで、長三度はほぼ純正
（386.31セント）だが五度は 5.38セント狭く、三和音が
「完全」に閉じることは決してない。完全な三和音の数が
meantone で常に 0 なのはそのためで、劣っているという
意味ではない。長三度の滑らかさと五度の狭さの取引である。

聴き方について三つ。第一に、A4=440Hz は全表で固定される
ので、主音そのものの高さが表によって数セント動く。比べる
べきは絶対音高ではなく和音の中の間隔、特に長く伸びる音の
うなりである。第二に、音色は減衰する倍音列の合成音で、
ピアノでも弦でもない。うなりの有無は聞き取れるが、実際の
楽器の響きとは別物である。第三に、差が小さい箇所では
小さいと書いた。表が同一の音を出す抜粋もあり、それ自体が
「その曲のその箇所では表の選択が効かない」という結果である。

抜粋の範囲は小節番号で示す。生成指定の `bars=FROM-TO` は
小節コンテナの添字（弱起が 0、TO は含まない）で、本文の
小節番号とは弱起のある曲で一つずれる。

## バッハ：コラール BWV 244、第12–16小節（F主音）

弱起から数えて最後の5小節。第12小節のフェルマータ和音
（属和音）から、第13小節のハ長調和音を経て、最終フェル
マータで閉じる。選んだ理由は、曲全体では triadic／septimal
が勝つ（平均偏差 3.04／2.91 対 fifth-chain 6.96）のに、
この閉じの句では逆転するからである。抜粋の平均偏差は
fifth-chain 3.99、meantone 4.31、septimal 4.63、triadic
5.07 で、完全な三和音も fifth-chain が 10/14 と最多である。

聴きどころは第13小節冒頭の C–E–G。F主音の錨では G が
triadic／septimal でシントニック・コンマ分低く（680.45
セント）、五度がコンマ分狭い。fifth-chain ではこの五度が
正確になる。フェルマータで伸びる第12小節と最終和音は
どの表でもよく閉じるので、差は主にこの一和音と、その前後
の声部進行に現れる。septimal と triadic の差はこの抜粋では
ごく小さい。音高が変わるのは F# 綴りの3音だけで、差は
7.7セントである。聞き分けられなくて当然の水準で、septimal
の利点はこの句には出ない。meantone は三度が滑らかな代わり
五度が一様に狭く、最終和音のうなりで聞き取れるはずである。

```factor-music tempo=60 bars=12-17 compare=triadic,fifth-chain,septimal,meantone
<< "examples/bach-chorale-notation.factor" run-file >>
"piece" "bach-chorale.notation" lookup-word execute( -- score )
```

## バッハ：インヴェンション第1番 BWV 772、第9–14小節（C主音）

半音階的な中間部。F#、G#、Bb が入り、2声の絡みの中で
同時音はほとんど2音だけなので、完全な三和音の数は全表
0/0 で物差しにならない。平均偏差は septimal 5.11、triadic
5.40、meantone 5.52、fifth-chain 8.95。曲全体でも septimal
が最小（4.19）で、この抜粋はその傾向が最もはっきり出る
箇所である。

ただし septimal と triadic の音高差は F# の4音、7.7セント
だけである。平均偏差の差はその4音から来ており、耳では
ほぼ同一に聞こえるはずである。大きく違うのは fifth-chain
で、D・A・Bb がコンマ分（Bb は31セント）動き、143音中
102音が triadic と5セント以上ずれる。D が 10/9 から 9/8
へ上がるため、主題の断片の全音の幅が変わる。meantone は
最大偏差が 38.02セントと全表で最小で、増減音程の同時音
（他表では最大 48.77セント）が穏やかになる代わり、五度は
常に狭い。二声の速い動きではうなりより旋律音程の幅として
聞こえる。

```factor-music tempo=80 bars=8-14 compare=triadic,fifth-chain,septimal,meantone
<< "examples/bach-invention1-notation.factor" run-file >>
"piece" "bach-invention1.notation" lookup-word execute( -- score )
```

## モーツァルト：トルコ行進曲 K.331/iii、弱起と第1–16小節（A主音）

リフレイン全体。A短調からハ長調のエピソードへ移る。
fifth-chain が圧勝する抜粋で、完全な三和音 15/23、平均
偏差 3.19。triadic は 5/23、7.93。septimal は 0/23、
16.05 と大きく崩れる。

崩れる理由は明快で、A主音ではハ長調の C が短三度に当たる
度（Eb度）であり、septimal はこれを 7/6（266.87セント）
に置く。triadic／fifth-chain の 6/5（315.64セント）より
48.77セント、ほぼ四分音低い。第9小節以降、左手の C と
右手の和音がことごとく低く沈んで聞こえるはずで、5曲中
最も分かりやすい差である。septimal の 7-limit 度は主音の
和声のためにあるので、転調先の主音がその度に当たると
裏目に出る。fifth-chain と triadic の差は D・A 相当の度と
G自然音（Bb度：7/4 対 9/5、31セント）で、速い音型の中では
和音の締まり具合として聞こえる。meantone は平均偏差 5.05
と中位で、三度は滑らかだが完全な三和音は 0 である。

```factor-music tempo=120 bars=0-17 compare=triadic,fifth-chain,septimal,meantone
<< "examples/turkish-march-full-notation.factor" run-file >>
"piece" "turkish-march.full-notation" lookup-word execute( -- score )
```

## ドヴォルザーク：弦楽四重奏曲 Op.96 IV、第304–310小節（F主音）

実証抜粋（第298–310小節）の後半で、第306小節から属音
ペダル（チェロとヴィオラの C）に入る。triadic と septimal
はこの抜粋では全音同一である。Bb 綴りは F主音では第4度で
septimal の変化音に当たらず、表の差が出る綴りが現れない。
平均偏差は両表とも 1.16、完全な三和音は 21/21。差がない
こと自体が結果である。fifth-chain は 15/21、5.32 と崩れ、
meantone は 0/21、3.90。

ここに5つ目の再生を足した。septimal を第306小節から C に
再錨定したもの（`anchored=septimal@2:c4`、抜粋内の小節
添字 2 が第306小節）である。属七和音 C–E–G–Bb の Bb が
倍音七度 7/4 になって 4:5:6:7 で閉じ、完全な七の和音は
0/2 から 1/2、平均偏差は 1.16 から 0.55 へ半減する。
音高が動くのは Bb の2音だけで、27.26セント（septimal
コンマ 64/63）下がる。ペダルの上で Bb が入る箇所に耳を
澄ませると、和音のうなりが一段減るはずである。表を大きく
するのではなく錨を移す、という `TUNING-ANALYSIS.md` の
結論がそのまま聞こえる箇所である。なお抜粋開始前の
強弱・奏法の持続状態は引き継がれないので、音量の起伏は
原曲の指定より平坦である。全表で条件は同じである。

```factor-music tempo=100 bars=6-13 compare=triadic,fifth-chain,septimal,meantone anchored=septimal@2:c4
<< "examples/dvorak-quartet-notation.factor" run-file >>
"piece" "dvorak-quartet.notation" lookup-word execute( -- score )
```

## モーツァルト：ピアノ協奏曲第23番 KV 488 I、第1–9小節（A主音）

冒頭の弦の主題から第9小節の管の入りまで。クラリネットと
ホルンは A管の移調パートで、書かれた音はハ長調、実音は
イ長調である。再調律は書かれた主音の下で度を解決するので、
移調パートも実音の度として正しく表に乗る。

triadic が最良で、完全な三和音 17/26、完全な七の和音
4/12、平均偏差 1.99。septimal はほぼ同一（17/26、4/12、
2.24）で、音高が変わるのは C自然音の3音、48.77セント
だけである。A主音の属七（A–C#–E–G）の G が Bb度に当たり、
triadic／septimal では倍音七度 7/4 になって七の和音が
閉じる。fifth-chain では G が 9/5 になり、七の和音は
0/12、平均偏差 5.74。トルコ行進曲とは逆に、ここでは
主音の属七が和声の中心なので 7/4 が効く。meantone は
0/26、4.65 で、三度は滑らかだが五度と七度のうなりが残る。
管が入る第9小節の和音の厚みで比べると分かりやすい。

```factor-music tempo=104 bars=0-9 compare=triadic,fifth-chain,septimal,meantone
<< "examples/mozart-kv488-notation.factor" run-file >>
"piece" "mozart-kv488.notation" lookup-word execute( -- score )
```

## まとめ

どの表も全曲では勝たない。コンマの置き場所は、どの和音を
閉じるかの選択である。fifth-chain はトルコ行進曲のリフレ
インを閉じ、コラールの閉じの句でも勝つが、コラール全体と
四重奏と KV 488 では崩れる。septimal は主音の属七と短三度
に強いが、その度が転調先の主音に当たるトルコ行進曲では
48.77セントの沈みとして裏目に出る。triadic は無難だが
C–E–G のような主音から遠い三和音でコンマを払う。meantone
は完全な三和音を一つも作らない代わり、最大偏差が抑えられ
三度が一様に滑らかである。そして四重奏の再錨定が示すよう
に、表の選択で解けない箇所は錨の移動で解ける。数値の正本は
`TUNING-ANALYSIS.md`、この文書はその聴覚版である。

生成方法（リポジトリのルートで実行。トルコ行進曲の例
ファイルは読み込み時に検証を実行し、`turkish-march-full-ji.mid`
をカレントディレクトリに書く）:

```
python3 tools/factor-music-md.py examples/tuning-listening.md -o tuning-listening.html
```

音声は 64kbit/s モノラル MP3 を base64 で埋め込む。抜粋は
合計で1表あたり約89秒、21の再生ボタンで約6分、HTML は
数MBに収まる。ffmpeg が無ければ WAV が埋め込まれ、ファイルは
大きくなる。
