#!/usr/bin/env python3
"""検証ジャーナルの節目アンカー: 末尾ハッシュ等を公開用ファイルへ控える。

ジャーナルのハッシュ連鎖は改竄証跡であって暗号ではない。連鎖全体を
作り直されると内部検証では検出できないため、節目に「seq N の末尾
ハッシュ」をジャーナル外へ固定する。日常の控えは台帳ハッシュチェーン
（日次監査）が担い、こちらは GitHub へコードをアップする節目に
アンカーファイル（既定 factor/journal/journal-anchors.jsonl）へ1行
追記して一緒に公開するためのもの。公開されるのはハッシュと件数だけで、
ジャーナルの中身は含まれない。

使い方:
  journal-anchor.py append <journal-path> <label> [--out <anchors-file>]
  journal-anchor.py check  <journal-path> <label> [--out <anchors-file>]

check は label の直近アンカーと現在のジャーナルを照合し、
「seq N まで一致／以降 M 件は未控え区間」を表示する。不一致は終了コード1。
"""
import argparse, hashlib, json, sys
from datetime import datetime, timezone
from pathlib import Path

DEFAULT_OUT = Path(__file__).parent.parent / "factor/journal/journal-anchors.jsonl"

def anchor_of(path, label):
    data = Path(path).read_bytes()
    lines = [l for l in data.decode("utf-8").splitlines() if l.strip()]
    tail_seq, tail_hash = 0, "0" * 16
    if lines:
        last = json.loads(lines[-1])
        tail_seq, tail_hash = last.get("seq"), last.get("hash")
    return {"ts": datetime.now(timezone.utc).isoformat(), "label": label,
            "entries": len(lines), "tail-seq": tail_seq,
            "tail-hash": tail_hash,
            "sha256": hashlib.sha256(data).hexdigest()}

def append(args):
    rec = anchor_of(args.journal, args.label)
    out = Path(args.out)
    out.parent.mkdir(parents=True, exist_ok=True)
    with out.open("a", encoding="utf-8") as f:
        f.write(json.dumps(rec, ensure_ascii=False) + "\n")
    print(f"anchored {args.label}: seq {rec['tail-seq']} "
          f"tail {rec['tail-hash']} -> {out}")
    return 0

def check(args):
    out = Path(args.out)
    recs = [json.loads(l) for l in out.read_text(encoding="utf-8").splitlines()
            if l.strip()] if out.exists() else []
    mine = [r for r in recs if r.get("label") == args.label]
    if not mine:
        print(f"FAIL: no anchor for label {args.label} in {out}")
        return 1
    anchored = mine[-1]
    seq = anchored["tail-seq"]
    lines = [l for l in Path(args.journal).read_text(encoding="utf-8")
             .splitlines() if l.strip()]
    if len(lines) < seq:
        print(f"FAIL: anchor is seq {seq} but journal has {len(lines)} entries")
        return 1
    if seq:
        at = json.loads(lines[seq - 1])
        if at.get("seq") != seq or at.get("hash") != anchored["tail-hash"]:
            print(f"FAIL: tail hash at seq {seq} differs from anchor "
                  "(history before the anchor was rewritten)")
            return 1
    print(f"OK: {args.label} matches anchor through seq {seq}"
          + (f"; {len(lines) - seq} unanchored entries after it"
             if len(lines) > seq else ""))
    return 0

if __name__ == "__main__":
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("command", choices=["append", "check"])
    ap.add_argument("journal")
    ap.add_argument("label")
    ap.add_argument("--out", default=str(DEFAULT_OUT))
    args = ap.parse_args()
    sys.exit(append(args) if args.command == "append" else check(args))
