# Performance checks — v1.5.5

Run `node tests/resource-usage.test.cjs` from the project directory. All 14 behavioral tests passed on December 24, 2026.

Measured in the instrumented Node test harness: after player discovery, 100 additional scheduled callbacks caused zero additional video/iframe DOM queries; visibility change to hidden left zero scheduled discovery timers. This is a controlled operation-count measurement, not a Chrome CPU or memory measurement.

Configured visible polling interval changes from 1,000 ms to 5,000 ms (80% fewer scheduled polling opportunities before browser throttling). No percentage CPU/RAM saving is claimed. The document-wide panel recovery observer remains active while the page is loaded.

## Browser benchmark

`CHROMIUM_PATH=/path/to/chrome node tests/benchmark.cjs` requires Playwright. It compares archived v1.5.4 with current source using an isolated DOM fixture and 1,000 warmed player probes. It records browser version, task CPU time, DOM query count, and JavaScript heap before/after forced GC. It excludes Tampermonkey overhead, real provider DOMs, decoding, and networking. Heap is not total Chrome process RAM.

The browser benchmark was attempted here but blocked: `/usr/bin/chromium` references a missing `/usr/lib/chromium/chromium` binary. CPU/RAM results are unavailable, not zero.

## Future release requirement

Run behavior tests and before/after performance checks for resource-related releases. Record environment, fixture, counts, CPU time and memory with limitations. If a browser is unavailable, explicitly record the blocked measurement. For real-use validation, compare the same page with the queue stopped, visible playback, hidden playback and navigation; separate extension costs from the website/player and report repeated samples.
