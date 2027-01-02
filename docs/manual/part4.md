# 第4部 補足：新しいwordを追加する手順

使い手として不足を感じたら、語を足すのがこのシステムの
正規の拡張方法です。作る側の作法を最小限まとめます。

## 4.1 語彙の置き場所

語彙は機能で分けます。新しい語は、関係する既存語彙に
入れるのが第一候補です。

```text
music/notation/<機能>/<機能>.factor        本体
music/notation/<機能>/<機能>-docs.factor   HELP:
music/notation/<機能>/<機能>-tests.factor  テスト
```

例外として、記譜の外の語彙は `factor/<機能>/`
（`factor.clp`、`factor.logic-demo`）や `music/clp-voice/`
（`music.clp-voice`）、`music/clp-orchestra/`
（`music.clp-orchestra`）に置きます。3ファイル構成は同じです。

依存は一方向です。model ← tuning ← pitches ← notation、
射影は model に依存します。循環させないでください。

新しい語彙を作る場合は、同じ3ファイル構成で新設し、
`run-tests.sh` が自動で拾います（`*-tests.factor` を
走査するため、登録作業はありません）。

名前の衝突に注意してください。過去の例です。

- `chord` / `voice` はクラス名と衝突するので、内部名は
  `chord-event` / `voice-part`、著述語は別に用意
- `roll` はカーネル語なので著述語は `drum-roll`
- `f` / `p` は汎用語なので強弱は `forte` / `piano`

## 4.2 作法（BeautifulFactor）

- **すべての語にスタック効果を書く**。`::` の局所変数形でも
  効果宣言は必須です。
- 小さな語をパイプラインでつなぐ。スタックの入れ替え
  （`rot` `pick` `roll` など）が増えたら、コンビネータか
  局所変数で書き直す合図です。
- 私的ヘルパーは `<PRIVATE ... PRIVATE>` の中へ。
- 配列リテラル `{ }` の中では語は実行されません。
  タプルは `boa`、配列は `narray` / `1array` / `2array`
  などでリテラルの外で作ります。
- 検証は読むのではなく実行で。新しいプロセスで読み込んで、
  再起動バナー（`Restarts were invoked...`）が出ないことを
  確かめます。出たら `USING:` が不足しています。

## 4.3 テストの書き方と落とし穴

テストは `tools.test` の `unit-test` です。

```factor
USING: tools.test music.notation.pitches ;
{ 5/4 } [ e4 ratio>> ] unit-test
```

最大の落とし穴はこれです。**`tools.test` は、すでに
ロード済みの語彙のテストしか実行しません**。ロードせずに
テストを呼ぶと、静かに何も実行されず、空の出力が成功に
見えます。2026年12月に実際に踏んだ罠です。

対策は `./run-tests.sh` を使うことです。各語彙を別プロセスで
ロードしてからテストし、`Unit Test:` ブロックを数え、
0件なら失敗にします。手で回すときも、件数が出ているか
必ず見てください。

新しい語には、少なくとも次のテストを付けます。

1. 通常の入力での結果
2. 境界（空・最小・最大）
3. 射影に触るなら、往復（出して読み戻す）か損失の明記

## 4.4 対応表とSpace同期データの更新

射影の振る舞いを変えたら、対応表を更新します。
正本は `tools/correspondence.py` の構造化データで、
`CORRESPONDENCE.md` は生成物です。

```sh
python3 tools/correspondence.py   # CORRESPONDENCE.md を再生成
./run-tests.sh                    # 再生成差分チェックを含む
```

作曲エディタが使う定数（調律表・楽器表・指摘の種類など）は、
本体から生成して同期します。

```sh
python3 tools/sync-space-data.py          # 再生成
python3 tools/sync-space-data.py --check  # ずれの検出のみ
```

手で写すと必ずずれます。定数を変えたら再生成し、
エディタ側のテスト（`bun test`）も回してください。

最後に、生成物（`.mid`、生成された `.factor` / `.ly`）は
リポジトリに混ぜないでください。デモ実行で作業ディレクトリに
出てきたら、消すか除外します。

# 付録 困ったときは

| 症状 | たいていの原因 |
|---|---|
| `No word named 'q,'` | カンマの前に空白がない（`q ,` と書く） |
| `No word named 'hihat'` | 楽器名は `hihat-closed` / `hihat-open` |
| 再起動バナーが出る | `USING:` 不足。バナーの指示どおり足す |
| テストが空で「成功」 | 語彙未ロード。`./run-tests.sh` を使う |
| `factor` が素因数分解を始める | GNU coreutils版。実行ファイルを指定 |
| 音が平均律とずれる | 仕様です。調律表の比で鳴っています。平均律で鳴らすなら equal 表 |
| MusicXMLで比が消える | 仕様です。対応表（CORRESPONDENCE.md）参照 |
| 打楽器と有音高が崩れる | 同じ譜表に混在。譜表を分ける |
| `voice-leading` が `f` を返す | 解なし。`voice-leading/explain` で競合する制約を見る（3.10節） |
| 説明の核が空 | 領域自体の矛盾（音域・バス音・構成音）。指定を見直す |
| `dependents-of` が終わらない | 依存事実の循環。`factor.logic-demo` はタブリングなし（3.10節） |

それでも分からないときは、`examples/` の近いデモを
実行して、出力を変えながら確かめるのが近道です。
