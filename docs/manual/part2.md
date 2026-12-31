# 第2部 インストール

## 2.1 必要なもの

- **Factor 0.102**（0.100でも動作確認済み）。
  https://factorcode.org/ から入手します。
- リポジトリ本体（下記）。

それ以外は任意です（2.4節）。Factorさえあれば、著述・射影・
作曲支援・テストは全部動きます。

注意が一つあります。PATH上の素の `factor` は、たいてい
GNU coreutils の素因数分解コマンドで、言語のFactorではありません。
実行ファイルの場所を確かめてから使ってください。

## 2.2 取得と最初の実行

```sh
git clone https://github.com/hengsu/factor-music-words.git
cd factor-music-words
```

リポジトリ直下が語彙ルートです。デモは次の形で実行します。

```sh
factor -roots=$PWD examples/notation-demo.factor
```

出力は LilyPond テキストと発音イベント列です。

```text
\new Staff { \clef treble \key c \major \time 4/4 << { c'4\mf( e'4 g'4 e'4) | \tuplet 3/2 { f'8 e'8 d'8 } d'4~ d'8 c'4. } \\ { c2 g,2 | f,2 c2 } >> }
```

自分のファイルから使うときは、先頭に `USING:` を書きます。

```factor
USING: arrays io kernel make music.notation
       music.notation.pitches music.notation.lilypond ;
IN: my-piece

[ c4 q , d4 , e4 e , f4 , ] cmn >lilypond print
```

`make` はカンマ収集（`,`）に必要です。空白に注意してください。
`c4 q,` のようにカンマをくっつけると、別の語として読まれて
エラーになります。`,` の前には空白を入れます。

## 2.3 テストを回す

```sh
./run-tests.sh
```

全語彙のテストに加えて、生成物の再生成チェック、対応表の
再生成チェック、作曲エディタとの同期データのずれチェック、
Lean定理の sorry 検査（Leanがあれば）まで回ります。
最後に件数が出ます（2026年12月31日時点で1901件）。

Factorの実行ファイルが見つからないときは `FACTOR_BIN` で
指定します。

```sh
FACTOR_BIN=/path/to/factor ./run-tests.sh
```

語彙を絞って回すこともできます。

```sh
./run-tests.sh music.notation.harmony
```

## 2.4 任意の外部ツール

なくても本体は動きます。あると広がるものは次のとおりです。

| ツール | 用途 |
|---|---|
| LilyPond 2.24系 | `>lilypond` の出力をPDF楽譜に組版 |
| FluidSynth＋サウンドフォント | Markdown埋め込みの音声をサンプル音源で |
| Python 3 | Markdown埋め込み（`tools/factor-music-md.py`）、採譜試作 |
| Bun | 作曲エディタのstandalone版 |
| Lean 4 | 音程代数・調律表の定理検査（`lean/`） |

作曲エディタを Muse の外で動かす場合：

```sh
cd composition-editor/standalone
bun install && bun run build && bun run start   # http://localhost:3000
```

認証はなく、データはSpace版と共有されません。
