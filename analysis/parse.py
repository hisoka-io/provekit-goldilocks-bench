"""Summarise the probe logs: `python3 -I analysis/parse.py <configs.log> <prove.log>` prints Markdown tables."""
import os
import re
import statistics
import sys


def kv(line):
    return dict(re.findall(r"(\w+)=(\S+)", line))


def configs(path):
    rows = []
    for line in open(path, encoding="utf-8"):
        if line.startswith("PGB config "):
            d = kv(line)
            d["code_switch"] = re.search(r"code_switch=\[([^\]]*)\]", line).group(1)
            d["sumcheck"] = re.search(r"sumcheck=\[([^\]]*)\]", line).group(1)
            rows.append(d)
    pows = {}
    for line in open(path, encoding="utf-8"):
        if line.startswith("PGB slots "):
            d = kv(line)
            cs = re.findall(r"cs\d+:q=(\d+):rate=[\d.]+:pow=([\d.]+)", line)
            pows[(d["field"], d["nv"])] = cs
    print("| field | witness 2^nv | rounds | code-switch slots: analytic + PoW (queries) | min sumcheck analytic | privacy bits |")
    print("|---|---:|---:|---|---:|---:|")
    for d in rows:
        cs = [float(x) for x in d["code_switch"].split(",")]
        sc = [float(x) for x in d["sumcheck"].split(",")] + [float(d["basecase_sumcheck"])]
        slots = []
        for a, (q, p) in zip(cs, pows[(d["field"], d["nv"])]):
            slots.append(f"{a:.2f} + {float(p):.2f} = {a + float(p):.2f} ({q})")
        print(f"| {d['field']} | {d['nv']} | {d['rounds']} | {'; '.join(slots)} | {min(sc):.2f} | {float(d['privacy']):.2f} |")


def prove(path):
    cells = {}
    for line in open(path, encoding="utf-8"):
        if line.startswith("PGB prove "):
            d = kv(line)
            cells.setdefault((d["field"], int(d["nv"])), []).append(d)
    print()
    print("| field | witness 2^nv | runs | prove ms min / median / max | verify ms median | proof bytes min / max (NARG + hints) |")
    print("|---|---:|---:|---|---:|---|")
    order = {"goldilocks-BF": 0, "goldilocks-EF": 1, "bn254": 2}
    for (f, nv), ds in sorted(cells.items(), key=lambda x: (x[0][1], order.get(x[0][0], 9))):
        p = [float(d["prove_ms"]) for d in ds]
        v = [float(d["verify_ms"]) for d in ds]
        t = [int(d["total"]) for d in ds]
        narg = sorted({d["narg"] for d in ds})
        print(
            f"| {f} | {nv} | {len(ds)} | {min(p):.1f} / {statistics.median(p):.1f} / {max(p):.1f} | "
            f"{statistics.median(v):.1f} | {min(t):,} / {max(t):,} (NARG {', '.join(narg)}) |"
        )


if __name__ == "__main__":
    configs(sys.argv[1])
    if len(sys.argv) > 2 and os.path.exists(sys.argv[2]):
        prove(sys.argv[2])
