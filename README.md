# Factor Music Words

[![tests](https://github.com/hengsu/factor-music-words/actions/workflows/tests.yml/badge.svg)](https://github.com/hengsu/factor-music-words/actions/workflows/tests.yml)

Factorで音楽を記述し、純正律で鳴らし、楽譜にするための語彙群です。
引用（quotation）を実行すると楽譜モデルができ、そこから LilyPond・MusicXML・
MIDI・ABC・Markdownノートなどへ投影します。
開発には Muse（MetaのパーソナルAIエージェント）を使っています。

## まず読む

本とマニュアルのPDFは、GitHubリリースからダウンロードできます
（[リリース一覧](https://github.com/hengsu/factor-music-words/releases)）。

- 使い手マニュアル『Factor Music Words 使い手の手引き』:
  [manual-v1.8（manual.pdf）](https://github.com/hengsu/factor-music-words/releases/tag/manual-v1.8) —
  Markdown正本は [docs/manual/contents.md](docs/manual/contents.md)
- 入門書『スタックで考える：Factor による計算の構造』:
  [intro-book-v1.2（intro-book.pdf）](https://github.com/hengsu/factor-music-words/releases/tag/intro-book-v1.2) —
  音楽を通し例に、効果宣言・抽象の壁・状態・言語・機械・法則と
  証明を積む Factor 入門書（全7章、演習112件）。
  Markdown正本は [docs/intro-book/preface.md](docs/intro-book/preface.md)
- 『Factor の機械証明：Lean への橋のコンパニオン』:
  [proof-companion-v1.0（proof-companion.pdf）](https://github.com/hengsu/factor-music-words/releases/tag/proof-companion-v1.0) —
  Factor→Lean 橋で法則を証明し差分テストで確かめる方法と、その境界。
  Markdown正本は [docs/proof-companion/preface.md](docs/proof-companion/preface.md)
- 概要書・入門書（グラフブック）: [book/](book/) — 背骨15ページと証拠グラフ
- 設計書: [NOTATION-DESIGN.md](NOTATION-DESIGN.md)
- 投影の対応・損失表: [CORRESPONDENCE.md](CORRESPONDENCE.md)
- 詳細版README（従来の長い版）: [README-full.md](README-full.md)
- CHANGELOG.md             release history
- .github/workflows/tests.yml  CI: run-tests.sh on Factor 0.102
- 音楽理論の背景: [Open Music Theory Version 2 (OMT2)](https://viva.pressbooks.pub/openmusictheorycopy/about/) — ローマ数字分析・形式・和声の用語の参照先
- 実例: [examples/](examples/)

## 最小の例

```factor
USING: music.notation music.notation.pitches ;
[ c4 q , d4 , e4 e , f4 , ] cmn
```

音高は綴り（step・semi）と純正律の比を分けて持ちます。調律表は
triadic / fifth-chain / septimal / meantone / equal（12平均律）の5種で、同じ引用を別の
主音・調律文脈で実行し直せます。

## できること

- 記譜DSL: 声部・小節・反復・ジャンプ、歌詞、移調楽器、パート抽出とキュー音符
- 投影: LilyPond組版、MusicXML入出力（.mxl含む）、MIDI（純正律ピッチベンドと演奏層）、ABC、Factorプログラム再生成
- 打楽器: ドラムキット＋管弦楽打楽器の楽器表、DrumStaff組版、MusicXML unpitched、MIDI 10ch（GM）
- 作曲支援: 動機展開候補、和声・純正律チェック、ローマ数字分析、伴奏・テクスチャ生成、形式の骨格生成
- 声部進行の生成: 和音進行から移動最小の4声部進行を制約ソルバで生成（`music.clp-voice`）。転回・非和声音・ソフト制約（跳躍の罰則、共通音・反行の報酬）に対応し、解けない場合は競合する制約の組を説明します。生成結果は和声チェックで検証します
- 編成割り当て: 和音進行を楽器編成へ割り当て（`music.clp-orchestra`）。音域・移調楽器・構成音の充足・重複規則・交差禁止・バランス上限と、根音重複の報酬／三度重複・快適音域外・広い間隔の罰則を目的関数に入れ、実音と記譜音の両方を返します
- Markdown埋め込み: DSLブロックから楽譜画像・音声・分析表つきHTMLを生成（FluidSynth任意）
- 作曲エディタ: [composition-editor/](composition-editor/)（Space版と、Muse外で動くstandalone版）

## 動かす

Factor 0.102 が必要です（0.100でも動作確認済み）。リポジトリ直下が語彙ルートです。

```sh
./run-tests.sh        # 全テスト（1971件）と同期・生成物チェック
```

作曲エディタを Muse の外で動かす場合:

```sh
cd composition-editor/standalone
bun install && bun run build && bun run start   # http://localhost:3000
```

## 検証

- 実曲で検証: モーツァルト「トルコ行進曲」、バッハ インベンション第1番とコラール
  BWV 244、ドヴォルザーク弦楽四重奏曲、モーツァルト KV 488、シューベルト、
  メンデルスゾーン。発音イベントが原典と一致することを確認しています
- Lean 4 で音程代数・調律表・作曲代数の定理55件を証明（sorryなし）: [lean/](lean/)
- Factor→Lean 橋（[factor/lean/](factor/lean/)）: 純粋計算サブセットの Factor
  ワードを Lean 4 へ翻訳し、法則の証明と差分テストで検証する。ファイル内宣言
  （`LEAN-TYPES:` 等）と `V:` / `V::` 定義ワードで、語彙・単語単位に検証できる
- 定義ジャーナルと常時検証（[factor/journal/](factor/journal/)）: Factor の
  `definition-observers` を購読し、定義変更をハッシュ連鎖つきで追記専用に記録する
  （`factor.journal`）。宣言を持つ語彙は非同期キューで再検証され、退行したときだけ
  報告される（`factor.journal.verify`、依存無効化と陳腐表示つき）。ジャーナル接頭辞の
  再構成照合・分岐プローブ・巻き戻し（`factor.journal.replay`）と、エージェント提案を
  積む前に隔離検証するゲート（`factor.journal.gate`）と、語の現行定義・参照元・
  直近変更・検証状態を1画面に出す `word-status.`（`factor.journal.status`）を含む。既知の限界は
  [factor/journal/TODO.md](factor/journal/TODO.md)（残る限界は同ファイルに記録）
- 能力と失敗の注釈（[factor/caps/](factor/caps/)）: `CAPS:` 宣言で語が世界から必要とするものと失敗の仕方をスタック効果の隣に書き、呼び出しグラフ越しに検査します。標準ライブラリの葉38件と主要54語彙の公開語1886語に宣言と天井があり、`music` など6語彙は天井が空です。未注釈の葉とセッター経由の破壊的変更は見えません
- 制約論理（[factor/clp/](factor/clp/)、[factor/logic-demo/](factor/logic-demo/)）: 有限領域制約ソルバ `factor.clp`（一般化アーク整合による伝播、reification によるソフト制約、解けない理由の説明）と、Factor の `extra/logic` で平行五度・八度の検出と語彙依存の推移閉包を規則として書いた試作 `factor.logic-demo`（タブリングがないため循環依存では停止しません）
- 性質テストと変異テスト（[factor/prop/](factor/prop/)）: Lean 橋の法則21件を種つき生成の休符入りフレーズで実物の語に回し、失敗は縮小して報告します。導入初日に休符移調のモデルとの食い違いを見つけて `transpose-note` を直しました。変異テストは `music` と `music.forms` へ1トークン変異39件を影のコピーで入れ、初回生存6件を値の性質4件追加で全滅させました
- 調律分析: [TUNING-ANALYSIS.md](TUNING-ANALYSIS.md)

## 制限

投影ごとに失われる情報があります（例: MusicXMLは純正律の比を持てません）。
正確な一覧は [CORRESPONDENCE.md](CORRESPONDENCE.md) が正本です。

## ライセンス

[LICENSE](LICENSE) を参照してください。
