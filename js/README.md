# 実験：Factor をブラウザ上の JavaScript で実行する

このブランチ（`factor-js`）は、Factor Music Words をブラウザで
動かす実験専用のメインブランチです。本体の `main` には影響しません。

## 可行性調査（2026-12-03）

- Factor 本体（C++ の VM＋イメージ方式）を WebAssembly 化する
  公式の取り組みは存在しない。Emscripten で VM を移植するのは
  実験の規模を超えるため、対象外とする。
- 先行例：fjsc（Chris Double、2006年）。Factor の部分集合を
  JavaScript へコンパイルするコンパイラで、ブラウザ上で動作した。
  「部分集合なら JS で動く」ことの実証になっている。
- 本実験は次の2路線のどちらか（または併用）で進める。
  - 路線A：JavaScript 製の Factor 部分集合インタプリタ。
    トークナイザ／パーサ（`: ; [ ] { }`、スタック効果宣言）、
    辞書、データスタック、主要コンビネータを実装し、実際の
    .factor ソースを読み込んで実行する。
  - 路線B：Factor → JavaScript トランスパイラ。factor.lean
    （Lean 橋）と同型の記号スタック実行で JS を生成する。
- 精度の問題：music ボキャブラリは有理数の厳密演算が前提
  （9/8 など）。JavaScript の number（倍精度浮動小数）では
  厳密にならないため、BigInt ベースの有理数型を実装する。

## 段階計画（案）

- Stage 1：最小インタプリタ（パーサ＋スタック＋辞書＋基本語）。
  Node.js 上で単体テストを通す。
- Stage 2：有理数型＋music コア語。Frère Jacques の計算値が
  Factor 原版と一致することを確認する。
- Stage 3：トルコ行進曲のイベント出力（1,614件）がゴールデンと
  一致することを確認する。
- Stage 4：ブラウザページ（入力欄＋実行＋結果表示。可能なら
  WebAudio での再生）。

## 状態

- 2026-12-03：ブランチ作成、計画のみ。実装は Stage 1 から。
- 2026-12-03：Stage 1 実装済み（路線A）。`js/factor.js` が最小
  インタプリタ（トークナイザ＋構造パーサ、辞書、データスタック）。
  対応：`:` 定義（スタック効果は記録）、再帰、quotation、配列
  リテラル、シャッフル語一式、算術・比較、map/filter/each/reduce、
  call/dip/keep/bi/bi@/cleave/if/when/unless/curry/compose/times、
  replicate、`(名前)` 形式のワード名、注釈 `call( a -- b )` の
  読み飛ばし、USING:/USE:/IN: ヘッダとコメント。`::` 定義は
  パースして保持するが、実行は Stage 2 までエラーにする。
  数値は Stage 1 では JavaScript の number（有理数リテラルは
  浮動小数として読む）。`js/test.js` の Node テスト72件が全件合格。
  実ファイルの smoke test：本物の music.factor を読み込み、
  :: を使わないワードが動作した（total-dur = 4、retro の音高
  [1, 5/4, 9/8, 1] が Factor 原版・Lean 橋の検証値と一致）。
- 2026-12-03：Stage 2 実装済み。有理数型 Rat（BigInt の分子・
  分母、常時約分）を導入し、整数・有理数・浮動小数の混合演算を
  Factor の数値塔に合わせた（割り切れない除算は有理数になる、
  >float、ceiling/floor 含む）。`::` ローカルを実行可能にし
  （quotation は書かれた場所のローカルを捕捉。ローカル名 f が
  偽オブジェクトを遮蔽する Factor の規則も再現）、music の
  全13ワードが本物の music.factor のまま動作することを確認：
  up 3/2 の音高 [3/2, 27/16, 15/8, 3/2]、augment の total-dur
  = 6、freqs（>float 経由）など Lean 橋の検証値と一致。
  テストは100件全件合格。おまけに music.forms も全ワード動作
  することを確認した（canon、再帰の rondo、ostinato 含む）。
- 2026-12-04：Stage 3 実装済み。examples/turkish-march.factor
  （自己完結、122小節＋声部組立）がそのまま動作するよう
  map-index、narray、third/first3 等と MAIN: の読み飛ばしを
  追加。本物の Factor で生成したゴールデン
  （js/turkish-golden.txt、start/midi/dur の1,614行）と
  js/turkish-check.js で照合し、全イベントが多重集合として
  一致。さらに順序まで含めた照合でも完全一致した。
  単体テストは104件全件合格。
- 2026-12-04：Stage 4 実装済み。ブラウザページを追加：
  js/page.html が正本で、js/build-page.js が factor.js を
  インライン化した単一ファイル js/index.html を生成する。
  ページ上で Factor ソースを編集・実行でき、出力とスタックを
  表示。プリセット2種（music 語彙＋フレール・ジャックの
  デモ／トルコ行進曲）を本物のソースのまま埋め込み、
  トルコ行進曲は WebAudio で再生できる（右手=triangle、
  左手=sine、116 BPM、イベントはページ内のインタプリタが
  生成）。埋め込みソースの動作は Node で検証済み
  （total-dur 4、up の音高、イベント数1,614）。
