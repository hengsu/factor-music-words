# 調律分析を文章に埋め込む実例

`TUNING-ANALYSIS.md` の数値は生成物だが、文章の中に数値を
手で写すと、楽譜や調律表が変わったときに古くなる。
`factor-music-analysis` ブロックは、スコアを残す Factor
コードから調律表ごとの分析（同時音の数、完全な三和音と
七の和音の数、平均・最大偏差）をその場で計算し、表と
判定文を生成する。数値は文書の再生成で常に更新される。

下はバッハのコラール BWV 244（第三の実証曲、F 主音）で、
`TUNING-ANALYSIS.md` の同曲の表と同じ数値が出るはずである。
ブロックは実証曲のファイルを読み込んでその `piece` を
取り出している。任意のスコアをその場で書いてもよい。

```factor-music-analysis
<< "examples/bach-chorale-notation.factor" run-file >>
"piece" "bach-chorale.notation" lookup-word execute( -- score )
```

読み方：平均偏差は同時音の各音程が最も近い純正音程から
どれだけ外れるかの持続時間重み付き平均で、小さいほど
その調律表がこの曲の和音をよく閉じる。ただし完全な
三和音の数と平均偏差は別の物差しで、どちらが勝つかは
曲による（トルコ行進曲では五度連鎖、コラールでは
septimal が平均偏差で勝つ、というのが
`TUNING-ANALYSIS.md` の結論である）。判定文はこの二つの
物差しの勝者を機械的に述べるだけで、音楽的な結論は
書き手が文章で述べる。

生成方法:

```
python3 tools/factor-music-md.py examples/tuning-embedding.md -o tuning-embedding.html
```
