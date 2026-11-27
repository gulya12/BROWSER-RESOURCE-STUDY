# Browser Memory and CPU Resource Study

Data and code for the paper *A Comparative Analysis of Memory and CPU Resource Consumption Across Modern Web Browsers* (Student Research Challenge, Vistula University, Winter 2026/2027).

## Research question
How do Chrome, Edge and Firefox compare in RAM and CPU use when the number of open tabs grows from 1 to 20 on a standard Windows computer?

## Repository contents

| Path | What it is |
| --- | --- |
| `scripts/browser-test.ps1` | Runs all 36 tests automatically and records memory and CPU |
| `scripts/analyze.py` | Calculates averages and standard deviations, draws the charts |
| `data/browser_results.csv` | Raw measurements (36 rows, with timestamps) |
| `data/system_info.txt` | Test computer and browser versions (written by the test script) |
| `results/summary.csv` | Averages and standard deviations per browser and tab level |
| `results/fig1_memory.png`, `results/fig2_cpu.png` | Charts used in the paper |

## Method (short)
- 3 browsers × 4 tab levels (1, 5, 10, 20) × 3 runs = 36 measurements
- Dedicated browser profile per browser (created for this study), default settings except blocked video autoplay, no extensions
- Fixed list of 20 websites, opened in the same order every time
- 60 s wait, then memory and CPU read 3 times, 10 s apart, and averaged
- Values come from Windows performance counters (the same source Task Manager uses): private working set for memory, processor time divided by the number of logical cores for CPU

## How to reproduce
1. Install Chrome, Edge and Firefox. Close all other programs.
2. Run in PowerShell:
   ```
   powershell -ExecutionPolicy Bypass -File scripts\browser-test.ps1
   ```
   This takes about 1 hour. It writes `browser_results.csv` and `system_info.txt` to the Desktop.
3. Copy both files into `data/`, then run:
   ```
   pip install pandas matplotlib
   python scripts/analyze.py
   ```

## Limitations
One computer only. Websites change between runs. Tests are short, so sleeping tabs and Memory Saver are not triggered.
