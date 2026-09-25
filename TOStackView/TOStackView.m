//
//  TOStackView.m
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


#import "TOStackView.h"
#import <math.h>

static void *TOStackViewHiddenContext = &TOStackViewHiddenContext;

@interface TOStackView () {
    NSMutableArray<UIView *> *_arrangedSubviews;
    NSMapTable<UIView *, NSValue *> *_additionalViewOffsets;
}
@end

@implementation TOStackView

- (instancetype)initWithFrame:(CGRect)frame
{
    if (self = [super initWithFrame:frame]) {
        [self commonInit];
    }
    return self;
}

- (instancetype)initWithCoder:(NSCoder *)coder
{
    if (self = [super initWithCoder:coder]) {
        [self commonInit];
    }
    return self;
}

- (instancetype)initWithLayoutAxis:(UILayoutConstraintAxis)axis
{
    if (self = [self initWithFrame:CGRectZero]) {
        _axis = axis;
    }
    return self;
}

- (instancetype)initWithArrangedSubviews:(NSArray<__kindof UIView *> *)subviews
{
    if (self = [self initWithFrame:CGRectZero]) {
        for (UIView *subview in subviews) {
            [self addArrangedSubview:subview];
        }
        [self sizeToFit];
    }
    return self;
}

- (void)commonInit
{
    _arrangedSubviews = [NSMutableArray array];
    _minimumSpacing = 20;
    // This container owns placement; autoresizing masks must not change caller-sized children.
    self.autoresizesSubviews = NO;
}

- (void)dealloc
{
    for (UIView *view in _arrangedSubviews) {
        [view removeObserver:self forKeyPath:@"hidden" context:TOStackViewHiddenContext];
    }
    // UIView tears down its hierarchy after this method and may call willRemoveSubview:.
    [_arrangedSubviews removeAllObjects];
}

#pragma mark - Arranged Subviews -

- (NSArray<UIView *> *)arrangedSubviews
{
    return [_arrangedSubviews copy];
}

- (void)addArrangedSubview:(UIView *)subview
{
    if ([_arrangedSubviews containsObject:subview]) { return; }
    [self insertArrangedSubview:subview atIndex:_arrangedSubviews.count];
}

- (void)insertArrangedSubview:(UIView *)subview atIndex:(NSInteger)index
{
    if (index < 0 || (NSUInteger)index > _arrangedSubviews.count) {
        [NSException raise:NSRangeException format:@"Arranged subview index %ld is out of range", (long)index];
    }
    NSParameterAssert(subview != nil);
    if ([_arrangedSubviews containsObject:subview]) {
        [_arrangedSubviews removeObject:subview];
        index = MIN(index, (NSInteger)_arrangedSubviews.count);
    } else {
        // Reparent before registering, so the old container can finish its cleanup.
        [self addSubview:subview];
        [subview addObserver:self forKeyPath:@"hidden" options:0 context:TOStackViewHiddenContext];
    }
    [_arrangedSubviews insertObject:subview atIndex:index];
    [self setNeedsLayout];
}

- (void)removeArrangedSubview:(UIView *)subview
{
    if (![_arrangedSubviews containsObject:subview]) { return; }
    // willRemoveSubview: handles all bookkeeping, including direct removal/reparenting.
    [subview removeFromSuperview];
}

- (void)willRemoveSubview:(UIView *)subview
{
    if ([_arrangedSubviews containsObject:subview]) {
        [subview removeObserver:self forKeyPath:@"hidden" context:TOStackViewHiddenContext];
        [_arrangedSubviews removeObject:subview];
        [_additionalViewOffsets removeObjectForKey:subview];
        [self setNeedsLayout];
    }
    [super willRemoveSubview:subview];
}

- (void)observeValueForKeyPath:(NSString *)keyPath ofObject:(id)object
                       change:(NSDictionary<NSKeyValueChangeKey, id> *)change context:(void *)context
{
    if (context == TOStackViewHiddenContext) {
        [self setNeedsLayout];
    } else {
        [super observeValueForKeyPath:keyPath ofObject:object change:change context:context];
    }
}

- (NSArray<UIView *> *)visibleArrangedSubviews
{
    NSMutableArray<UIView *> *views = [NSMutableArray arrayWithCapacity:_arrangedSubviews.count];
    for (UIView *view in _arrangedSubviews) {
        if (!view.hidden) { [views addObject:view]; }
    }
    return views;
}

#pragma mark - Measurement -

- (CGSize)fittingSizeForViews:(NSArray<UIView *> *)views
{
    BOOL horizontal = self.axis == UILayoutConstraintAxisHorizontal;
    CGFloat length = 0, breadth = 0;
    for (UIView *view in views) {
        CGSize size = view.bounds.size;
        length += horizontal ? size.width : size.height;
        breadth = MAX(breadth, horizontal ? size.height : size.width);
    }
    if (views.count > 1) { length += (views.count - 1) * self.minimumSpacing; }
    return horizontal ? CGSizeMake(length, breadth) : CGSizeMake(breadth, length);
}

- (CGSize)sizeThatFits:(CGSize)size
{
    return [self fittingSizeForViews:[self visibleArrangedSubviews]];
}

- (void)sizeToFit
{
    CGSize size = [self sizeThatFits:CGSizeZero];
    // Preserve the local leading/top corner, and avoid writing an undefined transformed frame.
    CGRect bounds = self.bounds;
    CGPoint delta = CGPointMake((size.width - bounds.size.width) * 0.5,
                               (size.height - bounds.size.height) * 0.5);
    CGAffineTransform transform = self.transform;
    CGPoint center = self.center;
    center.x += transform.a * delta.x + transform.c * delta.y;
    center.y += transform.b * delta.x + transform.d * delta.y;
    bounds.size = size;
    self.bounds = bounds;
    self.center = center;
    [self setNeedsLayout];
}

#pragma mark - Layout -

- (BOOL)isRightToLeft
{
    if (@available(iOS 10.0, *)) {
        return self.effectiveUserInterfaceLayoutDirection == UIUserInterfaceLayoutDirectionRightToLeft;
    }
    return [UIView userInterfaceLayoutDirectionForSemanticContentAttribute:self.semanticContentAttribute] ==
        UIUserInterfaceLayoutDirectionRightToLeft;
}

- (CGFloat)crossAxisOffsetForView:(UIView *)view rightToLeft:(BOOL)rightToLeft
{
    CGSize available = self.bounds.size;
    CGSize size = view.bounds.size;
    if (self.axis == UILayoutConstraintAxisHorizontal) {
        switch (self.alignment) {
            case TOStackViewAlignmentTop: return 0;
            case TOStackViewAlignmentBottom: return available.height - size.height;
            default: {
                // Preserve the original optical adjustment. This is not text-baseline alignment.
                UIEdgeInsets insets = view.viewForFirstBaselineLayout.alignmentRectInsets;
                return MAX(0, (available.height - size.height) * 0.5 + insets.bottom - insets.top);
            }
        }
    }
    switch (self.alignment) {
        case TOStackViewAlignmentLeading: return rightToLeft ? available.width - size.width : 0;
        case TOStackViewAlignmentTrailing: return rightToLeft ? 0 : available.width - size.width;
        default: return (available.width - size.width) * 0.5;
    }
}

- (void)layoutSubviews
{
    [super layoutSubviews];
    NSArray<UIView *> *views = [self visibleArrangedSubviews];
    NSUInteger count = views.count;
    if (count == 0) { return; }

    BOOL horizontal = self.axis == UILayoutConstraintAxisHorizontal;
    BOOL rightToLeft = [self isRightToLeft];
    CGRect bounds = self.bounds;
    CGFloat available = horizontal ? bounds.size.width : bounds.size.height;
    CGSize fittingSize = [self fittingSizeForViews:views];
    CGFloat required = horizontal ? fittingSize.width : fittingSize.height;
    CGFloat length = MAX(available, required);
    CGFloat gap = count > 1 ? self.minimumSpacing + (length - required) / (count - 1) : 0;
    CGFloat leadingGap = gap, trailingGap = gap;
    NSUInteger middle = count / 2;
    CGFloat middleOffset = 0;
    BOOL centerMiddle = NO;

    if (self.distribution == TOStackViewDistributionToolbar && count > 2 && count % 2 == 1) {
        CGFloat leadingLength = 0, trailingLength = 0;
        for (NSUInteger i = 0; i < count; i++) {
            CGFloat childLength = horizontal ? views[i].bounds.size.width : views[i].bounds.size.height;
            if (i < middle) { leadingLength += childLength; }
            else if (i > middle) { trailingLength += childLength; }
        }
        CGFloat middleLength = horizontal ? views[middle].bounds.size.width : views[middle].bounds.size.height;
        middleOffset = (length - middleLength) * 0.5;
        leadingGap = (middleOffset - leadingLength) / middle;
        trailingGap = (length - middleOffset - middleLength - trailingLength) / middle;
        centerMiddle = leadingGap >= self.minimumSpacing && trailingGap >= self.minimumSpacing;
    }

    CGFloat offset = 0;
    for (NSUInteger i = 0; i < count; i++) {
        UIView *view = views[i];
        CGSize size = view.bounds.size;
        CGFloat childLength = horizontal ? size.width : size.height;
        // Anchor key positions explicitly to avoid accumulated floating-point error.
        if (centerMiddle && i == middle) { offset = middleOffset; }
        if (count > 1 && i == count - 1) { offset = length - childLength; }
        CGFloat cross = [self crossAxisOffsetForView:view rightToLeft:rightToLeft];
        CGFloat x = horizontal ? (rightToLeft ? available - offset - childLength : offset) : cross;
        CGFloat y = horizontal ? cross : offset;
        CGPoint adjustment = [[_additionalViewOffsets objectForKey:view] CGPointValue];
        view.center = CGPointMake(bounds.origin.x + x + size.width * 0.5 + adjustment.x,
                                  bounds.origin.y + y + size.height * 0.5 + adjustment.y);
        offset += childLength + (centerMiddle ? (i < middle ? leadingGap : trailingGap) : gap);
    }
}

#pragma mark - Offsets -

- (void)setAdditionalOffset:(CGPoint)offset forArrangedSubview:(UIView *)view
{
    if (![_arrangedSubviews containsObject:view]) { return; }
    if (!_additionalViewOffsets) {
        _additionalViewOffsets = [NSMapTable weakToStrongObjectsMapTable];
    }
    if (CGPointEqualToPoint(offset, CGPointZero)) {
        [_additionalViewOffsets removeObjectForKey:view];
    } else {
        [_additionalViewOffsets setObject:[NSValue valueWithCGPoint:offset] forKey:view];
    }
    [self setNeedsLayout];
}

- (void)setAdditionalOffset:(CGPoint)offset forArrangedSubviewAtIndex:(NSInteger)index
{
    [self setAdditionalOffset:offset forArrangedSubview:_arrangedSubviews[index]];
}

- (void)setAdditionalOffest:(CGPoint)offset forArrangedSubview:(UIView *)view
{
    [self setAdditionalOffset:offset forArrangedSubview:view];
}

- (void)setAdditionalOffest:(CGPoint)offset forArrangedSubviewAtIndex:(NSInteger)index
{
    [self setAdditionalOffset:offset forArrangedSubviewAtIndex:index];
}

#pragma mark - Properties -

- (void)setAxis:(UILayoutConstraintAxis)axis
{
    if (_axis == axis) { return; }
    _axis = axis;
    [self setNeedsLayout];
}

- (void)setAlignment:(TOStackViewAlignment)alignment
{
    if (_alignment == alignment) { return; }
    _alignment = alignment;
    [self setNeedsLayout];
}

- (void)setDistribution:(TOStackViewDistribution)distribution
{
    if (_distribution == distribution) { return; }
    _distribution = distribution;
    [self setNeedsLayout];
}

- (void)setMinimumSpacing:(CGFloat)minimumSpacing
{
    minimumSpacing = isfinite(minimumSpacing) ? MAX(0, minimumSpacing) : 0;
    if (_minimumSpacing == minimumSpacing) { return; }
    _minimumSpacing = minimumSpacing;
    [self setNeedsLayout];
}

- (void)setSemanticContentAttribute:(UISemanticContentAttribute)semanticContentAttribute
{
    [super setSemanticContentAttribute:semanticContentAttribute];
    [self setNeedsLayout];
}

@end
