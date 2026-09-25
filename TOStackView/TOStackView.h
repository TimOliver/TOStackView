//
//  TOStackView.h
//
//  Copyright 2021 Timothy Oliver. All rights reserved.
//
//  Permission is hereby granted, free of charge, to any person obtaining a copy
//  of this software and associated documentation files (the "Software"), to
//  deal in the Software without restriction, including without limitation the
//  rights to use, copy, modify, merge, publish, distribute, sublicense, and/or
//  sell copies of the Software, and to permit persons to whom the Software is
//  furnished to do so, subject to the following conditions:
//
//  The above copyright notice and this permission notice shall be included in
//  all copies or substantial portions of the Software.
//
//  THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS
//  OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
//  FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
//  AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY,
//  WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR
//  IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.

#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

/// The alignment of each subview within the stack view
typedef NS_ENUM(NSInteger, TOStackViewAlignment) {
    TOStackViewAlignmentCenter,   // Elements are aligned in the middle of the stack view
    TOStackViewAlignmentLeading,  // Elements are aligned from the leading edge
    TOStackViewAlignmentTrailing, // Elements are aligned from the trailing edge
    TOStackViewAlignmentTop,      // Elements are aligned along the top
    TOStackViewAlignmentBottom    // Elements are aligned along the bottom
};

/// How the available space along the stack's axis is distributed.
typedef NS_ENUM(NSInteger, TOStackViewDistribution) {
    /// Pins the ends and centers the middle item in odd-sized stacks when space permits.
    /// Falls back to equal spacing when centering would violate minimumSpacing.
    TOStackViewDistributionToolbar,
    /// Uses equal gaps between items, pinning the first and last to the edges.
    TOStackViewDistributionEqualSpacing
};

/// A basic container view that handles laying out
/// a collection of subviews in a vertical or horizontal alignment.
/// Uses manual layout of caller-sized children. Hidden children are excluded.
/// Child sizes are read from their bounds; the stack does not resize them.
NS_SWIFT_NAME(StackView)
@interface TOStackView : UIView

/// Create a new stack view instance with the provided direction
/// @param axis The layout direction, horizontal or vertical
- (instancetype)initWithLayoutAxis:(UILayoutConstraintAxis)axis;

/// Create a new stack view with the provided subviews
/// @param subviews The subviews to provide
- (instancetype)initWithArrangedSubviews:(NSArray<__kindof UIView *> *)subviews;

/// All of the arranged subviews currently in the stack view
@property (nonatomic, readonly) NSArray<__kindof UIView *> *arrangedSubviews;

/// The directional axis that subviews are arranged
@property (nonatomic, assign) UILayoutConstraintAxis axis;

/// The layout alignment of the arranged subviews
@property (nonatomic, assign) TOStackViewAlignment alignment;

/// The layout distribution. Defaults to TOStackViewDistributionToolbar.
@property (nonatomic, assign) TOStackViewDistribution distribution;

/// The minimum gap between visible children. Defaults to 20; negative or non-finite values become zero.
/// If bounds are too small, children overflow the trailing edge instead of overlapping.
@property (nonatomic, assign) CGFloat minimumSpacing;

/// Add another arranged subview to the stack view
- (void)addArrangedSubview:(UIView *)subview;

/// Removes the view from both the arrangement and the view hierarchy.
/// Direct removal or reparenting also removes its arrangement and additional offset.
- (void)removeArrangedSubview:(UIView *)subview;

/// Inserts a new view or moves an existing view to the final index, without duplication.
/// An index equal to the current count appends. Out-of-range indices raise NSRangeException.
- (void)insertArrangedSubview:(UIView *)subview atIndex:(NSInteger)index;

/// Sets a physical x/y offset after layout, without changing the measured size.
/// Offsets can intentionally move children outside the stack or into their neighbors.
- (void)setAdditionalOffset:(CGPoint)offset forArrangedSubviewAtIndex:(NSInteger)index;

/// Sets an offset for an arranged child. Non-arranged views are ignored.
- (void)setAdditionalOffset:(CGPoint)offset forArrangedSubview:(UIView *)view;

/// Compatibility aliases for the original misspelled selectors.
- (void)setAdditionalOffest:(CGPoint)offset forArrangedSubviewAtIndex:(NSInteger)index
    __attribute__((deprecated("Use setAdditionalOffset:forArrangedSubviewAtIndex:")));
- (void)setAdditionalOffest:(CGPoint)offset forArrangedSubview:(UIView *)view
    __attribute__((deprecated("Use setAdditionalOffset:forArrangedSubview:")));

/// Measures visible children's bounds plus minimum gaps, without mutating any frames.
/// The proposed size is ignored: children are never compressed or measured automatically.
- (CGSize)sizeThatFits:(CGSize)size;

/// Resizes the stack to sizeThatFits:. Call again after changing a child's size.
- (void)sizeToFit;

@end

NS_ASSUME_NONNULL_END
