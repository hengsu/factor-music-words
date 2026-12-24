# VERIFICATION — chapter1.md のコードブロック検証記録

実施日: 2026-12-19。環境: Factor 0.100（実行ファイル `factor`、
語彙ルートはリポジトリ直下）、Lean 4.35.0
(`~/.elan/bin/lean`、core のみ、Mathlib 不使用)。
橋は PATH 上の `lean` を呼ぶため、検証コマンドでは
`PATH="$HOME/.elan/bin:$PATH"` を付けた。

## Factor ブロック

| ブロック | 検証方法 | 結果 |
|---|---|---|
| §1.1 music 定義 (note/pitch/dur/transpose-note/up/retro/total-dur) | `music/music.factor` 原文と照合 (逐語一致。コメント行含む) | PASS |
| §1.1 実行例3件 (up/retro/total-dur) | `factor -roots=$PWD -e='USING: music ... ; { { 1 1 } ... } dup 3/2 up . ... retro . ... total-dur .'` | PASS。出力は章の引用と一致 (`{ { 1+1/2 1 } { 1+11/16 1 } { 1+7/8 1 } { 1+1/2 1 } }` / `{ { 1 1 } { 1+1/4 1 } { 1+1/8 1 } { 1 1 } }` / `4`) |
| §1.2 LEAN-TYPES: 宣言 | `music/music.factor` 原文と照合 | PASS (逐語一致) |
| §1.5 rest-note / rest-note? | `music/forms/forms.factor` 原文と照合。加えて `factor -roots=$PWD -e='USING: music.forms ... ; 1 rest-note . { { f 1 } { 1 1 } } first rest-note? .'` → `{ f 1 }`, `t` | PASS |
| §1.6 LAWS: 抜粋 | `music/music.factor` 原文と照合 (省略は `...` で明示) | PASS |
| §1.6 verify-factor-vocab 実行と報告 | `PATH=... factor -roots=$PWD -e='USING: factor.lean prettyprint assocs kernel io ; "music" verify-factor-vocab dup "proved" of . ...'` (出力保存: `work/verify-music.txt`) | PASS。proved 5件 (law_retro_retro, law_transposeNote_one, law_stretchNote_one, law_totalDur_singleton, law_totalDur_seq)、unproved { law_totalDur_up }、passed 8件、failed/unsupported/dependencies 空。errors には未証明法則の unsolved goals 行が入る (章では引用していない) |
| §1.6 V: double 例 | ファイル形式で実行 (下記「V: 例に関する注意」参照): 章のファイル内容そのままを `scratch-demo/scratch-demo.factor` として置き、`factor -roots=$PWD scratch-demo/scratch-demo.factor` | PASS。出力は章の引用と逐語一致: 再入報告2回 (`proved`/`passed` 空、errors に re-entrant 理由) の後に外側報告 `{ "law_double" }` / `{ "doubleThree" }` / `{ }` |

### V: 例に関する注意 (実測で判明)

- 型環境なしでは `errors: { "no Lean type for slot: x" }` で止まる
  (章 §1.2 の記述の根拠)。
- CASE の Lean 式は `double 3` では「no Lean output for diff case」で
  失敗し、`double (3 : Rat)` と型注釈を付けると合格する。章は後者を引用。
- 同じ内容をファイルに書いてスクリプトとして実行すると、以前は
  verify-word の reload-closure がそのファイル自体を再読み込みし、
  verify-word の呼び出しごと再実行されて無限再帰になった
  (Retain stack overflow を実測)。橋に再入ガードが入って修正済み
  (2026-12-19、main `a664fe6`) のため、章はファイル実行の形に書き換えた。
  再検証 (2026-12-19): repo には触れず、語彙ルート相当の
  スクラッチ作業場
  (`factor` は repo の `factor/` へのシンボリックリンク、
  `scratch-demo/scratch-demo.factor` は章のファイル内容そのまま) で
  `PATH="$HOME/.elan/bin:$PATH" factor -roots=$PWD scratch-demo/scratch-demo.factor`
  を実行し、終了コード0。内側の再入呼び出しの報告が2回表示され
  (再読み込みのたびにトップレベル呼び出しが再実行されるため。
  `reentrant` 印付き、errors に理由)、最後に外側の本物の報告
  (proved { law_double }、passed { doubleThree }、errors 空) が出た。
  章の出力引用はこの実出力と逐語一致。章のコマンド表記 `factor` は
  Factor 0.100 実行ファイルの一般形で、検証では上記フルパスを使った。

## Lean ブロック

章中の ```lean ブロック7件のうち、宣言でない法則文1件
(§1.5 の `∀ (p : Phrase) (r : Rat), ...`) を除く6件を連結し
(`work/chapter-lean-blocks.lean`)、`~/.elan/bin/lean` でコンパイル。

| ブロック | 結果 |
|---|---|
| §1.2 Note/Phrase 前置き | PASS (`music/music-lean-prelude.lean` 原文と逐語一致) |
| §1.3 翻訳出力7定義 | PASS。橋の実出力から引用: verify-factor-vocab 報告の `translation` を保存 (`work/translation.lean`, 945行) し、該当 def 行 (note/pitch/dur/transposeNote/up/retro/totalDur) を逐語引用 |
| §1.4 law_transposeNote_one | PASS。公理: [propext, Classical.choice, Quot.sound]、sorryAx なし |
| §1.4 law_transposeNote_comp | PASS。公理: [propext, Classical.choice, Quot.sound]、sorryAx なし |
| §1.4 law_retro_retro | PASS。公理: [propext] のみ、sorryAx なし |
| §1.4 #print axioms と出力 | PASS。出力は実測と逐語一致 |
| §1.4 ゴール表示3件 | PASS。`trace_state` を挿入した複製で実測し、表示と一致 |
| §1.5 law_totalDur_up の文 | 文自体は型検査を通ることを scratch で確認 (`sorry` 付き複製、警告のみ)。章では未証明として提示し、証明は引用していない |

## 計画からの変更点

- 当初案の「double x = 2 * x」型の法則は使わなかった:
  core Lean の Rat には `Rat.two_mul` が無く、自動証明パレットでも
  閉じないことを実測したため、V: 例の法則は `double x = x + x` にした。
- law_totalDur_up は「証明不可能」ではなく「自動パレットでは未証明」
  として提示 (帰納法タクティクを添えれば証明可能なはずで、
  同語彙の law_totalDur_seq がその実例)。

## 読者テスト反映の改稿 (2026-12-19)

新規追加・変更した記述の検証:

| 項目 | 検証方法 | 結果 |
|---|---|---|
| §1.5 `freq-of` 定義、`LEAN-PRELUDE-FILE:` 行、§1.5 `law_totalDur_seq` の name/statement、§1.6 `CASES:` totalDur ケース | `music/music.factor` 原文と `grep -F` 照合 | PASS (逐語一致。tactic 本文と CASES 後続ケースは `...` で省略明示) |
| §1.6 再入報告が2回出る理由 | 章ファイルにマーカー print を入れた複製をスクリプト実行し、トップレベル実行回数を数えた。検証中ファイルは2回再実行される (宣言再読み込み時と、翻訳時の語彙読み込み時。翻訳単体 `factor-files>lean` でも未読み込み語彙のファイルが再実行されることを別途確認)。既に読み込み済みの語彙では再実行は1回になることも確認 | PASS。章は「この例では2回」と限定して記述 |
| 再入メッセージ全文 | 章ファイルの末尾を `"errors" of [ print ] each` に変えた複製を実行 | PASS。全文は `re-entrant verification skipped: verify-word on double is already in progress; this call was re-executed by the outer call's reload, and the outer call's report is the result`。prettyprint (`.`) は長い文字列を省略表示する |
| §1.6 `double 3` (型注釈なし) でも合格 | CASE の lean 式を `double 3` に変えた複製を実行。加えて Lean 単体で `#eval double 3` → `6` | PASS。旧記録の「`double 3` では失敗」は現在の橋では再現せず、章は注釈を明示のためと記述 |
| §1.3 数値リテラル `0` の型 | 翻訳出力 `List.foldl (fun acc n => (acc + dur n)) 0 phrase` が型検査を通ること (既存 Lean ブロック検証) と、蓄積値型が `dur` の戻り型 `Rat` であることから | PASS |
| §1.7 範囲表 | `factor/lean/lean-docs.factor` (HELP) の Stage 記述と照合 | PASS。正確な一覧は HELP へ誘導 |
| 章の V: 例の出力引用 | 改稿後に chapter-root で再実行 | PASS。引用と逐語一致 (再入報告2回 + 外側報告) |

## 読者テスト2反映の再改稿 (2026-12-19)

新規追加・変更した記述の検証:

| 項目 | 検証方法 | 結果 |
|---|---|---|
| §1.2 宣言取り違え (Note フィールド順 dur/pitch) | スクラッチ語彙 `swap-demo` (repo の factor/ へ symlink) で前置きのフィールド順だけ入れ替え、`verify-factor-vocab` 実行 | PASS。proved { law_retro_retro }、unproved { law_transposeNote_one, law_transposeNote_comp } (errors は unsolved goals)、passed { totalDurSym }、failed { totalDurAsym, transposeAsym }、unsupported { }。型検査 (L0) は通る |
| §1.2/§1.6 L2 比較方式 | `factor/lean/lean.factor` の (value>string) と #eval 正準化、`lean-docs.factor` HELP の L2 記述と照合 | PASS。正準表示形の文字列比較。Repr が Lean 側表示、DecidableEq/BEq は等号・所属判定の翻訳と decide 用 |
| §1.4 自動パレットで閉じる法則 | `music/music.factor` の LAWS 一覧 (law_transposeNote_comp は無し) と §1.6 報告の proved 一覧 | PASS。retro/one は proved、comp は未宣言 |
| §1.2 Inhabited の用途 | lean.factor の getD モデル化 (List.getD / Option.getD) を確認 | PASS。本章ワードには不要、既定値要求時のためと記述 |

---

# VERIFICATION — chapter2.md のコードブロック検証記録

実施日: 2026-12-19。環境は第1章と同じ (Factor 0.100、Lean 4.35.0
core のみ)。作業場は スクラッチ作業場
(`factor` と `music` は repo へのシンボリックリンク、`seq-demo/` は
章のファイルそのまま)。repo は無変更。

## Factor ブロック

| ブロック | 検証方法 | 結果 |
|---|---|---|
| §2.1 seq-demo 定義3件と LEAN-TYPES: | 章の seq-demo ファイル全体と逐語一致 (下記 §2.6) | PASS |
| §2.1 実行例3件 (long-notes/pitches/asc) | ch2-root で `factor -roots=$PWD -e='USING: seq-demo music music.forms ... ; { { 1 1/2 } { 9/8 1 } { 5/4 2 } } long-notes . ... pitches . { 3 1 2 1 } asc . ...'` | PASS。出力は章の引用と一致 (`{ { 1+1/8 1 } { 1+1/4 2 } }` / `{ 1 1+1/8 1+1/4 }` / `{ 1 1 2 3 }`) |
| §2.4 rondo 定義 | `music/forms/forms.factor` 原文と照合 | PASS (逐語一致) |
| §2.4 rondo 実行例2件 | 同上 -e で `rondo .` 2件 | PASS (`{ { 1 1 } { 1+1/8 1 } { 1 1 } { 1+1/4 1 } { 1 1 } }` / `{ { 1 1 } }`) |
| §2.4 forms 全体が検証対象にならない | rondo を使う語彙 `rondo-demo` (型環境は既知の music+forms 環境全体を宣言) で `verify-factor-vocab` | PASS。unsupported `{ "not" }`、errors `untranslatable: not on Rat (in vocabulary music.forms)`、translation 空、法則未証明・ケース不合格。依存取り込みは語彙単位で全体が止まる |
| §2.5 demo-sort 12ケース | repo 直下で `"factor.lean.demo-sort" verify-factor-vocab` | PASS。proved `{ law_sortLen }`、passed 12件 (desc/inv/stable/cmp/before)、failed/unsupported 空 |
| §2.6 seq-demo ファイル全体 | 章のブロックと `ch2-root/seq-demo/seq-demo.factor` を逐語比較 | PASS (完全一致) |
| §2.6 verify-factor-vocab 報告 | ch2-root で `"seq-demo" verify-factor-vocab`、proved/unproved/passed/failed/unsupported/dependencies を表示 | PASS。proved 14件 (music 5件 + seq-demo 9件)、unproved `{ law_totalDur_up }` (music 側・タクティクなし)、passed 13件、failed/unsupported 空、dependencies `{ "music" }`。章の引用はこの実出力の整形 |
| §2.6 同名法則の衝突 | seq-demo 側の法則名を `law_totalDur_up` (タクティク付き) にして検証 | PASS。errors に `conflicting laws entry "law_totalDur_up": vocabulary music vs vocabulary seq-demo`、全体が止まる。章は名前を変えた理由として記述 |

## Lean ブロック

章中の theorem ブロック5件 (law_up_fusion / law_totalDur_up /
law_rondo_length / law_asc_sorted と #print axioms) を、
橋の前置き + music 前置き + 翻訳定義の後ろに連結して
(`work/ch2-chapter-lean.lean`) `~/.elan/bin/lean` でコンパイル。

| ブロック | 結果 |
|---|---|
| §2.1 翻訳定義3件 (longNotes/pitches/asc) | PASS。verify-factor-vocab 報告の translation (`work/ch2-translation.lean`, 952行) から逐語引用 |
| §2.2 法則文6件 | 文自体は §2.6 の検証で型検査を通り、全件 proved (タクティクなし = パレット) |
| §2.2 補題名6件 (List.map_append / append_assoc / reverse_append / length_map / filter_filter / length_mergeSort) | `#check` で実在と型を確認。PASS |
| §2.3 law_up_fusion (帰納法) | PASS。公理 [propext, Classical.choice, Quot.sound]、sorryAx なし。タクティクなしでは未証明に残ることも実測 (下記) |
| §2.3 ゴール表示 | `trace_state` 入り複製 (`work/ch2-goals.lean`) で実測し、cons 場合の表示と一致 |
| §2.3 law_totalDur_up (一般化した補助命題 + 帰納法) | PASS。公理は標準公理のみ、sorryAx なし |
| §2.4 rondo 翻訳定義 | PASS。`factor-files>lean` で music/music.factor + rondo 定義のみのファイル (`work/ch2-rondo/`) を翻訳した実出力から逐語引用 |
| §2.4 law_rondo_length | PASS。公理 [propext, Quot.sound]、sorryAx なし (`Nat.succ_mul` は未使用 simp 引数の linter 警告のみ) |
| §2.5 SortedBy 定義 | PASS。`factor/lean/prelude/bridge-prelude.lean` 原文と逐語一致 |
| §2.5 List.Sorted の不在 | `#check @List.Sorted` → Unknown constant。PASS |
| §2.5 law_asc_sorted (pairwise_mergeSort + 述語の橋渡し) | PASS。公理は標準公理のみ、sorryAx なし。タクティクなしでは未証明に残ることも実測 (下記) |

## パレットのみでの未証明 (実測)

seq-demo の初版 (タクティク欄なし) で検証した結果:
proved は §2.2 の6件 (+ music 5件)、unproved は
`law_totalDur_up` / `law_up_fusion` / `law_asc_sorted` の3件、
passed は13件全件。章の「自動では閉じない」記述の根拠。

## 計画からの変更点

- 当初案の「整列性は core Lean では証明できない (mergeSort の
  整列性補題が無い)」は実測で誤りだった。Lean 4.35.0 の
  標準ライブラリには `List.pairwise_mergeSort` があり、
  推移性・全順序性の証明と `Pairwise`→`SortedBy` の橋渡しを
  書けば整列性は証明できる。章は「パレットでは閉じず、
  材料は標準ライブラリにあるが述語の形が違うため橋渡しが要る」
  という実測通りの記述に変えた。境界として、任意の比較関数に
  ついては整列性が言えないことを明記した。
- rondo は music.forms 全体としては検証できず (rest-note? が
  阻む)、翻訳定義は music + rondo 定義のみの翻訳から引用した。
  この巻き添え自体を章の境界として記述した。
- law_totalDur_up は同名宣言の衝突のため seq-demo 側では
  `law_totalDur_up_ind` と改名した (衝突は実測済み)。

## 第2章 読者テスト反映の改稿 (2026-12-19)

新規追加・変更した記述の検証:

| 項目 | 検証方法 | 結果 |
|---|---|---|
| §2.1 `seq` 定義と翻訳 | `music/music.factor` 原文照合、翻訳出力 `ch2-translation.lean` の `def seq` 行 | PASS。`append` / `(phrase1 ++ phrase2)` |
| §2.1 前置きの出所 | seq-demo に `LEAN-PRELUDE-FILE:` が無いこと、翻訳出力に橋前置き (SortedBy/ordOfLe/leOfCompare) と music 前置きが含まれること、lean.factor の取り込みコメント (前置きマージ) | PASS |
| §2.1 `ordOfLe` / `leOfCompare` 定義 | `factor/lean/prelude/bridge-prelude.lean` 原文照合 | PASS (逐語一致、doc コメントは省略) |
| §2.3 music 側にタクティクを添えれば証明済みになる | スクラッチ複製 `music-tactic-root/` (music 語彙複製 + `law_totalDur_up` に §2.3 のタクティク添付) で `verify-factor-vocab` | PASS。proved に `law_totalDur_up`、unproved 空。repo は無変更 |
| §2.4 omega のゴール形 | `trace_state` 入り複製で simp 後・omega 前のゴールを表示 | PASS。積 `r.length * es.length` が両辺に同形で現れ、残りは線形 |
| §2.4 再帰範囲 (複数呼び出し可、残りの残りは不可) | スクラッチ語彙 `rec-root/rec-demo`: `twice-len` (rest への再帰2回) と `skip-len` (rest rest への再帰) | PASS。twice-len 単体は errors/unsupported 空。skip-len は `unsupported recursion: skip-len: recursive call argument for ...` と報告。lean.factor の (validate-case) と lean-docs HELP とも一致 |
| §2.5 安定性の材料 | Lean 4.35.0 標準ライブラリ源 `Init/Data/List/Sort/Lemmas.lean` を確認 | PASS。`List.sublist_mergeSort` / `pair_sublist_mergeSort` / `mergeSort_zipIdx` が存在。章は「材料はあるが証明は試みていない」と記述。stable-case の内容は demo-sort 原文照合 |
| §2.6 USING: の出所 | Factor で `vocabulary>>` を実測 | PASS。filter/map/empty?/first/rest = sequences、sort-with = sorting、<=> = math.order、>= = math |
| §2.6 ファイル実行形 | ch2-root に `run-seq-demo.factor` (章の内容そのまま) を置き `factor -roots=$PWD run-seq-demo.factor` | PASS。終了コード0、報告は章の引用と一致 (proved 14件、unproved { law_totalDur_up }、passed 13件、failed/unsupported 空、dependencies { "music" }) |
| §2.6 `"shape" "list"` の意味 | lean.factor の (value>string-top) と正準化コメントを確認。加えて shape 欄を除いた複製 `shape-root/` で検証 | PASS。要素2つの列と組の表示区別のための欄。pitches-single は欄なしでも合格 (passed に含まれる) |
| §2.6 スロット型の衝突 | lean.factor の取り込みコメント (同一スロット異型・同名異内容は衝突として報告、同一再宣言はマージ) | PASS。法則名衝突は既存記録で実測済み |
| §2.6 `dependencies` 欄 | lean.factor の報告構成と実出力 | PASS。取り込まれた依存語彙の一覧 |

---

# VERIFICATION — chapter3.md のコードブロック検証記録

実施日: 2026-12-19。環境は第1章と同じ (Factor 0.100、Lean 4.35.0
core のみ)。作業場は スクラッチ作業場
(`factor` と `music` は repo へのシンボリックリンク、`comb-demo/` は
章のファイルそのまま)。repo は無変更。

## Factor ブロック

| ブロック | 検証方法 | 結果 |
|---|---|---|
| §3.1 comb-demo 数値ワード8件と実行例 | ch3-root で `factor -roots=$PWD -e='USING: comb-demo ... ; 10 3 dip-sum . ...'` | PASS。14 / 21 / 31 / 31 / 32 / 22 / 13、章の引用と一致 |
| §3.3 binary / variations 定義 | `music/forms/forms.factor` 原文照合 | PASS (逐語一致)。forms 全体は rest-note? のため検証対象外 (第2章記録) のため comb-demo に写した |
| §3.3 canon の dip 形 | `music/forms/forms.factor` 原文照合 | PASS。`n <iota> [ [ phrase delay interval ] dip (canon-voice) ] map` |
| §3.4 型宣言なし quot スロット | スクラッチ語彙 `noquot` で verify | PASS。errors `no Lean type for slot: quot` |
| §3.5 tri の報告 | スクラッチ語彙 `comb-bad` (tri-sum) で verify | PASS。unsupported `{ "tri" }`、errors `untranslatable word: tri (in vocabulary comb-bad)` |
| §3.5 範囲外一覧 (tri/tri@/tri*/bi*/spread/2dip/3dip/execute) | 各定義を単体で factor>lean 翻訳 | PASS。全件 `untranslatable word: <名前>` |
| §3.5 apply-quot 直接 call の不具合 | スクラッチ語彙 `apply-bad` で verify、errors 全文を print | PASS。`output type mismatch in word: apply-quot (got Phrase, want Phrase)`。原因は lean.factor (exec-call) の `split-subseq` 結果が slice のまま型文字列と比較されること (コード確認 + Factor で slice 型を実測) |
| §3.5 計算で作った関数値の call | `x quot [ ] compose call` を単体翻訳 | PASS (翻訳不可)。bounds-error で報告される |
| §3.5 ローカル直接参照 `[ y + ] call` | Factor 実行と単体翻訳 | PASS。Factor 側でスタック効果不一致となりコンパイル不可。翻訳も bounds-error |
| §3.5 call 注釈と効果の食い違い | `call( a b -- c )` の定義を Factor 実行 | PASS。Factor 側でコンパイル失敗。橋は注釈を翻訳に使わない (lean.factor (exec-call) は quot の型のみ使用) |
| §3.6 comb-demo ファイル全体 | 章のブロックと `ch3-root/comb-demo/comb-demo.factor` を逐語比較 | PASS (完全一致) |
| §3.6 verify-factor-vocab 報告 | ch3-root で `factor -roots=$PWD run-comb-demo.factor` | PASS。proved 18件 (music 5件 + comb-demo 13件、タクティク添付は law_applyViaMap のみ)、unproved `{ law_totalDur_up }`、passed 21件 (music 8件 + comb-demo 13件)、failed/unsupported 空、dependencies `{ "music" }`。章の引用はこの実出力の整形 |

## Lean ブロック

章中の theorem ブロック3件 (law_bi_cleave / law_variations_one /
law_applyViaMap) を、橋の前置き + music 前置き + 翻訳定義の後ろに
連結して (スクラッチ作業場)
`~/.elan/bin/lean` でコンパイル。

| ブロック | 結果 |
|---|---|
| §3.1/§3.2/§3.3/§3.4 翻訳定義 (dipSum 等8件、up、compose3a/b、upCurry、repDemo、binaryDemo、variationsDemo、applyViaMap、voiceDemo、voicesDemo) | PASS。verify 報告の translation (`ch3-translation.lean`, 979行) から逐語引用 |
| §3.2 法則文6件 + compose 結合律 + upCurry | §3.6 検証で全件 proved (タクティクなし = パレット) |
| §3.2 law_bi_cleave (rfl) | PASS。公理 [propext, Classical.choice, Quot.sound]、sorryAx なし |
| §3.4 law_variations_one (β簡約 + simp [seq]) | PASS。公理 [propext] のみ。ゴール表示は trace_state 入り複製 (`ch3-goals.lean`) で実測一致 |
| §3.4 law_applyViaMap | タクティクなしでは unproved に残ることを実測。`intro p q; rfl` 添付で proved。公理依存なし |
| §3.4 law_voicesDemo_length / law_variations_nil / law_binaryDemo | §3.6 検証で proved (パレット) |

## 計画からの変更点

- 当初案の tri / spread は橋にテンプレートが無く、境界として
  記述した (対応は dip/keep/bi/bi@/cleave/compose/curry/call)。
- 引用型スロットの直接 call (`apply-quot`) は橋の不具合
  (slice 型のままの型比較) で翻訳できなかった。章はこれを
  境界として正直に示し、実例は map 経由の variations-demo /
  apply-via-map に置いた。
- ローカル捕捉は Factor の意味論上 `[ y + ] call` の形では
  書けず、curry 固定と canon 型 dip 差し込みの2形で示した。

## 第3章 読者テスト反映の改稿 (2026-12-19)

新規追加・変更した記述の検証。作業場は `ch3-root/` のスクラッチ語彙
(gen-cleave / gen-compose / gen-seq / gen-var / rewrite-demo /
spread-demo / wrong-demo / wrong2-demo) と Lean 複製
(ch3-varlaw.lean / ch3-palette.lean、いずれも ch3-proofs.lean 土台)。
repo は無変更、アップロードなし。

| 項目 | 検証方法 | 結果 |
|---|---|---|
| 冒頭・§3.2 一般法則の範囲 | 変数引用の `bi` / `cleave` / `compose` 語彙を単体 verify | PASS (翻訳不可)。いずれも bounds-error 報告。一般 bi=cleave 法則は現状述べられない |
| §3.1 命名規則・spread 実例 | Factor 実行 `1 2 { [ 1 + ] [ 2 * ] } spread`、`tri` / `tri@` / `tri*` | PASS。2 4 / 11 20 13 / 2 3 4 / 2 4 6 |
| §3.2 curry の順序 | Factor 実行 `10 3 [ - ] curry call` | PASS。7 (= 10 - 3、頂上 y が固定され第2オペランド) |
| §3.3 call 注釈名の無関係 | 注釈を `call( p -- q )` に変えた gen-var で verify | PASS。翻訳 `variationsDemo` は原文と同一。lean.factor (exec-call) は注釈を使わない |
| §3.4 head! 空列 | Lean `#eval List.head! ([] : List Note)`、Factor `{ } first` | PASS。Lean は既定値 ⟨1, 1⟩、Factor は例外 |
| §3.4 任意長 quots 長さ法則 | gen-var で主張のみ宣言 (パレット失敗を実測)、ch3-varlaw.lean でタクティク添付証明 | PASS。`simp only [...]` で証明、公理 [propext] のみ。連結法則はパレット失敗のみ実測し章では未提示 |
| §3.4 パレット失敗の理由 | lean.factor (palette) 定義確認、ch3-palette.lean で rfl / decide / simp [applyViaMap] / intro+simp を個別実行 | PASS。rfl は ∀ ゴールに不可、decide は Decidable 合成不可、simp は `[q p].head! = q p` で停止 (intro 後も同じ) |
| §3.4 canon 断片 | `music/forms/forms.factor` 原文照合 (canon / (canon-voice) 定義とコメント) | PASS。delay=遅延量、interval=移調比、k=声部番号、interval^k 移調 + k*delay 遅延 |
| §3.5 書き換え (tri/bi*/2dip/tri@/3dip) | rewrite-demo で verify (法則4件+ケース) | PASS。翻訳でき法則はパレットで証明済み (括弧は展開形に一致させた文)。3dip 入れ子も翻訳確認 |
| §3.5 変数 spread 不可 | spread-demo (`zip [ dup first swap second call ] map`) で verify | PASS (翻訳不可)。`untranslatable: call on a computed function value` |
| §3.5 execute と call | Factor で declared-effect 実測 | PASS。execute `( word -- )`、call `( callable -- )`、共に kernel |
| §3.5 誤った引用型宣言 | wrong-demo (戻り型誤宣言)、wrong2-demo (`[ dup ]` ケース) で verify | PASS。前者は翻訳時 `output type mismatch (got List Phrase, want Phrase)`、後者はケース failed + errors に `wrong-values` |
| §3.5 複数入出力の範囲 | lean.factor (exec-call) コード確認 | PASS。型文字列を最初の `→` で割り引数1つ。複数入出力は未検証と記述 |
| §3.6 ケース対応・shape 不要 | 既存 comb-demo 検証 (shape 欄なしで全ケース合格) と ch2 記録の shape 意味 | PASS。結果は音符の列で組表示と紛れない |
| 改行で割れたトークン | 原文でインラインコード跨ぎ28行を実測。散文を結合し、コードスパン・英単語を割らない折り返しに変更 | PASS。改稿後インラインコード跨ぎ0行。元のコードブロック34件は逐語保存、新規1件 (書き換え例) 追加 |

改稿後 chapter3.md は 706行 (589行から。追加記述と折り返し変更による)。

## apply-quot 不具合修正の反映 (2026-12-19)

橋の修正 (factor/lean/lean.factor (exec-call): split-subseq の第2結果を
split1 nip に変更。slice と文字列の比較失敗と、カリー化した型の分割の
両方を修正。手元の作業ツリーのみ、未コミット・未アップロード) を受けて
§3.5・§3.7 と冒頭・§3.4 の該当文を書き換えた。検証は repo 直下と
スクラッチ語彙ルート (repo の factor/ と music/ へ symlink)
で `PATH=$HOME/.elan/bin:$PATH factor -roots=$PWD` により実行。

| 項目 | 検証方法 | 結果 |
|---|---|---|
| §3.5 直接 call (Phrase 形) | スクラッチ語彙 apply-quot-demo (宣言・法則・ケース付き) で verify-factor-vocab | PASS。proved に law_applyQuot (music 法則5件と混在)、passed に applyQuot-case、failed 空。unproved は music 側 law_totalDur_up のみ。章の引用は該当分の抜粋で省略を明示 |
| §3.5 直接 call (Rat 形・回帰デモ) | repo 直下で `"factor.lean.demo-apply-quot" verify-factor-vocab` | PASS。proved { law_applyQuot }、passed { applyQuot-case }、failed/unproved/errors 空。タクティクなし |
| §3.5 等しさの法則 | スクラッチ語彙 eq-demo (apply-quot と apply-via-map 両定義、タクティク `intro p q; rfl`) で verify | PASS。proved に law_applyQuot と law_applyViaMap_eq_applyQuot、failed 空 |
| §3.5 カリー化した型 | スクラッチ語彙 curry-demo (`quot` は `Rat → Rat → Rat`、1段 call して関数型スロットへ) で verify | PASS。proved { law_applyCurried }、failed/unproved/errors 空。タクティクなし |
| 修正前のエラー文面 | 初稿時点の実出力の引用をそのまま保持 | 章の text ブロックは初稿の実測引用。修正後は再現しないため歴史として提示 |
| インラインコード跨ぎ | 機械検査 (フェンス外でバッククォート奇数行) | 0行 |

書き換え後 chapter3.md は 732行 (706行から)。repo は無変更
(橋の修正自体は別作業)、アップロードなし。

# VERIFICATION — chapter4.md のコードブロック検証記録

実施日: 2026-12-19。環境は第1章と同じ (Factor 0.100、Lean 4.35.0 core のみ)。
デモ語彙は スクラッチ作業場
(`factor` は repo の `factor/` へのシンボリックリンク) に置き、
repo は無変更。検証コマンドは
`PATH="$HOME/.elan/bin:$PATH" factor -roots=$PWD run2.factor` 形式。

| ブロック | 検証方法 | 結果 |
|---|---|---|
| §4.1 実在 TUPLE: 宣言5件 | `music/notation/model/model.factor` 原文照合 | PASS (逐語一致)。リポジトリ全体の `TUPLE:` は88件 (grep 実測、tests 除外)。`LEAN-TYPES:` を持つ music 配下ファイルは `music/music.factor` のみ |
| §4.1 tuple-demo 宣言・ワード | ch4-root/tuple-demo を verify-factor-vocab | PASS。翻訳出力 (構造体4件・定義9件) は実出力から引用。`marks` は `List (List Nat)`、`defaultPitch = ⟨ 0, 0, 0 ⟩`、`pitchValue?` は定数 true |
| §4.1 実行例5件 | Factor 実行 (exec.factor) | PASS。表示は章の引用と一致 (既定値スロット省略、`pitch?` は t / f) |
| §4.1 既定値 (label/wrapped) と C: | probe-demo を verify | PASS。`defaultLabel = ⟨ (str ""), false, [] ⟩`、`defaultWrapped = ⟨ ⟨ (str ""), false, [] ⟩, 3 ⟩`、`<label>` は boa と同じ構成子に翻訳 |
| §4.2 競合・型なしスロット | bad-conflict / bad-untyped を verify、errors を print | PASS。章の引用は全文と逐語一致 |
| §4.2 boa の型検査 | Factor 実行 `28 0 "x" pitch boa` | PASS。`bad-slot-value` 例外 (value "x", class rational) |
| §4.3 法則8件 | tuple-demo verify 報告 | PASS。全件タクティクなしで proved、unproved 空 |
| §4.3 段階的証明2件とゴール表示 | ch4-proofs.lean / ch4-goals.lean (trace_state) を lean で実行 | PASS。law_rebuild は公理依存なし、law_transpose_ratio は標準公理のみ、sorryAx なし。ゴール表示は実測と一致 |
| §4.4 tone 実行例・法則 | Factor 実行 + tuple-demo verify | PASS。`T{ tone { duration 2 } }` / `T{ tone { pitch 1+1/4 } { duration 1 } }`、law_restTone / law_makeTone 証明済み |
| §4.4 手書き帰納型 Event | ch4-proofs.lean に含めてコンパイル | PASS。Event.duration_rest は rfl、公理依存なし。橋が構造体のみ生成することは lean-docs HELP (Stage 7c) と翻訳出力で確認 |
| §4.5 セッター・継承・float | bad-setter / bad-inherit / bad-float を verify、errors を print | PASS。章の引用3件は全文と逐語一致。継承の実例 ensemble-group は model.factor:158 原文照合 |
| §4.5 セッターの別名効果 | Factor 実行 `28 0 1 pitch boa dup 2 >>ratio drop .` | PASS。`T{ pitch { step 28 } { ratio 2 } }` (複製側も変わる) |
| §4.5 述語の畳み込み | pred-demo を verify | PASS。List Rat 入力では false、Option Pitch 入力では Option.isSome に翻訳 |
| §4.6 tuple-demo 全文と報告 | 章のファイル内容そのままを verify | PASS。proved 8件、passed 6件、unproved/failed/unsupported/errors/dependencies 空。章の報告表示はラベル付き要点形式 (第3章と同じ) |

計画変更: 実在の notation model 語彙は検証宣言が無く型注釈なしタプルが多いため、
章は形を写した tuple-demo を題材とし、その旨を明記した。
tone.pitch は注釈 rational + 宣言 Option Rat が競合になることを実測し、
注釈なし + 宣言 Option Rat の形にした。
transpose-pitch / rebuild-pitch のローカル名 pitch はクラス名を隠して
boa が「computed class」エラーになるため p / i に変えた (章では触れていない)。

## 第4章 読者テスト反映の改稿 (2026-12-19)

新規追加・変更した記述の検証。作業場は `ch4-root/` のスクラッチ語彙
(swap-demo / swap2-demo / ann-demo / tag-demo / rec-demo / rec2-demo /
opt-demo / head-demo / event-demo) と Lean 複製 (一時ファイル)。
repo は無変更、アップロードなし。

| 項目 | 検証方法 | 結果 |
|---|---|---|
| §4.1 semi rational の根拠 | model.factor 冒頭コメント原文照合 | PASS。semi は 1/2 の倍数 (四分音)、step は整数。注釈はデモ追加と明記 |
| §4.1 ratio>> の振り分け・p/i | lean.factor 射影生成と既存記録 (ローカル名 pitch で boa が computed class エラー) | PASS |
| §4.1 probe-demo 全文 | 章のブロックと probe-demo.factor を逐語比較 | PASS (完全一致) |
| §4.1 boa と C: の効果 | リスナーで declared-effect 実測、repo 内 `^C: ` grep | PASS。`<label>` は `( text bold tags -- label )`、boa は `( slots... class -- tuple )`。repo 内 C: 宣言なし、boa は広く使用 |
| §4.2 注釈対応表・補完/競合規則 | lean.factor (resolve-slot-type) コード確認 + ann-demo verify | PASS。fixnum は unsupported 報告。float は宣言があっても報告 (コード確認)。array/sequence/object/注釈なしは宣言で補完、確定注釈は一致必須 |
| §4.2 step/semi 入れ替え | swap-demo (型宣言のみ入れ替え) / swap2-demo (注釈+宣言入れ替え) を verify | PASS。前者は boa 型不一致で停止。後者は検証通過、法則文は型不一致で unproved、ケース2件は合格 (差分テストで捕まらない) |
| §4.3 law_rebuild の rfl | 一時ファイル で intro+rfl | PASS。閉じる、公理依存なし。η変換は定義的 |
| §4.4 makeTone/restTone 翻訳 | opt-demo (wrap-tone 除外版) verify の translation | PASS。`⟨ some ratio, duration ⟩` / `⟨ none, duration ⟩` 逐語引用 |
| §4.4 Option 振り分け規則 | lean.factor (coerce-boa) コード確認 + opt-demo に wrap-tone (Option Rat 変数を代入) を追加して verify | PASS。リテラル f のみ none、他は some。Option 型変数の代入は no-math-method エラーで翻訳不可。Option Bool の f は none (コード確認) |
| §4.4 タグ付き mark | tag-demo verify の translation、実在 mark 宣言原文照合 | PASS。振り分けはタグ文字列との等号比較に翻訳 |
| §4.4 帰納型 Event の接続範囲 | event-demo (前置きに inductive Event) を verify | PASS。pass-through と法則は証明済み。duration>> は存在せず読み込み失敗。ケースは lean 表示 `Event.rest` と factor 表示 `⟨2, []⟩` 不一致で failed |
| §4.5 セッターのスタック効果 | 既存別名効果実測 + 効果 `( value object -- )` は Factor の定義 | PASS |
| §4.5 述語の宣言と翻訳 | pred-demo 原文 + pred-out.txt | PASS。List Rat 入力で false、Option Pitch 入力で Option.isSome |
| §4.5 等号 = と eq? | リスナー実測 | PASS。別構築の等しいタプルで `=` は t、`eq?` は f、dup では `eq?` も t |
| §4.5 Inhabited / head! | 一時ファイル・ch4r2.lean で Inhabited Pitch 合成、head-demo verify | PASS。Inhabited インスタンスなし。firstPitch は `List.head!` に翻訳され、ケースは「no Lean output」で failed |
| §4.5 再帰タプル | rec-demo (直接自己参照、注釈版は Factor 読み込み失敗、注釈なし+宣言版) / rec2-demo (List Node 経由) を verify | PASS。直接は unsupported recursive tuple 報告。List 経由は翻訳でき deriving は Repr, BEq のみ |
| §4.6 USING: 帰属 | リスナーで vocabulary>> 実測 | PASS。boa/new は kernel、ratio>>/>>ratio は accessors、pitch? は定義語彙自身 |
| §4.6 errors/unsupported 欄 | lean.factor の報告生成コメント確認 | PASS。翻訳失敗は errors、対象ワード名は unsupported |

改稿後 chapter4.md は 854行 (665行から)。
インラインコード跨ぎの行は0行 (機械検査)。

---

# VERIFICATION — chapter5.md のコードブロック検証記録

実施日: 2026-12-19。環境は第1章と同じ (Factor 0.100、Lean 4.35.0
core のみ)。作業場は スクラッチ作業場
(`factor` は repo の `factor/` へのシンボリックリンク、デモ・プローブ
語彙は章のファイルそのまま)。repo は無変更、アップロードなし。

## Factor ブロック

| 項目 | 検証方法 | 結果 |
|---|---|---|
| §5.1 例外の実測 (division-by-zero / bounds-error / slice-error) | リスナーで recover して表示 | PASS。`1 0 /` は division-by-zero、`{ } first` と範囲外 nth は bounds-error、`{ 10 20 } 3 head` は slice-error。`1 0 mod`・`1 0 /i`・`5 0 /mod` は生の配列 `{ 64199 5 8 f }` |
| §5.1 abc / model 原文引用 | `music/abc/abc.factor` (parse-fraction, peek)、`music/notation/model/model.factor:351` と照合 | PASS。逐語一致 |
| §5.2 目録 | リスナー実測 + 橋コード (lean.factor exec-nth/exec-first/default-text) + lean-docs HELP の既知のずれ記述 | PASS。group 0 エラー、subseq 範囲外 slice-error、`"1.5" string>number` は 1.5、`"abc"` は f |
| §5.2 boa bad-slot-value | リスナーで型付きタプル tone2 に `"a"` を boa | PASS。`T{ bad-slot-value { value "a" } { class rational } }` |
| §5.2 throw / recover 報告 | throw-demo / recover-demo を verify | PASS。unsupported { "throw" } / { "recover" }、untranslatable word 報告 |
| §5.3 翻訳定義 | partial-demo verify の translation 末尾 | PASS。6定義逐語引用。nthNote 既定値 ⟨1, 1⟩、lookup/parseNum は Option Rat |
| §5.3 法則の主張型 String の落とし穴 | `∀ (k : String)` 版で verify | PASS。型不一致で law_lookup_empty が unproved、errors に Application 型エラー。List Nat に直して証明 |
| §5.4 境界ケースの巻き添え | diverge-demo (正常2件+範囲外1件) を verify | PASS。passed { }、failed 全3件、details { }、errors に bounds-error。ゼロ除算ケースでも全件失敗・errors に division-by-zero (初版 partial-demo で実測) |
| §5.4 mod ゼロ・負添字の Lean 値 | mod-demo の意図的にずらしたケース | PASS。modWord 5 0 の lean 値は 5、nthInt (-1) は先頭要素 (Int.toNat)。翻訳は ratMod / List.getD (Int.toNat i) ⟨1, 1⟩ |
| §5.5 非停止・相互再帰の報告 | loop-demo / halve-demo / mutual-demo を verify | PASS。unsupported recursion 報告3種を逐語引用 (理由・再帰引数式 ((n' + 1) / 2) 含む) |
| §5.5 遅延リスト | リスナーで `1 lfrom 5 swap ltake list>array`、lazy-demo を verify | PASS。Factor では { 1 2 3 4 5 }、橋では unsupported { "lfrom" } |
| §5.6 partial-demo 全文と報告 | 章のブロックと partial-demo.factor を逐語比較 + verify 実行 | PASS。完全一致。proved 7件、passed 8件、unproved/failed/unsupported/errors/dependencies 空 |

## Lean ブロック

| 項目 | 検証方法 | 結果 |
|---|---|---|
| §5.1 #eval 群 | 一時ファイル 連結コンパイル | PASS。1/0=0、0⁻¹=0、getD 範囲外=0、take 切り詰め |
| §5.1 head! 空列 | rfl 証明 + #eval 実測 | PASS。`List.head! ([] : List Rat) = 0` は rfl。#eval は PANIC 表示+バックトレースの後、既定値 ⟨1, 1⟩ を返す (panic-demo の L2 でも lean 値 ⟨1, 1⟩ で合格) |
| §5.3 法則7件 | 生成 source に #print axioms を追加して lean 実行 + 連結複製 | PASS。全件標準公理のみ (propext/Classical.choice/Quot.sound の部分集合)、sorryAx なし。law_lookup_empty は公理依存なし。自動証明は reciprocalOrZero_zero / first_empty の2件、他5件はタクティク添付 |
| §5.3 前提条件なし主張が偽 | reciprocal 0 = 0 の証明から導出 (0*0=0) | PASS。章の記述通り |

## 計画からの変更点

- 当初案の「境界ケースで L2 がずれを捕まえる」は実測で覆った。
  Factor 側が例外を投げるケースが1件あると差分テスト全体が止まり、
  正常ケースも含め全件 failed・details 空になる。章の中心は
  「境界ケースは素朴には書けず、前提条件と防御版で切り分ける」に変更。
- head! は「パニックして値が無い」ではなく「PANIC 表示の後、既定値を
  返す」ことが実測で判明。橋は値を拾うため L2 では既定値が比較される。
- recip という名前は math 語彙と衝突し ambiguous-use-error になるため
  デモのワード名は reciprocal。zero? も衝突したため `dup 0 =` を使用
  (章では触れていない)。
- factor-phrase の2値返却は部分性ではないため本章では扱わなかった。

chapter5.md は 575行。インラインコード跨ぎの行は0行 (機械検査)。

## 第5章 読者テスト反映の改稿 (2026-12-19)

新規追加・変更した記述の検証。作業場は 一時ファイル
(`factor` は repo の `factor/` へのシンボリックリンク、スクラッチ語彙
order-demo / unreach-demo / fuel-demo / five-demo / seqops-demo /
nthlaw-demo / mod-demo / partial-demo / panic-demo) と Lean 複製
(一時ファイル*.lean)。repo は無変更、アップロードなし。

| 項目 | 検証方法 | 結果 |
|---|---|---|
| §5.1 PANIC の見え方 | panic-demo を verify し stdout/stderr・報告 errors・diff-output を確認。Lean 直接 #eval と比較 | PASS。画面・errors には出ず、diff-output 欄内にのみ PANIC 文字列。直接 #eval では PANIC+バックトレースの後、既定値 |
| §5.2 parseRat 受付範囲 | Factor で `" 3"` `"3 "` `"1e2"` `"+42"` `"-3/2"` `"1+1/2"` `"-1-1/2"` `"3/0"` `"0x10"` を string>number、prelude parseRat/parseInt/parseMixedWhole コード確認 | PASS。空白は両側失敗、指数・16進は Factor のみ値、帯分数は両側受理、分母ゼロは両側失敗 |
| §5.2 Assoc 重複キー | Factor `at` 実測、prelude assocAt コード確認 | PASS。両側とも先勝ち |
| §5.2 throw/recover 報告順序 | 定義順を入れ替えた order-demo を verify、lean.factor (unsupported-names) コード確認 | PASS。最初にぶつかった翻訳不能ワードのみ報告 (throw→recover に変化) |
| §5.2 到達不能 throw | unreach-demo (throw 分岐に入らない形) を verify | PASS。unsupported { "throw" } で拒否 |
| §5.3 nthInt 翻訳 | mod-demo verify の translation | PASS。`List.getD phrase (Int.toNat i) ⟨1, 1⟩` 逐語引用 |
| §5.3 パレットが閉じない理由 | Lean 複製でパレット式を law_reciprocal_zero / law_lookup_empty に適用、lean.factor (palette) コード確認 | PASS。前者は `1 / 0 = 0`、後者は `assocAt k [] = none` で停止 |
| §5.3 成功時表示形 | partial-demo verify の details | PASS。lookup-hit / parse は lean・factor とも `"3/2"`、失敗は両側 `"false"` |
| §5.3 nth 前提法則 | nthlaw-demo に法則宣言して verify、Lean 複製で公理確認 | PASS。proved、公理 [propext, Quot.sound]、sorryAx なし |
| §5.3 head/tail/subseq/group 翻訳形と前提 | seqops-demo verify の translation、Lean で take 長さ法則 | PASS。List.take/drop、take (to-from) (drop from)、chunk。head 長さ法則は simp で証明 |
| §5.4 巻き添え機構 | lean.factor (diff-report) / (diff-report-or-error) / (factor-side) コード確認 | PASS。Factor 側例外は個別に捕まえられず、受け口が全件 failed・details 空で報告し直す |
| §5.4 mod details 引用 | mod-demo verify の details 実出力 | PASS。mod-zero-lean は lean "5" / factor "0" / match f、逐語一致 |
| §5.5 fuel 版 | fuel-demo を verify + Factor 実行 | PASS。翻訳可 (match 定義)。燃料10/2/0 で 100→1/25/100 |
| §5.5 有限列法則 | five-demo (iota+map) を verify | PASS。law_first_five はタクティクなしで proved、ケース合格 |
| §5.6 前置き全文・配置 | partial-prelude.lean 原文照合 | PASS (逐語一致) |

改稿後 chapter5.md は 779行 (575行から)。
旧コードブロック31件は全件逐語保存、新規10件追加。
インラインコード跨ぎの行は0行 (機械検査)。

## 第5章 改稿の監査 (2026-12-19)

前回の改稿パスが報告なしで終わったため、指摘14点を本文と照合した。
全点が反映済みであることを確認し、本文への追加編集は無し (779行)。
機械検査: 見出し 5.1–5.7 順序正常、コードフェンス82件で均衡、
インラインコード跨ぎの行は0行。
抜き取り再実測: `1 0 mod` は `{ 64199 5 8 f }`、`{ } first` は
bounds-error (Factor リスナー)。`List.head! ([] : List Rat)` の
#eval は PANIC 表示+バックトレース (Lean 直接実行)。いずれも章の
記述と一致。

# VERIFICATION — chapter6.md のコードブロック検証記録

検証日: 2026-12-19。スクラッチは スクラッチ作業場
（`factor` は repo の `factor/` へのシンボリックリンク）。
実行は `PATH="$HOME/.elan/bin:$PATH" factor -roots=$PWD <file>`、
型提案のみ repo 直下で実行。章のコマンド表記 `factor` は一般形。

## Factor ブロック

- `collab-demo/collab-demo.factor`（`V: square`、法則 `law_square_unfold`、
  ケース `squareThreeHalves`）: 実行し、再入報告2回＋最後の3行
  `{ "law_square_unfold" }` / `{ "squareThreeHalves" }` / `{ }` が章の引用と逐語一致。
- 法則を `square (-x) = square x` に差し替えた版: 法則は未証明、ケース合格、
  errors に未解決ゴール報告（`...lean:929:64: error: unsolv...`）を確認。
  章の引用は最後の3行のみで逐語一致。真の法則がパレットで閉じない実例。
- `auto-demo/auto-demo.factor`（`<< t lean-auto-verify set-global >>`、
  `V: cube`）: 実行し、最後の組 `{ }` / `{ }`（proved 空・errors 空）を確認。
  通常のトップレベル `set-global` では定義の解析に間に合わず `lean-report` が
  `f` になることも実測し、解析時実行の形を章に採用した。
- `propose-types`（`"music" propose-types print`、repo 直下）: 実出力を引用。
  証拠コメントは `...` で省略明示。9スロット中6一致（ratio/dur/factor/base/
  freq/freqs）、外れ3件は構造体由来（note/phrase/voices）。
  music+forms の 14/26 は lean-docs HELP の実測記録と照合。
- `boundary-demo` 第1版（`V: average`、空ケース含む）: 法則未証明、ケース2件とも
  failed（巻き添え）、errors に未解決ゴールと `T{ division-by-zero { x 0 } }` を確認。
  `sum` は翻訳対象外（`untranslatable word: sum`）のため `0 [ + ] reduce` を採用。
- `boundary-demo` 第2版（防御版 `average-or-zero`、語彙全体検証）:
  `law_averageOrZero_empty` 証明済み（パレット）、
  `law_averageOrZero_singleton` 未証明、ケース2件合格、failed 空を確認。
  単一要素法則のタクティク試行（`simp [average]` 等）は閉じず、
  章では未証明として記録する形にした。

## Lean ブロック

- 章に独立した Lean ブロックは無い。証明の主張は橋の報告（proved 欄＝公理検査
  通過）に基づく。平均の翻訳形
  `def average (xs : List Rat) : Rat := (List.foldl (fun acc x => (acc + x)) 0 xs / (List.length xs : Rat))`
  は `factor>lean` の実出力で確認（章には引用していない）。

## 計画からの変更点

- 自動検証の実演は、法則付着前（L0 のみ）であることを正直に示す形になった。
  既定オフの理由（lean-docs HELP）と一致する。
- 境界例の単一要素法則はタクティクでも閉じなかったため、
  「未証明として記録する判断」の実例として提示した。

## 第6章 読者テスト反映の改稿 (2026-12-19)

新規追加・変更した記述の検証。スクラッチは ch6-root 配下
(collab2–5 / auto2 / timing 系 / boundary3 / unsup) と Lean 複製
(一時ファイル*.lean, 一時ファイル*.lean)。repo は無変更、アップロードなし。

| 項目 | 検証方法 | 結果 |
|---|---|---|
| 検査時間 | nano-count で呼び出し前後を測定。square verify-word / music / seq-demo (依存 music) / demo-user (依存 demo-dep) | PASS。約2.7秒 / 約2.9秒 / 約3.2秒 / 約2.5秒。ファイル実行全体は15秒前後。キャッシュ・増分検証は橋コードに無し (grep 確認) |
| square (-x) 報告 | collab2 実行、proved/unproved/passed/failed/unsupported/errors を表示、errors は print で全文 | PASS。unproved { law_square_neg }、errors 全文は unsolved goals。切り詰めは Factor 表示 (.) 由来 |
| factor-lean-check.lean | lean.factor (run-lean)/(verify-source) コード確認 + 報告 source/output 実測 | PASS。一時ファイルは呼び出しごとに上書き。中身は前置き914行+定義+定理ブロック、例では source 931行、output にゴール ⊢ ∀ (x : Rat), -x * -x = x * x |
| タクティク経路 | Lean 複製で intro/simp only [square]/rw [Rat.neg_mul, Rat.mul_neg, Rat.neg_neg]、collab5 で "tactic" 欄に入れて verify-word | PASS。Lean で閉じ、橋でも proved、unproved/errors 空 |
| unsupported 実例 | factor.lean.demo-unsupported を verify | PASS。unsupported { "set-nth" }、errors に理由文 |
| lean-auto-verify | auto-demo 全出力、リスナーで on→定義→LAW 付着→報告不変、off→定義→lean-report f | PASS。付着では再検証されない。大域変数、f で切れる |
| 依存法則の区別 | demo-user 報告の proved/laws/dependencies 実測 | PASS。proved は混在、laws 宣言に語彙名なし。報告だけでは区別不能と明記 |
| propose-types | repo 直下でファイル実行、全文取得 | PASS。証拠コメント全文確認。ratio/dur の証拠は字面まで同一。6/9・14/26 の数え方は型文字列完全一致 |
| averageAsym 単独 | boundary3 (空ケースなし) を verify-word | PASS。passed { averageAsym }、failed/errors 空 |
| 単一要素平均が閉じない理由 | Lean 複製でパレット相当 simp、#check @Rat.div_one | PASS。ゴールは x / 1 = x で停止、Rat.div_one は未知の定数 |
| 版数 | factor --version / lean --version | PASS。Factor 0.100、Lean 4.35.0 |

改稿後 chapter6.md は 611行 (476行から)。
インラインコード跨ぎの行は0行 (機械検査)、コードフェンス30件で均衡。

## 第7章 実在の語彙を通す (2026-12-19)

スクラッチは ch7-root 配下 (forms-full / forms-norestq / forms-use /
forms-carve、driver run1–run7.factor)。repo は無変更
(既存の設計書・apply-quot 修正の未コミット変更のみ)、アップロードなし。
実行は repo 直下、factor -roots=ch7-root:$PWD、Lean は ~/.elan/bin。

| 項目 | 検証方法 | 結果 |
|---|---|---|
| そのまま検証 | "music.forms" verify-factor-vocab、報告欄を表示 | PASS。dependencies { "music" }、他は空、errors "no Lean type for slot: ?" |
| コピー＋宣言 | forms.factor を逐語コピー、語彙名変更、型宣言追加して verify | PASS。unsupported { "not" }、errors "untranslatable: not on Rat (in vocabulary forms-full)" |
| rest-note? 除去 | 定義1行を消して verify、source/output 欄を確認 | PASS。翻訳は進み Lean 型検査で落ちる。def restNote (dur : Rat) : Note := ⟨ false, dur ⟩、false : Bool vs Rat の mismatch |
| 実在語彙を USE | forms-use から music.forms の rondo を呼ぶワードを verify | PASS。dependencies { "music" "music.forms" }、"no Lean type for slot: ?" で停止 |
| 型提案 | "music.forms" propose-types / propose-types-files (music+forms) | 単一語彙は範囲外アクセスで落ちる (橋の不具合、未修正)。ファイル集合では26スロット提案、AMBIGUOUS f-or-value 注記を確認 |
| 切り出し検証 | forms-carve (8ワード逐語コピー＋宣言・法則8件・ケース7件) を verify、nano-count 計測 | PASS。法則8件すべて proved、ケース7件すべて passed、failed/unsupported 空、unproved は依存先 law_totalDur_up のみ。約3.5秒 |
| タクティク | 生成 source の複製 (一時ファイル) で ternary/rep/steps/variations を試行、#print axioms | PASS。4件とも標準公理のみ (sorryAx なし)。宣言に戻して橋でも proved |
| タクティクなし | 法則8件をタクティクなしで verify | PASS。proved 3件 (rondo_empty/binary_unfold/ostinato_voices)、unproved 5件 |
| 本体変更 | binary の 2 rep → 3 rep に変えて verify、後に復元 | PASS。law_binary_unfold が unproved へ、ケース binaryPitches は合格のまま |
| 宣言陳腐化 | ternary のスロット a → x (宣言は旧) で verify、後に復元 | PASS。proved/passed 空、法則8件・ケース7件が unproved/failed 側、errors "no Lean type for slot: x" |
| 章の掲載ファイル | §7.7 の2ブロックを連結しスクラッチ実物と正規化比較 | PASS。一致 (コメント・空行を除く76行) |

棚卸しの数: forms.factor 83行・13ワード (公開10・非公開3)、
forms-tests.factor 単体テスト12件、music.notation.forms 1758行。
切り出しファイル92行。改稿後 chapter7.md は686行、
インラインコード跨ぎ0行、コードフェンス均衡。

# VERIFICATION — preface.md / appendix.md の検証記録 (2026-12-19)

| 項目 | 検証方法 | 結果 |
|---|---|---|
| Factor / Lean の版 | `factor --version`、`lean --version` | Factor 0.100 x86.64、Lean 4.35.0 |
| 橋の配置・語彙名対応 | repo のディレクトリ構成 (`factor/lean/lean.factor`、`factor/lean/decl/`、`music/forms/forms.factor`) | 前書きの記述と一致 |
| HELP の開き方 | repo 直下で `factor -roots=$PWD -run=listener` に `USE: factor.lean`、`USING: help ;`、`"factor.lean" help` を入力 | 記事とワード一覧が表示された。末尾に `.` を付けるとスタック不足になる |
| 宣言書式・入口の効果 | `factor/lean/lean-docs.factor`、`factor/lean/decl/decl-docs.factor`、`decl.factor` の SYNTAX: 行、`music/music.factor` の実宣言 | 付録 A.2 の書式・効果と一致。パレット文字列は HELP の逐語 |
| 報告欄 | HELP の verify-factor-vocab / verify-factor-word / diff-test-word の記述と各章 | 付録 A.1 の欄一覧と一致 |
| Haskell companion の書誌 | 抽出テキスト冒頭 (題名・日付 18 December 2026・目次) | 題名と日付のみ確認。出版社・発行年は不明として前書きに明記 |
| apply-quot 修正の状態 | `git status` (lean.factor / lean-tests.factor 変更、demo-apply-quot/ 未追跡、HEAD は 5a31f08) | 手元のみ・未コミット・未アップロード。前書き・付録の記述と一致 |
| propose-types の不具合 | 第7章 §7.2 の実測記録 | 未修正として付録 A.3 に記載 |
| インラインコード跨ぎ | 機械検査 (フェンス外でバッククォート奇数行) | 0行。コードフェンス均衡 |

preface.md 182行、appendix.md 262行。repo 無変更、アップロードなし。

## 追加分の読者テスト反映の改稿 (2026-12-19)

前書き・第7章・付録と、第1章冒頭・第6章 §6.7 の整合修正。
スクラッチは rev-root 配下 (forms-carve / forms-stale / word-demo)。
repo は無変更 (既存の設計書・apply-quot 修正の未コミット変更のみ)、
アップロードなし。

| 項目 | 検証方法 | 結果 |
|---|---|---|
| 版の出力 | factor --version / lean --version | PASS。Factor 0.100 x86.64 (2281, tags/0.100-80a4633f05) / Lean 4.35.0。前書きに逐語引用 |
| 準備確認 | repo 直下で "music" verify-factor-vocab、proved/unproved/passed/failed/errors 表示 | PASS。proved 5件、unproved { law_totalDur_up }、passed 8件、failed 空、errors は unsolved goals 診断1件 |
| HELP の文脈 | factor -roots=$PWD -run=listener に USE: factor.lean 等を入力 | PASS。記事表示。前書きにリスナー起動形を明記 |
| forms-full / forms-norestq / forms-use | ch7-root の実物ファイルと章の掲載を照合 | PASS。宣言全文・forms-use 全文は実物と一致。norestq は rest-note? 1行削除のみ (diff 確認) |
| propose-types の落ち方 | repo 直下で "music.forms" propose-types print を実行 | PASS。Sequence index out of bounds / index 52 / unknown word pitch... を逐語引用 |
| propose-types-files 呼び出し形 | { "music/music.factor" "music/forms/forms.factor" } propose-types-files print | PASS。26スロット提案、AMBIGUOUS 注記を確認。paths はパス文字列の列 |
| 入口×欄 | forms-stale の verify-factor-vocab、word-demo の verify-word と lean-report の keys を実測 | PASS。vocab 18欄、word/auto は +word の19欄。再入時は +reentrant (コード確認) |
| details 実例 | word-demo の details 欄を表示 | PASS。name/lean/factor/match の形を付録に引用 |
| 陳腐化報告の機構 | ternary の a→x 版 (forms-stale) を verify、全欄表示。lean.factor の (vocab-error-report) を確認 | PASS。dependencies { "music" } は残るが laws 8件・cases 7件は自分の分のみ、prelude 空、translation f。翻訳で止まると自分の宣言だけから報告を組むため。V{ } はベクタ表示 |
| 公開/非公開の数 | forms.factor の <PRIVATE 範囲と forms-docs.factor の HELP: delay-by を確認 | PASS。非公開は (ratio^) と (canon-voice) の2件、delay-by は公開。13=公開11・非公開2、切り出し8=公開7・非公開1 に訂正 (旧記録の公開10・非公開3 は誤り) |
| 前置きの解決・合流 | lean.factor (declared-prelude-path) / (merge-preludes) を確認、music/music-lean-prelude.lean の実在 | PASS。宣言ファイルのディレクトリ基準、依存順に連結・同一ファイルは1回 |
| shape / 表示変換 | lean.factor (value>string-top) と正規化コメントを確認 | PASS。"list" のみ意味を持ち、他は既定変換。⟨a, b⟩ / [a, b] / n/d / some→v / none→false |
| 既知問題の追跡 | repo 構成と HELP を確認 | 橋に版番号・変更履歴の仕組みは無し。確認は HELP と実出力による旨を付録に明記 |
| apply-quot 依存 | 第3章 §3.5 と第7章 variations 本体 (map 内 call) を照合 | PASS。直接呼び出しと等しさ法則のみ修正済み橋が前提。variations は修正前でも通る |

改稿後: preface.md 260行、chapter7.md 785行、appendix.md 349行、
chapter1.md 524行、chapter6.md 611行。
インラインコード跨ぎ0行 (機械検査)、コードフェンス均衡。

## propose-types 修正の反映 (2026-12-19)

橋の修正: factor/lean/lean.factor (inf-external) の余分な swap を
2分岐とも除去 (作業ツリーのみ、未コミット・未アップロード)。
全掃引 1386件 (修正側の報告)。

| 項目 | 検証方法 | 結果 |
|---|---|---|
| 単一語彙 propose-types | repo 直下で "music.forms" propose-types print | PASS。落ちずに提案を返す。22スロット、unknown word 注記12件 (seq は6回重複)。冒頭を第7章 §7.2 に逐語引用 |
| 単一ファイル形との一致 | { "music/forms/forms.factor" } propose-types-files と diff | PASS。完全一致 |
| 依存込みファイル集合 | { "music/music.factor" "music/forms/forms.factor" } propose-types-files | PASS。26スロット、unknown word 注記0件。推奨理由は伝播の改善に変更 |
| 原因の記述 | git diff で (inf-external) の swap 除去を確認 | PASS。注記文字列へ push しようとして落ちていた。依存込み形では外部ワード扱いにならず隠れていた |

## 修正2件の公開反映 (2026-12-19)

橋の修正2件 (apply-quot 直接呼び出し、propose-types 外部ワード) は
2026-12-19 に GitHub hengsu/factor-music-words main へ公開された
(358693f、SHA-256 照合済み、公開側の報告)。前書き・第3章 §3.5・
第7章 §7.2・付録 A.3 の日付付き注意を「手元で修正、リポジトリ
未反映、取得した橋では再現する」から「2026-12-19 に修正し公開済み
(main 358693f)」へ更新。経緯と回避策は歴史として残した。

| 項目 | 検証方法 | 結果 |
|---|---|---|
| 前書き最小確認のファイル名 | 前書きの記述を確認 | check-music.factor と実行形 factor -roots=$PWD check-music.factor を明記。素のファイル実行である旨も追加 |
| 22対26スロットの差 | repo 直下で "music.forms" propose-types と { "music/music.factor" "music/forms/forms.factor" } propose-types-files を実行し、スロット名・型を抽出して比較 | PASS。単一語彙22、依存込み26。増えた4件は music 側の base/factor/freq/freqs。forms 側は型が改善 (phrase/theme List Rat→List List Rat、melody 仮置き Rat→List List Rat、episodes List Rat→List List List Rat 等11件)。第7章 §7.2 に反映 |
| 古い記述の残存 | 未反映・判断待ち・作業ツリーにあり等を grep | PASS。残存なし |
| インラインコード跨ぎ | フェンス外の行のバッククォート奇数行を機械検査 | PASS。0行。コードフェンス均衡 |

## 分割実施の反映（2026-12-20）

| 項目 | 方法 | 結果 |
|---|---|---|
| 語彙分割の公開 | GitHub main head 確認後、11ファイルを push-files | PASS。56289ba→448458e、11ファイル SHA-256 一致 |
| 実物検証 | リポジトリ直下、Lean を PATH に入れて "music.forms" verify-factor-vocab | PASS。proved 13件、passed 15件、未証明は law_totalDur_up のみ、failed/unsupported 空。PATH に Lean が無いと全件未証明・不合格に見えることも確認 |
| 型提案の一致数 | factor/lean/lean-tests.factor の固定値を確認 | 10/21、外れ11件は構造体由来 |
| (ratio^) 複製 | forms.factor と rest/rest.factor の定義を確認 | 両側に定義あり、複製コメント明記 |
| 第7章更新 | 原稿とリポジトリ内コピーに同一編集、diff | PASS。884行、両コピー一致。§7.8 追加 |

## 2026-12-24 追補検証（Stage A–D 反映）

環境：Factor 0.102（`factor`）、
Lean（`lean`、PATH に追加）。
リポジトリ リポジトリ直下 から `-roots=$PWD` で実行。
章の歴史的記録（初稿時点の報告・失敗形）は当時の実測として残し、
現在状態の記述だけを差し替えた。

- 語彙検証（実測）：`music` proved 6 / unproved 0 / passed 8。
  `music.forms` proved 14 / unproved 0 / passed 15
  （music 6/8＋forms 8/7）。`music.forms.rest` proved 13 /
  unproved 0 / passed 15（music 6/8＋rest 7/7）。
  `law-vocabs` / `case-vocabs` で出所が引けることを確認。
  報告欄は20欄（実測）。
- デモ語彙：`factor.lean.demo-combinators` proved 7 / passed 7、
  `factor.lean.demo-sort` proved 8 / passed 20、
  `factor.lean.demo-two-output` proved 7 / passed 9、
  `factor.lean.demo-mutation` proved 10 / passed 10、
  `factor.lean.demo-unsupported` unsupported `{ "set-nth" }`
  （呼び出し側共有入力への書き込み）。
- 模型：`Note.pitch : Option Rat`、既定値 `⟨some 1, 1⟩`。
  休符の正準表示 `⟨false, 3⟩`、音高列の休符は `false`。
  第1章の移調の恒等・合成の証明を Option 形で Lean 実行し、
  `#print axioms` は標準公理のみ（sorryAx 無し）。
- スクラッチ複製：seq-demo proved 15（9＋music 6）/ passed 13、
  comb-demo proved 19（13＋music 6）/ passed 21。
- 例外分離：範囲外 `nth` ケースだけが failed、他は passed。
  `details` に `error` 欄、Lean 側既定値表示 `⟨1, 1⟩`。
  平均の境界例も同型（Lean 0、Factor division-by-zero）。
  生成ソースのエラー行は 1006:64 / 1012:76（橋前置き991行、
  定理24件）。
- 型提案：`music` 10スロット（一致4件、構造体・Option 由来の
  食い違い）、`music.forms` 15スロット・外部ワード注記4件、
  2ファイル指定 22スロット・注記なし。
- ジャーナル：`trace-quotation` の段表示、`word-status.` の表示、
  FFI 目録は183ファイル走査で0件。
- 歴史的記録として残したもの：旧模型の層状失敗、
  例外巻き添えの旧報告、tri 未対応の旧報告、型提案の
  重複注記、分割時点の報告。いずれも「当時」と明記した。
- forms/rest 再統合は2026-12-24に実施済み（次節）。

## forms/rest 再統合（2026-12-24）

- 再統合前（実測）：`music.forms` proved 14 / unproved 0 /
  passed 15、テスト8件、127行。`music.forms.rest` proved 13 /
  unproved 0 / passed 15、テスト4件、101行。
- 再統合後（実測）：`music.forms` proved 21 / unproved 0 /
  passed 22（music 6/8＋forms 15/14、和集合と一致）、
  テスト12件、201行。`music/forms/rest/` は削除、
  `(ratio^)` の複製は解消。
- 固定入力の出力は前後で逐語一致：canon（3/2・3声部／
  同度・2声部）、rondo、delay-by（遅延3／0）、ostinato、
  rest-note / rest-note?。
- 型提案：単一語彙22スロット・外部ワード注記5件
  （pitch、seq、up、total-dur、par）、music+forms
  ファイル集合27スロット・一致12件（橋テストに固定）。
- 全掃引 `./run-tests.sh`：1737 unit tests、0 failing
  （forms 12件＝8＋4で総数不変、スイートは1つ減）。
- 本文更新：第1章 §1.5、第2章 §2.4、第6章、第7章
  §7.2・§7.8、付録 A.3、前書き。分割の経緯は日付付きの
  歴史として残した。

## 読者テスト指摘の修正（2026-12-24）

環境：Factor 0.102、Lean 4.35.0（PATH に追加）。
リポジトリ直下から `-roots=$PWD` で実行。

- 第7章 §7.4 の proved 一覧：§7.7 の切り出しファイル
  （2ブロック連結）をスクラッチ語彙 `forms-carve` として
  検証し、proved 14件（music 6件＋切り出し8件）で
  `law_rep_length` を含むことを実測。一覧へ同名を
  `law_binary_unfold` と `law_ostinato_voices` の間に追加した。
  passed 15件、unproved・failed・unsupported 空。
- `music` proved 6 / passed 8、`music.forms` proved 21 /
  passed 22（music 6/8＋forms 15/14、`law-vocabs` で確認）。
  同じ検証を Factor 0.100 でも実行し、同じ件数で通ることを
  実測（前書きの互換性の記述の根拠）。
- 型提案：`music.forms` 単一語彙22スロット・外部ワード注記5件、
  `music`＋`music.forms` ファイル集合27スロットを再実測し、
  スロット名一覧で差分（music 側の `ratio/f`、`factor`、`base`、
  `freq`、`freqs`）を確認。分母21/22/26/27の推移表を
  第7章 §7.2 に追加した。
- 行数：現在の `music/forms/forms.factor` 201行の内訳
  （見出し・`USING:`/`IN:` 36行、型宣言14行、定義と節コメント
  57行、法則15件とケース14件94行）を数え、83行・92行との
  対象の違いを第7章 §7.6 に明記した。
- 前書き：Factor 0.102（2026-12-21 版上げ）、
  `docs/proof-companion/` での配布、橋の基準状態
  （2026-12-24、リモート main `5950c49`）を明記。
  `music.forms` が宣言なしで止まるという旧記述を現在の
  proved 21 / passed 22 に更新した。
- 付録 A.1：`reentrant` を基本20欄の外の条件付き欄として
  明示し、説明箇所の参照を第1章 §1.6 に直した。
- 第1章 §1.5：21/22 の内訳（music 6/8＋forms 15/14、
  休符5ワード分は forms 側の法則7件・ケース7件）を明記した。
