<p align="center">
<img src="screenshot.png" width="650" style="margin:0 auto" />
</p>

<span align="center">
  
[![CI](https://github.com/TimOliver/TOStackView/workflows/CI/badge.svg)](https://github.com/TimOliver/TOStackView/actions?query=workflow%3ACI)
[![Version](https://img.shields.io/cocoapods/v/TOStackView.svg?style=flat)](http://cocoadocs.org/docsets/TOStackView)
[![GitHub license](https://img.shields.io/badge/license-MIT-blue.svg)](https://raw.githubusercontent.com/TimOliver/TOStackView/master/LICENSE)
[![Platform](https://img.shields.io/cocoapods/p/TOStackView.svg?style=flat)](https://cocoapods.org/pods/TOStackView)
  
</span>

`TOStackView` is a container view that handles laying out
a collection of subviews in a vertical or horizontal alignment. 

It is a very basic version of `UIStackView` that can be used in use cases where the flexibility and complexity of `UIStackView` isn't necessary.

I built this control after I became addicted to the simplicity of `VStack` and `HStack` in SwiftUI, and wanted similar convenience in my UIKit apps, without needing the full complexity of `UIStackView`.

## Features

* Lays out a collection of subviews in a horizontal or vertical alignment.
* Allows for controlling the alignment of the elements on the alternate axis (eg, Left-alignment in vertically stacked elements).
* Measures caller-sized children with `sizeThatFits:` and `sizeToFit`.
* Offers toolbar distribution and equal spacing, with minimum gaps and predictable overflow.
* Supports right-to-left layouts and collapses hidden arranged views.
* Preserves the original optical alignment-inset adjustment for centered horizontal content.
  This is not first/last text-baseline alignment.

## System Requirements
The library supports iOS 9.0 and above. Your Xcode SDK may require a newer deployment
target when building with a recent toolchain. The example targets iOS 15; its test
host targets iOS 17 to support current XCTest tooling.

## Installation

**As a CocoaPods Dependency**

Add the following to your Podfile:
```
pod 'TOStackView'
```

**Swift Package Manager**

Add this repository in Xcode's **File > Add Package Dependencies** and select the
`TOStackView` product. The package manifest is on `main`; use the branch until a
release containing it is tagged.

```swift
.package(url: "https://github.com/TimOliver/TOStackView.git", branch: "main")
```

Then use `import TOStackView`. The Swift class name is `StackView`; a bridging header
is only needed for manual source installation.

**Manual Installation**

Copy the folder `TOStackView` to your Xcode project.

`TOStackView` is an Objective-C project, but it has been written to work properly in Swift as well. If you are using it in a Swift project, don't forget to include it in your Objective-C bridging header.

## Examples

```objc
// Create some content views
UILabel *leftLabel = [[UILabel alloc] init];
leftLabel.text = @"Hello";
[leftLabel sizeToFit];

UILabel *rightLabel = [[UILabel alloc] init];
rightLabel.text = @"Hello";
[rightLabel sizeToFit];

// Create a stack view enclosing the content views
TOStackView *stackView = [[TOStackView alloc] initWithArrangedSubviews:@[leftLabel, rightLabel]];

// Size the stack view to wrap the content views
[stackView sizeToFit];

```

## Layout contract

Children are **caller-sized**. Size labels, images, buttons, or nested stacks before
adding them. The stack reads their `bounds.size` and changes their centers; it does
not measure text, resize children, compress content, or create constraints. Automatic
subview resizing is disabled so child autoresizing masks do not change their sizes. Child
transforms are preserved, but their transformed visual extents are not included in
spacing or fitting calculations.

`sizeThatFits:` returns the sum of visible child lengths plus minimum gaps, and the
largest perpendicular dimension. It ignores the proposed size and does not change
any frames. `sizeToFit` applies that measurement. Neither operation includes manual
offsets. An empty stack, including one whose children are all hidden, measures zero.
The stack does not provide an intrinsic content size for Auto Layout.

```swift
let stack = StackView(arrangedSubviews: [titleLabel, valueLabel])
stack.minimumSpacing = 12
stack.distribution = .equalSpacing
let requiredSize = stack.sizeThatFits(.zero)
stack.frame = CGRect(origin: .zero, size: requiredSize)
```

Distribution controls extra space along the axis:

| Mode | Behavior |
| --- | --- |
| `toolbar` (default) | Pins the first and last visible children to the edges. For an odd count greater than one, centers the middle child and distributes equal gaps within each half when both halves fit. Otherwise uses equal spacing. |
| `equalSpacing` | Distributes equal gaps between visible children and pins the ends. |

For both modes, a single child starts at the leading edge. If the container is
smaller than its fitting size, children keep their sizes and minimum gaps and
extend past the trailing edge. In RTL, the leading edge is on the right. The stack
does not enable clipping. It never automatically enlarges itself when content changes.

`alignment` controls the perpendicular axis: top/center/bottom for horizontal
stacks, leading/center/trailing for vertical stacks. Other values fall back to
center. Leading/trailing and horizontal ordering respect the effective layout
direction. Set `semanticContentAttribute` on the stack itself when forcing a
direction; UIKit does not generally propagate that attribute through descendants.
Horizontal centering retains an optical adjustment based on alignment
insets; use `UIStackView` if you need true text-baseline alignment.

## Updating content

Adding, inserting, removing, hiding, or unhiding arranged children schedules layout.
Changing the axis, distribution, alignment, spacing, or additional offsets does too.
Hiding a child preserves its place in `arrangedSubviews` and its additional offset,
but excludes it from measurement and layout.

After a child's content or size changes (including Dynamic Type), resize that child
and call `setNeedsLayout` on the stack. Call `sizeToFit` again if the stack should
wrap the new content. Nested stacks should be sized from the inside out. All view
operations belong on the main thread.

Insertion accepts indices from zero through the current count. An existing child
moves to the requested final index; the current count means append. Duplicate
children in the initializer or `addArrangedSubview:` are ignored.

`removeArrangedSubview:` removes the child from the hierarchy as well as the
arrangement. This differs from `UIStackView`. Direct `removeFromSuperview` and
reparenting also clear arrangement membership and offsets. Views added with plain
`addSubview:` are not arranged.

Use `setAdditionalOffset:forArrangedSubview:` or its index variant for physical x/y
adjustments after layout. Offsets do not mirror in RTL and can deliberately cause
overlap or overflow. Non-arranged views are ignored; invalid indices raise an
exception. The original `setAdditionalOffest:` selectors still work as deprecated
aliases.

### Behavior changes from 1.0

The toolbar remains the default, but unequal children now respect minimum gaps.
The middle item may move away from the center when there is insufficient space.
Hidden children now collapse, RTL layouts mirror, and undersized stacks overflow
instead of overlapping. Negative or non-finite spacing becomes zero. Positions
retain fractional points instead of rounding to whole points.

## Tests and performance

Run the regression suite with an installed iPhone simulator on iOS 17 or newer:

```sh
scripts/test.sh -only-testing:TOStackViewTests/TOStackViewTests
```

The script selects an available simulator. Set `SIMULATOR_ID` to choose one and
`DERIVED_DATA_PATH` to change the build output directory. CI runs on pushes and pull
requests, and also builds a separate Swift package consumer to verify integration.

Benchmarks compare `TOStackView` and `UIStackView` in four scenarios: construction
and initial layout, repeated layout, resizing, and text updates. Each measurement
runs 100 operations on five labels. Both stacks use equal spacing. The manual
stack's text-update measurements include the caller's `sizeToFit` work; UIKit's
stack measures the labels through their intrinsic content sizes.

```sh
scripts/test.sh -configuration Release -only-testing:TOStackViewTests/TOStackViewPerformanceTests
```

For meaningful shipping performance numbers, run the same test class from Xcode
on a physical device in Release configuration. XCTest reports timings in the test
results. Compare each scenario separately; repeated layout without content changes
can favor UIKit's constraint caching. These small benchmarks do not cover deep
nesting, scrolling workloads, allocations, or all text sizes. No blanket speedup is
claimed: profile the layout that matters in your app. See [one local simulator
run](BENCHMARKS.md) for sample timings and its exact scope.

## Credits
`TOStackView` was originally created by [Tim Oliver](http://twitter.com/TimOliverAU) as a component for iComics 2, an upcoming comic reader app for iOS.

iOS Device mockups used in the screenshot created by [Pixeden](http://www.pixeden.com).

## License
`TOStackView` is licensed under the MIT License, please see the [LICENSE](LICENSE) file.
