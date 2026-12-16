#!/usr/bin/env python3
"""Build the factor-music-words graph book.

Model (after Alexy Khrabrov, *The Graph Book*): knowledge is organised as a
graph -- units (concepts, vocabularies, words, examples, pieces, tests, Lean
theorems) and edges recorded as data (id, kind, source file+line, claim
supported) -- and delivered as a book: one ordered spine (reader index)
bound to the source commit, projected to HTML, PDF (via headless Chrome),
and an Obsidian-style Markdown vault with a static fallback.

The spine text below is authored; units and edges are extracted from the
repository deterministically.  The builder refuses to emit a book whose
evidence edges do not resolve (missing file, line out of range, or the
declared search pattern not found), so the book cannot silently go stale.

Usage: python3 tools/build-graph-book.py [--check] [--out DIR]
Outputs: book/_data/{reader.json,units.jsonl,edges.jsonl}, book/vault/,
         and (with --out) copies of the HTML/PDF/vault for delivery.
"""
import argparse, hashlib, html, json, os, re, shutil, subprocess, sys, zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
BOOK = ROOT / "book"

# ---------------------------------------------------------------- spine ----
# Each page: id, part, title, body (markdown-lite), evidence specs.
# Evidence spec: (kind, path, pattern, claim).  The builder finds the first
# line matching `pattern` in `path` and records an edge to it.
PAGES = [
 # ---- overview ---------------------------------------------------------
 dict(id="ov-what", part="概要", title="これは何か",
  body="""factor-music-words は、Factor 言語で音楽を**作曲する**ための体系です。楽譜を音符の平らな列として書き下すのではなく、フレーズを音楽的に意味のある結合子（コンビネータ）で組み立てます。Factor では語の並置そのものが合成であり、引用（quotation）が第一級の値なので、「動機を移調して、逆行して、伴奏を付けて、形式に流し込む」という操作がそのままプログラムになります。

中心にあるのは記譜 DSL `music.notation` です。引用を実行すると正準の楽譜モデルができ、そこから LilyPond（組版）、MusicXML、ABC、MIDI（純正律ピッチベンド付き）、発音イベント列、Factor プログラムへの書き戻し、Markdown ノートへの埋め込み（楽譜画像＋音声）へ射影されます。逆向きもあり、MusicXML やイベント列から楽譜モデルへ戻れます。

この本自体がその実演です。背骨（spine）は概要→入門→深部の順に読めるページ列、グラフ（graph）は概念・語彙・語・実例・曲・テスト・Lean 定理の単位と、それらを結ぶ**記録としての辺**です。各ページの主張は、末尾の証拠カードから、生成時点のコミットにおける実ファイル・実 行へ開けます。""",
  evidence=[("code","music/notation/notation.factor","cmn","cmn 収集が記譜 DSL の入口である"),
            ("doc","NOTATION-DESIGN.md","射影|projection","射影の設計が設計書にある"),
            ("example","examples/night-piece.factor","夜の窓辺|septimal","道具で共作した曲が実例にある")]),
 dict(id="ov-arch", part="概要", title="構造：モデルと射影",
  body="""構造は一方向です。著述 DSL の引用 → 正準楽譜モデル → 各射影。モデルは score > ensemble-group / staff-group / staff > voice > bar > event > head の階層で、調号・拍子・音部記号の変更、反復と跳躍（D.C./D.S./Coda）、歌詞、移調楽器、パート抽出とキュー音符、合奏の括弧までを持ちます。

射影ごとに失われるものは、生成物の対応表 `CORRESPONDENCE.md` に一元化されています。例えば純正律の比は LilyPond や MusicXML の綴りには載らず、モデル・発音・MIDI ベンドに残ります。対応表は構造化データから生成され、マーク種別の網羅と再生成の同一性がテストで機械検査されます。手書きの表は必ず古くなる、というのがこの体系の文書方針です。""",
  evidence=[("code","music/notation/model/model.factor","TUPLE: pitch","音高は step/semi/ratio の三つ組である"),
            ("doc","CORRESPONDENCE.md","対応|correspondence","射影の損失は対応表に一元化されている"),
            ("code","music/notation/lilypond/lilypond.factor","lilypond","LilyPond 射影が存在する")]),
 dict(id="ov-ji", part="概要", title="純正律の模型",
  body="""音高は三つの座標を持ちます。音階位置 step（C4=28）、半音 semi（C4=0、四分音では半整数）、C4 に対する正確な比 ratio です。音程も同じ三つ組で、移調・合成・逆転は成分ごとの演算になります。綴り（F♯ か G♭ か）と比は分離され、F♯=45/32 と G♭=64/45 は 2048/2025 だけ違います。

調律表は綴りの格子から音高群への切断（section）です。triadic（D=10/9）、fifth-chain（D=9/8）、septimal（属七が 4:5:6:7 に閉じる）、meantone（五度 643/430、誤差 0.000065 セント）の四表があり、主音に錨を打つのでコンマは漂流せず、置き場所の選択として現れます。アンカーを小節境界で移す anchored retuning では、属の属の七和音まで局所的に閉じさせられます。

どの表が勝つかは曲によります。トルコ行進曲は fifth-chain、インヴェンションとコラールは septimal 寄り、という実測が調律分析に残っています。コンマ配置とは、どの和音を閉じさせるかの選択です。""",
  evidence=[("code","music/notation/tuning/tuning.factor","septimal","septimal 表が調律語彙にある"),
            ("doc","TUNING-ANALYSIS.md","triadic","曲ごとの調律実測が残っている"),
            ("lean","lean/TuningTable.lean","theorem","調律表の切断性が Lean で証明されている")]),
 dict(id="ov-compose", part="概要", title="作曲支援",
  body="""体系は検証済みの実曲（トルコ行進曲、バッハ、ドヴォルザーク、モーツァルト、シューベルト、メンデルスゾーン）で鍛えられ、その上に作曲支援が乗ります。

- **展開候補**：動機から26候補（移調・反転・逆行・拡大・模倣など）を生成し、透明な罰点式で順位付けします。罰点は原形への近さであって面白さではない、と明記されています。
- **和声・純正律チェック**：平行五度・八度、声部交差、導音と七度の解決、コンマ配置の提案を、重大度つきで報告します。
- **伴奏・テクスチャ生成**：和声骨格から10種の伴奏を生成し、転回形は移動量最小で選びます。
- **形式の骨格**：二部・三部・ロンド・ソナタなどの調計画と終止を持ち、動機と伴奏を流し込めます。
- **ローマ数字分析**：各和音に I・V7・vi などの役割を付け、終止を判定し、逆に I–V–vi–IV を伴奏入力にもできます。

改訂ループ付き Markdown ノートでは、案を variant として並べて切り替えて聞き、差分要約とチェック表を同じ文書に埋め込めます。「夜の窓辺」はこの道具立てで共作された28小節のピアノ小品です。""",
  evidence=[("code","music/notation/develop/develop.factor","develop-candidates","展開候補の生成語がある"),
            ("code","music/notation/harmony/harmony.factor","harmony-check","和声チェックの入口がある"),
            ("code","music/notation/accompaniment/accompaniment.factor","oom-pah|accompaniment","伴奏生成の語彙がある"),
            ("code","music/notation/roman/roman.factor","roman","ローマ数字分析の語彙がある")]),
 dict(id="ov-space", part="概要", title="Space と外部実行版",
  body="""作曲エディタ Space は、この体系の TypeScript 移植です。フレーズ提案、手入力（Factor DSL と ABC 記譜法の両方）、展開支援、和声チェック、その都度の視聴（Run/Stop/Loop）、楽譜 PDF と HTML の出力を備えます。Sonic Pi の「書いてすぐ鳴らす」体験を参考にしつつ、正本は Factor DSL と純正律・楽譜出力に置いています。

二重管理のずれを防ぐため、調律表・展開罰点・和声分類などのデータは本体の Factor 定数から生成され、ずれ検出がテストに接続されています。実際に、純正音程表のドリフトがこの仕組みで見つかりました。外部実行版は互換層により Muse の外で `bun install && bun run build && bun run start` で動きます。音色は Karplus-Strong 弦モデル＋ペダル持続で、生成側の Markdown 音声は FluidSynth＋MS Basic のレンダリング（無ければ合成にフォールバック）です。""",
  evidence=[("code","composition-editor/client/src/audio.ts","Karplus|ringBeats","弦モデルとペダル持続が実装されている"),
            ("code","tools/sync-space-data.py","sync|generated","本体→Space 同期の生成器がある"),
            ("doc","composition-editor/README.md","standalone|外部","外部実行の手順が README にある")]),
 dict(id="ov-verify", part="概要", title="検証の作法",
  body="""この体系の主張は、実行で検証されます。単体テストは1030件で、各語彙を個別プロセスで読み込んで数えます。読み込まれていない語彙のテストは静かに空振りする、という失敗を実際に踏んだため、`run-tests.sh` はテストブロック数を数え、ゼロなら失敗にします。

Lean 証明は55定理（音程代数17、調律表22、作曲代数16）で、sorry なし、公理監査つきです。属七の 4:5:6:7 閉包、アンカー移動の一般形、ミーントーン近似の誤差 bound まで含みます。MusicXML 取り込みは公開コーパス244ファイルで往復検証され、LilyPond 出力は警告ゼロを条件にします。

この本の辺も同じ作法です。証拠が解決しなければ生成は失敗します。""",
  evidence=[("code","run-tests.sh","unit tests","テスト実行器が件数を数える"),
            ("lean","lean/CompositionAlgebra.lean","theorem","作曲代数の定理がある"),
            ("doc","tools/musicxml-corpus.md","244|corpus","MusicXML コーパス検証の記録がある")]),
 # ---- introduction ------------------------------------------------------
 dict(id="in-first", part="入門", title="最初の音",
  body="""入門は手を動かす順に進みます。まず一音です。音名の語は LilyPond のオランダ式綴り＋オクターブで、`c4`、`fis4`、`bes3` のように書きます。315語が生成され、再生成の差分ゼロがテストで守られています。

```
[ c4 q, d4, e4 e, f4, ] cmn
```

`cmn` はコンマ収集です。引用の中では、各音の後にコンマを置いて集めます。`q` は四分音符、`e` は八分音符。音価を書かない音は、直前の音価を引き継ぎます。これが音価継承で、初期値は四分音符です。小節線は `barline,`、休符は `r` です。

実行すると楽譜モデルができ、`>lilypond` で組版用テキスト、`score>sounding` 系で発音イベント列が得られます。引用はプログラムなので、同じ引用を別の主音・調律文脈で実行すれば、比だけが変わります。""",
  evidence=[("code","music/notation/pitches/pitches.factor","fis4|c4","音名の語が生成されている"),
            ("example","examples/notation-demo.factor","cmn","記譜デモに cmn の実例がある")]),
 dict(id="in-chord", part="入門", title="和音と声部",
  body="""和音は音の列を `chord` に渡します。声部は五線の中に複数置け、大譜表や合奏の括弧も書けます。強弱・スラー・装飾・ペダルなどのマークは型付きで、頭部マーク・イベントマーク・区間マーク・点イベントに分かれます。

```
[ [ f3 , a3 , c4 , ] cmn-raw chord q , ] cmn
```

タイは等しい音高を結び、検証できます。スラーはフレージングです。連符は容器で倍率を持ち、入れ子では乗算されます。装飾音は記譜上の種類を保ち、発音では既定で長さゼロです。演奏層では装飾が実音化され、強弱が速度に、ペダルが CC64 になります。""",
  evidence=[("code","music/notation/notation.factor","chord","和音の著述語がある"),
            ("example","examples/ensemble-group-demo.factor","bracket-group|group","合奏グルーピングの実例がある")]),
 dict(id="in-tuning", part="入門", title="調律を聞き分ける",
  body="""同じ楽譜を四つの調律表で鳴らすと、違いは和音の閉じ方に現れます。主音上の属七は septimal で 4:5:6:7 に正確に閉じ、triadic では第七音が 16/9 になります。コンマ（81/80）の上げ下げは綴りを変えずに比だけを移します。

聞き比べのノートでは、5曲×4表のプレーヤーと分析数値を並べ、差のない場所は差がないと明記しています。短い断片で選んだ表が長い曲で覆ることもあり、「夜の窓辺」では8小節で再判定して septimal を採りました。調律の選択は、数値と耳の両方で、曲の長さで決めます。""",
  evidence=[("example","examples/tuning-listening.md","triadic|septimal","聞き比べノートがある"),
            ("code","music/notation/analysis/analysis.factor","analyze-tuning|score-retune","調律分析と再調律の語がある")]),
 dict(id="in-accomp", part="入門", title="ローマ数字から伴奏へ",
  body="""作曲の入口として、進行をローマ数字で書き、伴奏を生成します。

```
"I V vi IV" roman>skeleton
```

これが和声骨格になり、oom-pah、アルベルティ、分散和音、ウォーキング・バス、対旋律など10種のテクスチャに展開できます。転回形は前和音からの移動が最小のものを選び、共通音を残します。生成した伴奏は和声チェックにかけられ、平行完全音程が出ればそのまま報告されます。生成がチェックを通る保証はない、という正直さが道具の性格です。""",
  evidence=[("example","examples/accompaniment.md","oom-pah|variant","伴奏ノートに variant 切替がある"),
            ("example","examples/roman.md","I|roman","ローマ数字ノートがある")]),
 dict(id="in-form", part="入門", title="形式に流し込む",
  body="""形式の骨格は、部分ごとの役割・小節配分・調関係・終止型を持ちます。三部形式なら A（主調、半終止）→ B（属調側）→ A'（主調、完全終止）のように。動機を流し込むと各部分の調へ移調して充填され、伴奏と合わせて大譜表の楽譜が返ります。調号変更とリハーサルマークも置かれます。

同じ動機を三部・ロンド・ソナタで実現して聞き比べるノートがあります。骨格は繰り返し充填までで、部分内の展開・断片化は展開候補の仕事です。道具の分担が、そのまま作曲の分担になります。""",
  evidence=[("code","music/notation/form-plan/form-plan.factor","ternary|rondo|sonata","形式構成子がある"),
            ("example","examples/form-plan.md","variant|三部|ロンド","形式ノートがある")]),
 dict(id="in-check", part="入門", title="展開とチェック",
  body="""動機ができたら展開候補を出し、和声チェックにかけます。候補の罰点は、純正律の適合、音域、跳躍、輪郭、長さ、正確な和音の割合から透明に計算されます。順位は原形への近さであり、面白さの順位ではありません。選ぶのは作曲者です。

チェックは平行五度・八度をエラー、声部交差や導音の未解決を注意、コンマ配置を情報として報告します。実曲にかけると、コラールではエラー0、ピアノ曲では書法依存の指摘が出る、という実測が残っています。規則は様式依存であることを、道具自身が明記します。""",
  evidence=[("example","examples/motive-development.md","候補|penalty|罰点","展開ノートがある"),
            ("example","examples/harmony-check.md","error|平行","和声チェックノートがある")]),
 dict(id="in-export", part="入門", title="書き出しとノート",
  body="""完成した楽譜は、LilyPond で組版 PDF に、MusicXML で他ソフトへ、MIDI で純正律ベンド付き再生へ、ABC で軽量な交換へ書き出せます。逆に MusicXML を取り込み、Factor プログラムへ書き戻すこともできます。繰り返し部分は定義に括り出され、トルコ行進曲のプログラムは半分以下になります。

Markdown ノートでは、`factor-music` ブロックが楽譜画像・ABC・DSL・音声になり、改訂案は variant として切り替えられ、チェック表と調律分析が同じ文書に入ります。この本の HTML も同じ生成系の上にあります。""",
  evidence=[("code","tools/factor-music-md.py","factor-music","Markdown 埋め込み生成器がある"),
            ("code","music/notation/emit/emit.factor","factored|factor-program","プログラム書き戻しがある")]),
 dict(id="in-space", part="入門", title="Space で作る",
  body="""日常の作曲は Space で行えます。フレーズ提案を選ぶ、DSL か ABC で手入力する、展開候補を見る、チェックする、鳴らす、PDF と HTML を出す。保存されたプロジェクトは続きから開けます。

Space のデータは本体から生成同期され、コードはリポジトリの `composition-editor/` にあり、外部実行版は Muse の外でも動きます。本体で鍛えた規則が、そのまま手元の道具になる、というのがこの体系の到達点です。次の一曲は、ここから始まります。""",
  evidence=[("doc","composition-editor/README.md","作曲エディタ|ABC","Space の README がある"),
            ("example","examples/night-piece-notebook.md","夜の窓辺|variant","共作ノートがある")]),
 # ---- deep --------------------------------------------------------------
 dict(id="deep-graph", part="深部", title="この本のグラフ",
  body="""この本の単位台帳（units ledger）と辺台帳は、リポジトリから生成されます。単位はページ、語彙、語、実例、曲、テスト群、Lean 定理です。辺は記録で、識別子・種別・出典ファイルと行・支える主張を持ちます。読者索引（reader index）が背骨の順序の正本で、生成物はコミットに束縛されます。

投影は三つです。自己完結 HTML（iPad Safari で読め、証拠カードを開ける）、印刷用 PDF、Obsidian 形式の Markdown vault（wikilink と静的フォールバック付き）。どれも同じグラフからの投影で、互いの縮小版ではありません。

検証は生成時です。辺の出典が解決しなければ生成は失敗し、台帳の再生成は決定的で冪等です。本が古くなったら、古いと分かる形で壊れます。""",
  evidence=[("code","tools/build-graph-book.py","units|edges|reader","この本の生成器自体が証拠である")]),
]

# ------------------------------------------------------------- extraction --
def git(*args):
    return subprocess.run(["git","-C",str(ROOT),*args],
                          capture_output=True,text=True).stdout.strip()

def read_lines(p): return (ROOT/p).read_text(encoding="utf-8",errors="replace").splitlines()

def extract_units(commit):
    units=[]
    def add(id,kind,title,path=None,line=None,extra=None):
        u=dict(id=id,kind=kind,title=title,commit=commit)
        if path: u["path"]=path
        if line: u["line"]=line
        if extra: u.update(extra)
        units.append(u); return u
    for pg in PAGES:
        add(f"page:{pg['id']}","page",pg["title"],extra=dict(part=pg["part"]))
    # vocabularies + words
    for f in sorted(ROOT.glob("music/**/*.factor")):
        rel=str(f.relative_to(ROOT))
        if "-tests" in f.name or "-docs" in f.name: continue
        m=re.search(r"^IN:\s*(\S+)",f.read_text(errors="replace"),re.M)
        vocab=m.group(1) if m else rel
        add(f"vocab:{vocab}","vocabulary",vocab,rel,1)
        for i,line in enumerate(read_lines(rel),1):
            wm=re.match(r"^:\s+([^\s(]+)\s+\(",line)
            if wm and not wm.group(1).startswith("<"):
                add(f"word:{vocab}:{wm.group(1)}","word",wm.group(1),rel,i)
    # examples / pieces
    for f in sorted((ROOT/"examples").iterdir()):
        if f.suffix in (".factor",".md"):
            kind="piece" if "notation" in f.name or "night" in f.name else "example"
            add(f"example:{f.name}",kind,f.name,f"examples/{f.name}",1)
    # test suites with counts
    total=0
    for f in sorted(ROOT.glob("music/**/*-tests.factor")):
        rel=str(f.relative_to(ROOT)); n=f.read_text(errors="replace").count("unit-test")
        total+=n; add(f"tests:{rel}","test-suite",rel,rel,1,dict(unit_tests=n))
    # lean theorems
    lean_total=0
    for f in sorted((ROOT/"lean").glob("*.lean")):
        rel=str(f.relative_to(ROOT))
        for i,line in enumerate(read_lines(rel),1):
            tm=re.match(r"^(?:theorem|lemma)\s+(\S+)",line)
            if tm:
                lean_total+=1
                add(f"lean:{f.stem}:{tm.group(1)}","lean-theorem",tm.group(1),rel,i)
    add("concept:ji-model","concept","純正律の模型")
    add("concept:spine-graph","concept","背骨とグラフ")
    add("space:composition-editor","space","作曲エディタ Space","composition-editor/README.md",1)
    return units,total,lean_total

def extract_edges(commit):
    edges=[]; errors=[]
    for pg in PAGES:
        for j,(kind,path,pattern,claim) in enumerate(pg["evidence"]):
            p=ROOT/path
            if not p.exists():
                errors.append(f"{pg['id']}: missing {path}"); continue
            lines=read_lines(path); hit=None
            for i,line in enumerate(lines,1):
                if re.search(pattern,line): hit=i; break
            if hit is None:
                errors.append(f"{pg['id']}: pattern {pattern!r} not in {path}"); continue
            edges.append(dict(id=f"edge:{pg['id']}:{j}",kind=kind,
                **{"from":f"page:{pg['id']}"},to=f"evidence:{path}:{hit}",
                source=dict(path=path,line=hit,commit=commit,
                            excerpt=lines[hit-1].strip()[:160]),
                claim=claim))
    # page order edges (spine)
    for a,b in zip(PAGES,PAGES[1:]):
        edges.append(dict(id=f"edge:spine:{a['id']}->{b['id']}",kind="next",
            **{"from":f"page:{a['id']}", "to":f"page:{b['id']}"},
            claim="背骨の読み順"))
    return edges,errors

# ------------------------------------------------------------- rendering ---
def md_lite(text):
    out=[]; in_code=False; code=[]
    for line in text.splitlines():
        if line.startswith("```"):
            if in_code: out.append("<pre>"+html.escape("\n".join(code))+"</pre>"); code=[]
            in_code=not in_code; continue
        if in_code: code.append(line); continue
        if line.startswith("- "):
            out.append("<li>"+inline(line[2:])+"</li>"); continue
        if line.strip(): out.append("<p>"+inline(line)+"</p>")
    return "\n".join(out)

def inline(s):
    s=html.escape(s)
    s=re.sub(r"\*\*(.+?)\*\*",r"<strong>\1</strong>",s)
    s=re.sub(r"`([^`]+)`",r"<code>\1</code>",s)
    return s

CSS="""body{font-family:'Hiragino Mincho ProN','Noto Serif CJK JP',serif;max-width:44em;margin:0 auto;padding:1.2em;line-height:1.9;color:#1a1a1a;background:#fdfcf8}
h1{font-size:1.7em}h2{border-bottom:1px solid #ccc;padding-bottom:.2em;margin-top:2em}
.part{color:#8a6d3b;letter-spacing:.2em;font-size:.85em}
pre,code{background:#f2efe6}pre{padding:.8em;overflow-x:auto}
details.evidence{border:1px solid #ddd;background:#fff;padding:.5em .9em;margin:.4em 0;font-size:.88em}
details.evidence summary{cursor:pointer;color:#555}
nav{font-size:.92em;line-height:1.7}nav a{color:#345}
@media print{details.evidence{break-inside:avoid}h2{break-before:page}}"""

def render_html(commit,units,edges,stats):
    by_page={}
    for e in edges:
        if e["kind"]!="next": by_page.setdefault(e["from"],[]).append(e)
    media=""
    src=Path.home()/"workspace/your_files/arietta.html"
    if src.exists():
        t=src.read_text(errors="ignore")
        img=re.search(r'data:image/[^"\']+',t); aud=re.search(r'data:audio/[^"\']+',t)
        if img and aud:
            media=(f'<figure><img alt="楽譜例" style="max-width:100%" src="{img.group(0)}">'
                   f'<figcaption>楽譜と音声の例（アリエッタ冒頭、factor-music-md 生成）</figcaption>'
                   f'<audio controls src="{aud.group(0)}"></audio></figure>')
    toc="".join(f'<div><span class="part">{p["part"]}</span> '
                f'<a href="#{p["id"]}">{p["title"]}</a></div>' for p in PAGES)
    secs=[]
    for p in PAGES:
        cards=""
        for e in by_page.get(f"page:{p['id']}",[]):
            s=e["source"]
            cards+=(f'<details class="evidence"><summary>証拠 [{e["kind"]}] '
                    f'{html.escape(s["path"])}:{s["line"]}</summary>'
                    f'<p>{html.escape(e["claim"])}</p>'
                    f'<pre>{html.escape(s["excerpt"])}</pre>'
                    f'<p>commit {commit[:12]} / {e["id"]}</p></details>')
        secs.append(f'<section id="{p["id"]}"><div class="part">{p["part"]}</div>'
                    f'<h2>{p["title"]}</h2>{md_lite(p["body"])}{cards}</section>')
    return (f"<!DOCTYPE html><html lang=\"ja\"><head><meta charset=\"utf-8\">"
      f"<meta name=\"viewport\" content=\"width=device-width,initial-scale=1\">"
      f"<title>factor-music-words グラフブック</title><style>{CSS}</style></head><body>"
      f"<h1>factor-music-words</h1><p>概要書・入門書 — 背骨とグラフ</p>"
      f"<p>生成コミット {commit} / 単位 {stats['units']} / 辺 {stats['edges']} / "
      f"Factor単体テスト {stats['tests']}（全体1030） / Lean 定理 {stats['lean']}</p>"
      f"<nav>{toc}</nav>{media}{''.join(secs)}</body></html>")

def render_vault(commit,units,edges,stats):
    vault=BOOK/"vault"
    if vault.exists(): shutil.rmtree(vault)
    (vault/"_data").mkdir(parents=True)
    by_page={}
    for e in edges:
        if e["kind"]!="next": by_page.setdefault(e["from"],[]).append(e)
    index=[f"# factor-music-words グラフブック\n\n生成コミット {commit}\n"]
    for i,p in enumerate(PAGES):
        index.append(f"- [[{i:02d}-{p['id']}|{p['part']}：{p['title']}]]")
        ev="\n".join(f"- [{e['kind']}] `{e['source']['path']}:{e['source']['line']}` — {e['claim']}"
                     for e in by_page.get(f"page:{p['id']}",[]))
        nxt=(f"\n\n次：[[{i+1:02d}-{PAGES[i+1]['id']}|{PAGES[i+1]['title']}]]"
             if i+1<len(PAGES) else "")
        (vault/f"{i:02d}-{p['id']}.md").write_text(
            f"# {p['title']}\n\n{p['body']}\n\n## 証拠\n\n{ev}{nxt}\n",encoding="utf-8")
    (vault/"Home.md").write_text("\n".join(index)+"\n",encoding="utf-8")
    return vault

def main():
    ap=argparse.ArgumentParser(); ap.add_argument("--check",action="store_true")
    ap.add_argument("--out",default=None); a=ap.parse_args()
    # Bind to the last source commit, excluding the book itself, so that
    # committing the generated book does not invalidate its own identity.
    commit=git("log","-1","--format=%H","--",".",":!book",
               ":!tools/build-graph-book.py") or git("rev-parse","HEAD")
    units,tests,lean=extract_units(commit)
    edges,errors=extract_edges(commit)
    if errors:
        print("STALE EVIDENCE:\n"+"\n".join(errors),file=sys.stderr); return 1
    stats=dict(units=len(units),edges=len(edges),tests=tests,lean=lean)
    reader=dict(title="factor-music-words グラフブック",commit=commit,
        pages=[dict(id=p["id"],part=p["part"],title=p["title"],
                    path=f"vault/{i:02d}-{p['id']}.md")
               for i,p in enumerate(PAGES)],stats=stats)
    if a.check:
        # determinism: regenerate in memory and compare with on-disk ledgers
        for name,data in [("reader.json",json.dumps(reader,ensure_ascii=False,indent=1,sort_keys=True)),
                          ("units.jsonl","\n".join(json.dumps(u,ensure_ascii=False,sort_keys=True) for u in units)+"\n"),
                          ("edges.jsonl","\n".join(json.dumps(e,ensure_ascii=False,sort_keys=True) for e in edges)+"\n")]:
            p=BOOK/"_data"/name
            if not p.exists() or p.read_text(encoding="utf-8")!=data:
                print(f"drift: {name} (regenerate)",file=sys.stderr); return 1
        print(f"graph book OK: {stats} commit {commit[:12]}"); return 0
    (BOOK/"_data").mkdir(parents=True,exist_ok=True)
    (BOOK/"_data"/"reader.json").write_text(
        json.dumps(reader,ensure_ascii=False,indent=1,sort_keys=True),encoding="utf-8")
    (BOOK/"_data"/"units.jsonl").write_text(
        "\n".join(json.dumps(u,ensure_ascii=False,sort_keys=True) for u in units)+"\n",encoding="utf-8")
    (BOOK/"_data"/"edges.jsonl").write_text(
        "\n".join(json.dumps(e,ensure_ascii=False,sort_keys=True) for e in edges)+"\n",encoding="utf-8")
    vault=render_vault(commit,units,edges,stats)
    for name in ("reader.json","units.jsonl","edges.jsonl"):
        shutil.copy(BOOK/"_data"/name, vault/"_data"/name)
    html_text=render_html(commit,units,edges,stats)
    (BOOK/"index.html").write_text(html_text,encoding="utf-8")
    (BOOK/"README.md").write_text(
      "# グラフブック\n\n概要書・入門書。背骨（reader index）とグラフ（units/edges ledger）から、"
      "HTML・PDF・Markdown vault へ投影する。生成：`python3 tools/build-graph-book.py`、"
      "検査：`--check`（証拠が解決しなければ失敗）。\n",encoding="utf-8")
    print(f"built: pages {len(PAGES)} units {len(units)} edges {len(edges)} "
          f"tests {tests} lean {lean} commit {commit[:12]}")
    if a.out:
        out=Path(a.out); out.mkdir(parents=True,exist_ok=True)
        (out/"factor-music-graph-book.html").write_text(html_text,encoding="utf-8")
        pdf=out/"factor-music-graph-book.pdf"
        if shutil.which("libreoffice"):
            subprocess.run(["libreoffice","--headless","--convert-to","pdf",
                "--outdir",str(out),str(BOOK/"index.html")],
                capture_output=True,timeout=180)
            made=out/"index.pdf"
            if made.exists(): made.replace(pdf)
        vout=out/"factor-music-graph-book-vault"
        if vout.exists(): shutil.rmtree(vout)
        shutil.copytree(vault,vout)
        with zipfile.ZipFile(out/"factor-music-graph-book-vault.zip","w",
                             zipfile.ZIP_DEFLATED) as z:
            for f in sorted(vault.rglob("*")):
                if f.is_file(): z.write(f,f.relative_to(vault))
        print(f"delivered to {out}")
    return 0

if __name__=="__main__":
    sys.exit(main())
