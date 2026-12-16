# 書き出しとノート

完成した楽譜は、LilyPond で組版 PDF に、MusicXML で他ソフトへ、MIDI で純正律ベンド付き再生へ、ABC で軽量な交換へ書き出せます。逆に MusicXML を取り込み、Factor プログラムへ書き戻すこともできます。繰り返し部分は定義に括り出され、トルコ行進曲のプログラムは半分以下になります。

Markdown ノートでは、`factor-music` ブロックが楽譜画像・ABC・DSL・音声になり、改訂案は variant として切り替えられ、チェック表と調律分析が同じ文書に入ります。この本の HTML も同じ生成系の上にあります。

## 証拠

- [code] `tools/factor-music-md.py:8` — Markdown 埋め込み生成器がある
- [code] `music/notation/emit/emit.factor:3` — プログラム書き戻しがある

次：[[13-in-space|Space で作る]]
