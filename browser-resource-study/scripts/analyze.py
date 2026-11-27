"""Compute averages, standard deviations and charts from data/browser_results.csv.
Usage:  pip install pandas matplotlib   then   python scripts/analyze.py
"""
from pathlib import Path
import pandas as pd
import matplotlib.pyplot as plt

root = Path(__file__).resolve().parent.parent
df = pd.read_csv(root / "data" / "browser_results.csv", encoding="utf-8-sig")
out = root / "results"
out.mkdir(exist_ok=True)

summary = (df.groupby(["Browser", "Tabs"])
             .agg(Memory_mean=("Memory_MB", "mean"), Memory_sd=("Memory_MB", "std"),
                  CPU_mean=("CPU_percent", "mean"), CPU_sd=("CPU_percent", "std"))
             .round(1).reset_index())
summary.to_csv(out / "summary.csv", index=False)
print(summary.to_string(index=False))

for col, label, name in [("Memory_mean", "Memory (MB)", "fig1_memory.png"),
                         ("CPU_mean", "CPU (%)", "fig2_cpu.png")]:
    plt.figure(figsize=(6, 4))
    for browser, g in summary.groupby("Browser"):
        plt.plot(g["Tabs"], g[col], marker="o", label=browser)
    plt.xlabel("Open tabs"); plt.ylabel(label); plt.xticks([1, 5, 10, 20])
    plt.legend(); plt.grid(alpha=0.3); plt.tight_layout()
    plt.savefig(out / name, dpi=200); plt.close()

print("Saved summary.csv, fig1_memory.png, fig2_cpu.png in results/")
