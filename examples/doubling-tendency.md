title: 重複規則と傾向音 — 四部書法の静的な半分と、比による severity
date: 2026-12-17
revised: 2026-12-17
note: music.notation.harmony の重複判定・傾向音目録・fusion severity と accompaniment の重複ペナルティの実例
history:
- 2026-12-17: OMT2拡張6として重複規則・傾向音目録・severityの比による再導出を実装

# 重複規則と傾向音

声部連結には動的な規則（平行・隠伏・交差・重なり）と
静的な規則がある。Open Music Theory v2 の四部書法では、
静的な側は重複である。三和音を四声で書けば1音が重複し、
原則は低音（基本形では根音）を重複すること、例外として
導音と傾向音（和音の第7音など）は決して重複しないこと。
七の和音は4音で重複なしが原則で、第5音を省いて根音を
重複する不完全形が標準的な省略である。

`music.notation.harmony` はこの静的な半分を
`doubling-assessments` として報告する。判定は
「ちょうど4声部が各1音、拍の上で、三和音・七の和音・
増六和音のテンプレートに綴り音級が完全一致する
スライス」に限る。ピアノのテクスチュア、管弦楽の
重ね、非和声音の乗ったスライスには判定を出さない。
これが検証曲で誤検出を抑える門である。各和音について
重複した音・その役割・完全／不完全（第5音省略・
第3音省略）・判定（preferred / acceptable / avoid /
never / incomplete）を返し、finding になるのは
never・avoid の重複と第3音欠落だけである。

| 和音 | 重複してよい | 重複してはいけない |
|---|---|---|
| 三和音・基本形 | 根音（preferred）、第5音（acceptable） | 導音・傾向音（never）、長三和音の第3音（avoid、info） |
| 三和音・第2転回／終止的6/4 | 低音＝第5音 | 根音の重複は avoid として報告のみ |
| 減三和音 | 第3音（preferred） | 根音（avoid）、減五度（never） |
| 七の和音 | なし（完全形）、根音（第5音省略の不完全形） | 第7音・導音である第3音（never） |
| N6 | 低音＝^4（preferred） | ↓^2（never）、↓^6（avoid） |
| It+6 | 主音（preferred） | ↓^6・↑^4（never） |
| Ger+6 / Fr+6 | なし（4音完全） | ↓^6・↑^4（never）、↓^3（avoid） |

短三和音の第3音重複は acceptable とした。第1転回で
低音を重複する書き方もここに入る。

## 傾向音の目録

`tendency-tone-catalog` は傾向音18種を、解決の期待・
解決ステップの比・重複可否（never / avoid / free）で
収録する。導音・副属の導音（V/x の第3音）・和音の
第7音・増六の ↓^6 と ↑^4・ナポリの ↓^2・借用の
↓^6/↓^3/↓^7・↑^4・減五度・増五度・掛留の4度と9度・
短調の ↑^6 と ↓^7・ピカルディ三度である。文脈依存も
明記する。↓^6 は iv の第3音・N6 の第5音としては
重複できないが、♭VI の根音としては重複できる。
解決の「引き」の強さ `tendency-strength` は解決
ステップの比から導く。半音解決（16/15）は全音解決
（9/8）より強く引き、解決を持たないピカルディ三度は
引かない。

増六和音については解決自体も検査する。↓^6 と ↑^4 が
次の和音で外向きに ^5 へ開かなければ
`unresolved-tendency` である。終止的6/4 を挟む形は
同じ運動で満たされるので特別扱いは要らない。

## 欠陥のある重複と修正

まず、V で導音 B を重複し、I で長三和音の第3音 E を
重複して第5音を欠く進行である。

```factor-music variant=doubling/flawed tempo=72 note="導音と第3音の重複"
:: satb ( s a t b -- score )
    s 1array treble-staff a 1array treble-staff
    t 1array bass-staff b 1array bass-staff
    4array choir-group 1array <score> c4 >>tonic ;
[ b4 h , e5 h , ] voice
[ d4 h , e4 h , ] voice
[ b3 h , c4 h , ] voice
[ g2 h , c3 h , ] voice satb
```

```factor-music-check
:: satb ( s a t b -- score )
    s 1array treble-staff a 1array treble-staff
    t 1array bass-staff b 1array bass-staff
    4array choir-group 1array <score> c4 >>tonic ;
[ b4 h , e5 h , ] voice
[ d4 h , e4 h , ] voice
[ b3 h , c4 h , ] voice
[ g2 h , c3 h , ] voice satb
```

修正案は根音を重複する通常の終止である。

```factor-music variant=doubling/corrected tempo=72 note="根音を重複する終止"
:: satb ( s a t b -- score )
    s 1array treble-staff a 1array treble-staff
    t 1array bass-staff b 1array bass-staff
    4array choir-group 1array <score> c4 >>tonic ;
[ e5 h , d5 h , e5 h , ] voice
[ g4 h , g4 h , g4 h , ] voice
[ c4 h , b3 h , c4 h , ] voice
[ c3 h , g2 h , c3 h , ] voice satb
```

```factor-music-check
:: satb ( s a t b -- score )
    s 1array treble-staff a 1array treble-staff
    t 1array bass-staff b 1array bass-staff
    4array choir-group 1array <score> c4 >>tonic ;
[ e5 h , d5 h , e5 h , ] voice
[ g4 h , g4 h , g4 h , ] voice
[ c4 h , b3 h , c4 h , ] voice
[ c3 h , g2 h , c3 h , ] voice satb
```

## V7→I の3解法

完全な和音と傾向音の完全な解決は両立しない。
`v7-resolutions` は門を通った四声部テクスチュアの
V7→I を3解法に分類する。下は標準解法（完全 V7、
主和音は第5音なし・根音3つ）、不完全 V7（第5音省略・
根音重複、完全な主和音）、導音落下（完全 V7、導音が
^5 へ落ちて完全な主和音）を並べたものである。
導音落下は既存の導音未解決の警告も受ける。分類は
「どちらを選んだか」を名指しするもので、警告を
消すものではない。

```factor-music variant=doubling/v7-solutions tempo=72 note="V7-I の3解法"
:: satb ( s a t b -- score )
    s 1array treble-staff a 1array treble-staff
    t 1array bass-staff b 1array bass-staff
    4array choir-group 1array <score> c4 >>tonic ;
[ f4 h , e4 h , f4 h , e4 h , b4 h , g4 h , ] voice
[ d4 h , c4 h , b3 h , c4 h , f4 h , e4 h , ] voice
[ b3 h , c4 h , g3 h , g3 h , d4 h , c4 h , ] voice
[ g2 h , c3 h , g2 h , c3 h , g2 h , c3 h , ] voice satb
```

```factor-music-check
:: satb ( s a t b -- score )
    s 1array treble-staff a 1array treble-staff
    t 1array bass-staff b 1array bass-staff
    4array choir-group 1array <score> c4 >>tonic ;
[ f4 h , e4 h , f4 h , e4 h , b4 h , g4 h , ] voice
[ d4 h , c4 h , b3 h , c4 h , f4 h , e4 h , ] voice
[ b3 h , c4 h , g3 h , g3 h , d4 h , c4 h , ] voice
[ g2 h , c3 h , g2 h , c3 h , g2 h , c3 h , ] voice satb
```

## severity の比による再導出

重複の悪さの根拠は融合の強さと傾向の二重化にある。
平行禁則についても、純正五度 3/2・オクターブ 2/1 の
融合は平均律より強い。そこで平行・直接完全音程の
severity は固定表からではなく、書かれた比の
`fusion-strength`＝ 1/(1+Tenney高さ)（オクターブ
還元した比の分子×分母の log2）から導く。

| 音程 | 比 | fusion | 平行の grade |
|---|---|---|---|
| オクターブ | 2/1 | 1.000 | error |
| 完全五度 | 3/2 | 0.279 | error |
| 完全四度 | 4/3 | 0.218 | — |
| 長三度 | 5/4 | 0.188 | — |
| 七倍音の七度 | 7/4 | 0.172 | — |
| 七倍音の五度もどき | 7/5 | 0.163 | warning |
| ウルフ五度 | 40/27 | 0.090 | warning |

綴りは完全五度でも比がコンマ分ずれたウルフ五度の
平行は warning に下がり、直接五度は fusion が
0.12 を切ると info になる。平均律の五度（比は
無理数）は最も近い単純比の高さからセント距離で
割り引くので、ミーントーンの五度は 3/2 とほぼ同じ
強さで融合する。finding の fusion スロットに値が
入り、メッセージにも併記される。

伴奏生成側では `voicing-doubling-penalty` が同じ規則を
転回選択の採点に入れる。重複した傾向音は高く、
傾向音が低音に来る転回は全音以上の移動より高く、
根音・第5音・第3音の低音は移動の同点だけを割る
分数である。初和音の著述形（基本形・drop-2）は
変えない。

## 検証曲での実測

変更前→後の harmony-check 件数である。重複判定の門は
4声部ちょうどの曲にだけ開くので、ピアノ曲・管弦楽・
二声部では件数は動かない。BWV 244 は47和音が判定
対象になり、長三和音の第3音重複6件（info、B♭・F の
和音でバッハが声部進行のために選んだ形）と、減三和音
E–G–B♭ で減五度 B♭ を重複する1件（warning）が出た。
導音・第7音の重複は0件で、様式の正しさの裏付けに
なっている。ドヴォルザークは divisi で5声部あり、
判定対象は0和音である。平行の fusion 再導出で
grade が変わった検証曲の指摘はない（平行はすべて
純正な比だった）。なおドヴォルザークの変更前件数は、
継続スライスで例外になっていた既存の非和声音検査の
ガードを直したうえでの値である。

| 曲 | 変更前 | 変更後 | 内訳の変化 |
|---|---|---|---|
| BWV 244 コラール | 27 | 34 | doubled-third +6（info）、doubled-tendency +1（warning） |
| ドヴォルザーク Op.96 | 9 | 9 | なし（5声部、判定対象0） |
| トルコ行進曲 | 85 | 85 | なし |
| インヴェンション第1番 | 15 | 15 | なし |
| モーツァルト KV 488 | 148 | 148 | なし |
| シューベルト「野ばら」 | 31 | 31 | なし |
| メンデルスゾーン | 33 | 33 | なし |
| 夜の窓辺 | 3 | 3 | なし |

制限を明記する。判定は主音文脈（楽譜の tonic と mode）
で傾向音を読むので、BWV 244 のように調と主音文脈が
ずれる曲では導音の同定は文脈側に寄る。共通音増六
CT+6 はドイツ増六と同じ音集合として判定する
（重複規則は同じ）。和音の第7音の解決検査は従来どおり
低音上の七度（基本形）に限る。5声部以上の divisi・
重音には判定を出さない。

生成は `python3 tools/factor-music-md.py examples/doubling-tendency.md -o doubling-tendency.html`。
単体テストは `music/notation/harmony/harmony-tests.factor`
と `music/notation/accompaniment/accompaniment-tests.factor`
（目録・fusion・重複・N6・It+6・増六未解決・V7解法・
ウルフ五度の平行・重複ペナルティ）。
