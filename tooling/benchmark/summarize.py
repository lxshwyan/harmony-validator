"""Print the Markdown comparison from run.py's results.json."""
import json
import math
import re
import statistics
import sys
from pathlib import Path

data = json.loads(Path(sys.argv[1]).read_text())
baseline = data["baseline"]["hapBytes"]
variants = ["hmkit-main", "hmkit-lite", "zod", "valibot"]
print("| 实现 | 最终 HAP (B) | 比空工程增加 (B) | 冷启动中位数 (ms) | 执行后进程 PSS 中位数 (KiB) |")
print("| --- | ---: | ---: | ---: | ---: |")
for name in variants:
    record = data[name]
    launches = record["launches"]
    starts = [int(re.search(r"TotalTime:\s*(\d+)", r["start"])[1]) for r in launches]
    pss = [int(r["memorySummary"][-1].split()[1]) for r in launches]
    print(f'| {name} | {record["hapBytes"]} | {record["hapBytes"] - baseline} | {statistics.median(starts)} | {statistics.median(pss)} |')
print("\n每格为预热后每次解析的 p50 / p95 微秒数，由批次耗时除以 300 得到。\n")
print("| 输入 | " + " | ".join(variants) + " |")
print("| --- |" + " ---: |" * len(variants))
for i, label in enumerate(["字符串通过", "字符串失败", "嵌套数组通过", "嵌套数组失败", "判别联合通过", "判别联合失败", "字符串转换通过", "字符串转换失败"]):
    row = [label]
    for name in variants:
        samples = sorted(ns / 300_000 for launch in data[name]["launches"] for ns in launch["batchNs"][i])
        row.append(f"{statistics.median(samples):.2f} / {samples[math.ceil(.95 * len(samples)) - 1]:.2f}")
    print("| " + " | ".join(row) + " |")
