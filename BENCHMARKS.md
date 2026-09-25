# Benchmark sample — September 25, 2026

One local Release run on an **iPhone 16 Pro simulator, iOS 18.5, arm64**, built
with **Xcode 27.0 beta (27A5252f)**. These are simulator timings, not physical-device
performance claims. All 35 tests passed (27 functional tests and 8 measurements).

Each XCTest measurement performs 100 operations and is repeated 10 times. The
values below are the mean total duration divided by 100, expressed per operation.
Both implementations contain five labels and use equal spacing with a 20-point
minimum gap. Neither benchmark includes a scrolling container or nested stacks.

| Scenario | TOStackView | UIStackView |
| --- | ---: | ---: |
| Construction + first layout | 229.1 µs | 859.8 µs |
| Repeated layout | 5.9 µs | 239.8 µs |
| Resizing | 9.7 µs | 249.9 µs |
| Text updates | 93.0 µs | 364.1 µs |

Construction includes creating labels, setting their font/text, sizing them,
creating the stack, and the first layout. Repeated layout explicitly calls
`setNeedsLayout` and `layoutIfNeeded`; it is not an idle/no-op frame benchmark.
Resizing alternates between widths of 500 and 600 points. Text updates alternate
between two strings on every label. TOStackView's update cost includes the caller's
`sizeToFit` calls; UIStackView uses UILabel's intrinsic content size.

TOStackView was faster in each scenario in this run. The absolute costs, relative
advantage, and variability will depend on OS version, hardware, hierarchy, and
content. Run on a physical device in Release before using these figures to make
an application-level performance decision. No benchmark baseline or speedup
threshold is enforced in CI.

Reproduce the measurements with:

```sh
scripts/test.sh -configuration Release -only-testing:TOStackViewTests/TOStackViewPerformanceTests
```

Set `SIMULATOR_ID` to choose an installed simulator. For device measurements,
select the test class and a physical device in Xcode, with the scheme's Test action
set to Release. XCTest retains the full samples in the test result bundle.
