#!/usr/bin/env python3
"""Build proof-companion.pdf via the original route:
markdown-it-py -> HTML -> LibreOffice headless -> PDF
-> pypdf + reportlab (page numbers, bookmarks, metadata).

Run with the maintained venv:
  ~/workspace/tools/pdf-env/bin/python build-pdf.py
"""
import io
import os
import re
import subprocess
import sys
import tempfile
from pathlib import Path

from markdown_it import MarkdownIt
from pypdf import PdfReader, PdfWriter
from reportlab.pdfgen import canvas

HERE = Path(__file__).resolve().parent
TITLE = "Factor の機械証明：Lean への橋のコンパニオン"
AUTHOR = "金行秀"
# (file, bookmark title, unique marker text to locate its first page)
SECTIONS = [
    ("preface.md", "前書き", "本書について"),
    ("chapter1.md", "第1章 最初の例", "Factor プログラムについて、機械で証明できるだろうか"),
    ("chapter2.md", "第2章 列の証明", "第2章 列の証明：帰納法が入る"),
    ("chapter3.md", "第3章 コンビネータ", "第3章 コンビネータ：引用の写像"),
    ("chapter4.md", "第4章 タプルと代数的データ型", "第4章 タプルと代数的データ型：レコードは構造体になる"),
    ("chapter5.md", "第5章 遅延と部分性", "第5章 遅延と部分性：例外は境界に現れる"),
    ("chapter6.md", "第6章 AI との協働", "第6章 AI との協働：検証を定義時の習慣にする"),
    ("chapter7.md", "第7章 実在の語彙を通す", "第7章 実在の語彙を通す：music.forms の切り出し"),
    ("appendix.md", "付録", "本付録は参照用である"),
]
# Japanese-only fonts (IPA Font License v1.0, from moji.or.jp):
# body IPAex明朝, headings/strong IPAexゴシック (IPAex has no bold;
# bold serif fell back to NotoSerifCJKsc-Bold, i.e. Simplified-Chinese
# glyphs), code IPAゴシック (fixed width).
# Font files live outside the repo:
#   ~/workspace/tools/fonts-ipaex/IPAexfont00401/{ipaexm,ipaexg}.ttf
#   ~/workspace/tools/fonts-ipa/ipag00303/ipag.ttf
FONT_DIRS = [
    Path.home() / "workspace/tools/fonts-ipaex/IPAexfont00401",
    Path.home() / "workspace/tools/fonts-ipa/ipag00303",
]
CSS = """
@page { size: A4; margin: 2cm 1.8cm; }
body { font-family: "IPAex明朝", serif; font-size: 10.5pt; line-height: 1.7; }
h1, h2, h3, h4, strong, b { font-family: "IPAexゴシック", sans-serif; }
h1 { font-size: 17pt; } h2 { font-size: 13.5pt; } h3 { font-size: 11.5pt; }
code, pre { font-family: "IPAゴシック", monospace; font-size: 8.5pt; }
pre { white-space: pre-wrap; word-wrap: break-word; background: #f4f4f4; padding: 6pt; }
table { border-collapse: collapse; font-size: 9pt; }
th, td { border: 0.5pt solid #999; padding: 2pt 5pt; }
section { page-break-before: always; }
.titlepage { text-align: center; margin-top: 35%; }
.titlepage h1 { font-size: 24pt; line-height: 1.5; }
"""


def build_html() -> str:
    md = MarkdownIt("commonmark").enable("table")
    parts = [
        "<!DOCTYPE html><html lang='ja'><head><meta charset='utf-8'>",
        f"<title>{TITLE}</title><style>{CSS}</style></head><body>",
        "<div class='titlepage'><h1>Factor の機械証明<br>"
        "Lean への橋のコンパニオン</h1>"
        f"<p>{AUTHOR}</p><p>2026年12月</p></div>",
    ]
    for fname, _bm, _marker in SECTIONS:
        text = (HERE / fname).read_text(encoding="utf-8")
        parts.append("<section>" + md.render(text) + "</section>")
    parts.append("</body></html>")
    return "\n".join(parts)


def norm(s: str) -> str:
    return re.sub(r"\s+", "", s or "")


def main() -> int:
    with tempfile.TemporaryDirectory() as td:
        td = Path(td)
        (td / "book.html").write_text(build_html(), encoding="utf-8")
        # Register the IPA font dirs with fontconfig for this run only.
        # (A fresh LibreOffice profile changed HTML import layout --
        # 27 -> 21 pages -- so keep the default profile.)
        missing = [str(d) for d in FONT_DIRS if not d.is_dir()]
        if missing:
            print(f"WARNING: font dirs missing: {missing}", file=sys.stderr)
        dirs = "".join(f"<dir>{d}</dir>" for d in FONT_DIRS if d.is_dir())
        (td / "fonts.conf").write_text(
            '<?xml version="1.0"?><fontconfig>'
            '<include ignore_missing="yes">/etc/fonts/fonts.conf</include>'
            f"{dirs}<cachedir>{td}/fc-cache</cachedir></fontconfig>",
            encoding="utf-8")
        env = {**os.environ, "FONTCONFIG_FILE": str(td / "fonts.conf")}
        subprocess.run(
            ["libreoffice", "--headless", "--convert-to", "pdf",
             "--outdir", str(td), str(td / "book.html")],
            check=True, capture_output=True, text=True, timeout=600, env=env,
        )
        reader = PdfReader(str(td / "book.pdf"))
        writer = PdfWriter()
        for page in reader.pages:
            writer.add_page(page)

        # page numbers via reportlab overlay (skip title page)
        for i, page in enumerate(writer.pages):
            if i == 0:
                continue
            w = float(page.mediabox.width)
            buf = io.BytesIO()
            c = canvas.Canvas(buf, pagesize=(w, float(page.mediabox.height)))
            c.setFont("Helvetica", 9)
            c.drawCentredString(w / 2, 24, str(i + 1))
            c.save()
            buf.seek(0)
            page.merge_page(PdfReader(buf).pages[0])

        # top-level bookmarks located by unique marker text
        texts = [norm(p.extract_text()) for p in reader.pages]
        found = {}
        search_from = 0
        for _fname, bm, marker in SECTIONS:
            if marker is None:
                continue
            m = norm(marker)
            for i in range(search_from, len(texts)):
                if m in texts[i]:
                    # chapter title sits on same page as first subsection
                    found[bm] = i
                    search_from = i + 1
                    break
        pass
        # section bookmarks + subsection bookmarks from LibreOffice outline
        flat = []
        def walk(items):
            for it in items:
                if isinstance(it, list):
                    walk(it)
                else:
                    flat.append((reader.get_destination_page_number(it), it.title))
        walk(reader.outline)
        section_pages = sorted((found[bm], bm) for _f, bm, _m in SECTIONS if bm in found)
        for _f, bm, _m in SECTIONS:
            if bm not in found:
                print(f"WARNING: bookmark not located: {bm}", file=sys.stderr)
        parents = {}
        for pg, bm in section_pages:
            parents[bm] = writer.add_outline_item(title=bm, page_number=pg)
        starts = [pg for pg, _bm in section_pages]
        for pg, title in flat:
            if pg < 0:
                continue  # contents-page headings
            owner = None
            for spg, bm in section_pages:
                if spg <= pg:
                    owner = bm
            if owner and title != owner:
                writer.add_outline_item(title=title, page_number=pg,
                                        parent=parents[owner])
        writer.add_metadata({"/Title": TITLE, "/Author": AUTHOR})
        out = HERE / "proof-companion.pdf"
        with open(out, "wb") as fh:
            writer.write(fh)
        print(f"pages={len(reader.pages)} bookmarks={found}")
        print(out)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
