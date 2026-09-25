#import <XCTest/XCTest.h>
#import "TOStackView.h"

@interface TOStackViewTests : XCTestCase
@end

@implementation TOStackViewTests

- (UIView *)viewWithWidth:(CGFloat)width height:(CGFloat)height
{
    return [[UIView alloc] initWithFrame:CGRectMake(0, 0, width, height)];
}

- (void)testEveryInitializerCanArrangeNewChildren
{
    NSArray *stacks = @[[[TOStackView alloc] init],
                        [[TOStackView alloc] initWithFrame:CGRectZero],
                        [[TOStackView alloc] initWithLayoutAxis:UILayoutConstraintAxisHorizontal],
                        [[TOStackView alloc] initWithArrangedSubviews:@[]]];
    for (TOStackView *stack in stacks) {
        UIView *first = [self viewWithWidth:10 height:10];
        UIView *last = [self viewWithWidth:20 height:10];
        [stack addArrangedSubview:first];
        [stack addArrangedSubview:last];
        [stack sizeToFit];
        [stack layoutIfNeeded];
        XCTAssertEqual(stack.arrangedSubviews.count, 2U);
        XCTAssertEqualWithAccuracy(stack.bounds.size.width, 50, 0.001);
        XCTAssertEqualWithAccuracy(last.frame.origin.x, 30, 0.001);
    }
}

- (void)testDecodedStackCanArrangeNewChildren
{
    TOStackView *original = [[TOStackView alloc] initWithFrame:CGRectZero];
    NSData *data = [NSKeyedArchiver archivedDataWithRootObject:original requiringSecureCoding:NO error:nil];
    NSKeyedUnarchiver *unarchiver = [[NSKeyedUnarchiver alloc] initForReadingFromData:data error:nil];
    unarchiver.requiresSecureCoding = NO;
    TOStackView *stack = [unarchiver decodeObjectForKey:NSKeyedArchiveRootObjectKey];
    [unarchiver finishDecoding];
    XCTAssertNotNil(stack);
    [stack addArrangedSubview:[self viewWithWidth:10 height:10]];
    [stack addArrangedSubview:[self viewWithWidth:20 height:10]];
    [stack sizeToFit];
    XCTAssertEqual(stack.arrangedSubviews.count, 2U);
    XCTAssertEqualWithAccuracy(stack.bounds.size.width, 50, 0.001);
}

- (void)testEmptyStackFitsToZeroAfterLastChildIsRemoved
{
    TOStackView *stack = [[TOStackView alloc] initWithArrangedSubviews:@[]];
    XCTAssertTrue(CGSizeEqualToSize(stack.bounds.size, CGSizeZero));
    UIView *child = [self viewWithWidth:10 height:20];
    [stack addArrangedSubview:child];
    [stack removeArrangedSubview:child];
    [stack sizeToFit];
    XCTAssertTrue(CGSizeEqualToSize(stack.bounds.size, CGSizeZero));
    [stack layoutIfNeeded];
}

- (void)testInsertionAddsNewViewsAndMovesExistingViewsWithoutDuplicates
{
    UIView *a = [self viewWithWidth:10 height:10];
    UIView *b = [self viewWithWidth:20 height:10];
    UIView *c = [self viewWithWidth:30 height:10];
    TOStackView *stack = [[TOStackView alloc] initWithArrangedSubviews:@[a, c]];
    [stack insertArrangedSubview:b atIndex:1];
    XCTAssertEqualObjects(stack.arrangedSubviews, (@[a, b, c]));
    [stack insertArrangedSubview:a atIndex:2];
    XCTAssertEqualObjects(stack.arrangedSubviews, (@[b, c, a]));
    [stack insertArrangedSubview:b atIndex:3];
    XCTAssertEqualObjects(stack.arrangedSubviews, (@[c, a, b]));
    [stack addArrangedSubview:b];
    XCTAssertEqual(stack.arrangedSubviews.count, 3U);
}

- (void)testInitializerDeduplicatesViews
{
    UIView *child = [self viewWithWidth:10 height:10];
    TOStackView *stack = [[TOStackView alloc] initWithArrangedSubviews:@[child, child]];
    XCTAssertEqual(stack.arrangedSubviews.count, 1U);
    XCTAssertEqualWithAccuracy(stack.bounds.size.width, 10, 0.001);
}

- (void)testUnequalChildrenRespectMinimumSpacingOnBothAxes
{
    for (NSNumber *axis in @[@(UILayoutConstraintAxisHorizontal), @(UILayoutConstraintAxisVertical)]) {
        UIView *a = [self viewWithWidth:100 height:100];
        UIView *b = [self viewWithWidth:10 height:10];
        UIView *c = [self viewWithWidth:10 height:10];
        TOStackView *stack = [[TOStackView alloc] initWithArrangedSubviews:@[a, b, c]];
        stack.axis = axis.integerValue;
        [stack sizeToFit];
        [stack layoutIfNeeded];
        BOOL horizontal = stack.axis == UILayoutConstraintAxisHorizontal;
        CGFloat firstGap = horizontal ? CGRectGetMinX(b.frame) - CGRectGetMaxX(a.frame) :
                                        CGRectGetMinY(b.frame) - CGRectGetMaxY(a.frame);
        CGFloat lastGap = horizontal ? CGRectGetMinX(c.frame) - CGRectGetMaxX(b.frame) :
                                       CGRectGetMinY(c.frame) - CGRectGetMaxY(b.frame);
        XCTAssertEqualWithAccuracy(firstGap, 20, 0.001);
        XCTAssertEqualWithAccuracy(lastGap, 20, 0.001);
    }
}

- (void)testSizeThatFitsMeasuresWithoutMutatingFrames
{
    UIView *a = [self viewWithWidth:20 height:10];
    UIView *b = [self viewWithWidth:30 height:40];
    TOStackView *stack = [[TOStackView alloc] initWithArrangedSubviews:@[a, b]];
    stack.frame = CGRectMake(7, 9, 200, 100);
    CGRect oldFrame = stack.frame;
    CGRect childFrame = a.frame;
    CGSize measured = [stack sizeThatFits:CGSizeMake(1, 1)];
    XCTAssertTrue(CGSizeEqualToSize(measured, CGSizeMake(70, 40)));
    XCTAssertTrue(CGRectEqualToRect(stack.frame, oldFrame));
    XCTAssertTrue(CGRectEqualToRect(a.frame, childFrame));
    stack.axis = UILayoutConstraintAxisVertical;
    XCTAssertTrue(CGSizeEqualToSize([stack sizeThatFits:CGSizeZero], CGSizeMake(30, 70)));
}

- (void)testChangingAxisAndAlignmentSchedulesLayout
{
    UIView *a = [self viewWithWidth:10 height:10];
    UIView *b = [self viewWithWidth:20 height:20];
    TOStackView *stack = [[TOStackView alloc] initWithArrangedSubviews:@[a, b]];
    stack.frame = CGRectMake(0, 0, 100, 100);
    [stack layoutIfNeeded];
    stack.axis = UILayoutConstraintAxisVertical;
    stack.alignment = TOStackViewAlignmentTrailing;
    [stack layoutIfNeeded];
    XCTAssertTrue(CGPointEqualToPoint(a.frame.origin, CGPointMake(90, 0)));
    XCTAssertTrue(CGPointEqualToPoint(b.frame.origin, CGPointMake(80, 80)));
    stack.alignment = TOStackViewAlignmentLeading;
    [stack layoutIfNeeded];
    XCTAssertEqualWithAccuracy(a.frame.origin.x, 0, 0.001);
}

- (void)testHiddenChildrenCollapseAndUnhidingSchedulesLayout
{
    UIView *a = [self viewWithWidth:10 height:10];
    UIView *b = [self viewWithWidth:10 height:10];
    UIView *c = [self viewWithWidth:10 height:10];
    TOStackView *stack = [[TOStackView alloc] initWithArrangedSubviews:@[a, b, c]];
    [stack layoutIfNeeded];
    c.hidden = YES;
    [stack layoutIfNeeded];
    XCTAssertEqualWithAccuracy(b.frame.origin.x, 60, 0.001);
    XCTAssertTrue(CGSizeEqualToSize([stack sizeThatFits:CGSizeZero], CGSizeMake(40, 10)));
    c.hidden = NO;
    [stack layoutIfNeeded];
    XCTAssertEqualWithAccuracy(b.frame.origin.x, 30, 0.001);
    a.hidden = b.hidden = c.hidden = YES;
    XCTAssertTrue(CGSizeEqualToSize([stack sizeThatFits:CGSizeZero], CGSizeZero));
}

- (void)testDirectRemovalAndReparentingReleaseArrangement
{
    UIView *a = [self viewWithWidth:10 height:10];
    UIView *b = [self viewWithWidth:10 height:10];
    TOStackView *stack = [[TOStackView alloc] initWithArrangedSubviews:@[a, b]];
    [a removeFromSuperview];
    XCTAssertEqualObjects(stack.arrangedSubviews, (@[b]));
    TOStackView *other = [[TOStackView alloc] initWithArrangedSubviews:@[]];
    [other addArrangedSubview:b];
    XCTAssertEqual(stack.arrangedSubviews.count, 0U);
    XCTAssertEqualObjects(other.arrangedSubviews, (@[b]));
}

#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
- (void)testOffsetsScheduleLayoutAndDoNotAccumulate
{
    UIView *child = [self viewWithWidth:10 height:10];
    TOStackView *stack = [[TOStackView alloc] initWithArrangedSubviews:@[child]];
    [stack layoutIfNeeded];
    [stack setAdditionalOffest:CGPointMake(3, 4) forArrangedSubview:child];
    [stack layoutIfNeeded];
    XCTAssertTrue(CGPointEqualToPoint(child.frame.origin, CGPointMake(3, 4)));
    [stack setNeedsLayout];
    [stack layoutIfNeeded];
    XCTAssertTrue(CGPointEqualToPoint(child.frame.origin, CGPointMake(3, 4)));
}

- (void)testRemovedOffsetViewDoesNotDriftOrKeepItsOffsetWhenReadded
{
    UIView *child = [self viewWithWidth:10 height:10];
    TOStackView *stack = [[TOStackView alloc] initWithArrangedSubviews:@[child]];
    [stack setAdditionalOffest:CGPointMake(3, 4) forArrangedSubview:child];
    [stack layoutIfNeeded];
    [stack removeArrangedSubview:child];
    child.frame = CGRectMake(50, 60, 10, 10);
    [stack layoutIfNeeded];
    XCTAssertTrue(CGPointEqualToPoint(child.frame.origin, CGPointMake(50, 60)));
    [stack addArrangedSubview:child];
    [stack layoutIfNeeded];
    XCTAssertTrue(CGPointEqualToPoint(child.frame.origin, CGPointZero));
}

#pragma clang diagnostic pop

- (void)testLayoutUsesBoundsUnderContainerTransform
{
    UIView *a = [self viewWithWidth:10 height:10];
    UIView *b = [self viewWithWidth:10 height:10];
    TOStackView *stack = [[TOStackView alloc] initWithArrangedSubviews:@[a, b]];
    stack.bounds = CGRectMake(5, 7, 100, 40);
    stack.transform = CGAffineTransformMakeScale(2, 2);
    [stack layoutIfNeeded];
    XCTAssertTrue(CGPointEqualToPoint(a.frame.origin, CGPointMake(5, 22)));
    XCTAssertTrue(CGPointEqualToPoint(b.frame.origin, CGPointMake(95, 22)));
}

- (void)testRightToLeftMirrorsHorizontalOrderAndVerticalLeading
{
    UIView *a = [self viewWithWidth:10 height:10];
    UIView *b = [self viewWithWidth:20 height:20];
    TOStackView *stack = [[TOStackView alloc] initWithArrangedSubviews:@[a, b]];
    stack.frame = CGRectMake(0, 0, 100, 100);
    [stack layoutIfNeeded];
    stack.semanticContentAttribute = UISemanticContentAttributeForceRightToLeft;
    [stack layoutIfNeeded];
    XCTAssertEqualWithAccuracy(a.frame.origin.x, 90, 0.001);
    XCTAssertEqualWithAccuracy(b.frame.origin.x, 0, 0.001);
    stack.axis = UILayoutConstraintAxisVertical;
    stack.alignment = TOStackViewAlignmentLeading;
    [stack layoutIfNeeded];
    XCTAssertEqualWithAccuracy(a.frame.origin.x, 90, 0.001);
    stack.alignment = TOStackViewAlignmentTrailing;
    [stack layoutIfNeeded];
    XCTAssertEqualWithAccuracy(a.frame.origin.x, 0, 0.001);
}

- (void)testDistributionChangeRelayoutsAnUnequalToolbar
{
    UIView *a = [self viewWithWidth:100 height:10];
    UIView *b = [self viewWithWidth:10 height:10];
    UIView *c = [self viewWithWidth:10 height:10];
    TOStackView *stack = [[TOStackView alloc] initWithArrangedSubviews:@[a, b, c]];
    stack.frame = CGRectMake(0, 0, 300, 10);
    [stack layoutIfNeeded];
    XCTAssertEqualWithAccuracy(b.frame.origin.x, 145, 0.001);
    stack.distribution = TOStackViewDistributionEqualSpacing;
    [stack layoutIfNeeded];
    XCTAssertEqualWithAccuracy(b.frame.origin.x, 190, 0.001);
}

- (void)testEvenAndOddStacksDoNotOverlapWhenUndersized
{
    for (NSNumber *count in @[@4, @5, @7]) {
        TOStackView *stack = [[TOStackView alloc] initWithArrangedSubviews:@[]];
        for (NSInteger i = 0; i < count.integerValue; i++) {
            [stack addArrangedSubview:[self viewWithWidth:i == 1 ? 100 : 10 height:10]];
        }
        stack.bounds = CGRectMake(0, 0, 20, 10);
        [stack layoutIfNeeded];
        NSArray<UIView *> *children = stack.arrangedSubviews;
        for (NSUInteger i = 1; i < children.count; i++) {
            XCTAssertEqualWithAccuracy(CGRectGetMinX(children[i].frame) - CGRectGetMaxX(children[i-1].frame), 20, 0.001);
        }
    }
}

- (void)testSpacingChangeSchedulesLayoutAndNegativeSpacingIsClamped
{
    UIView *a = [self viewWithWidth:10 height:10];
    UIView *b = [self viewWithWidth:10 height:10];
    TOStackView *stack = [[TOStackView alloc] initWithArrangedSubviews:@[a, b]];
    [stack layoutIfNeeded];
    stack.minimumSpacing = 50;
    [stack layoutIfNeeded];
    XCTAssertEqualWithAccuracy(b.frame.origin.x, 60, 0.001);
    stack.minimumSpacing = -10;
    XCTAssertTrue(CGSizeEqualToSize([stack sizeThatFits:CGSizeZero], CGSizeMake(20, 10)));
}

- (void)testCorrectlySpelledOffsetsAndUnrelatedViews
{
    UIView *child = [self viewWithWidth:10 height:10];
    TOStackView *stack = [[TOStackView alloc] initWithArrangedSubviews:@[child]];
    XCTAssertTrue([stack respondsToSelector:@selector(setAdditionalOffset:forArrangedSubviewAtIndex:)]);
    if (![stack respondsToSelector:@selector(setAdditionalOffset:forArrangedSubviewAtIndex:)]) { return; }
    [stack setAdditionalOffset:CGPointMake(3, 4) forArrangedSubviewAtIndex:0];
    [stack layoutIfNeeded];
    XCTAssertTrue(CGPointEqualToPoint(child.frame.origin, CGPointMake(3, 4)));
    UIView *unrelated = [self viewWithWidth:10 height:10];
    [stack setAdditionalOffset:CGPointMake(50, 60) forArrangedSubview:unrelated];
    [stack setNeedsLayout];
    [stack layoutIfNeeded];
    XCTAssertTrue(CGPointEqualToPoint(unrelated.frame.origin, CGPointZero));
}

- (void)testInsertionRejectsInvalidIndicesWithoutReparenting
{
    UIView *child = [self viewWithWidth:10 height:10];
    UIView *parent = [[UIView alloc] init];
    [parent addSubview:child];
    TOStackView *stack = [[TOStackView alloc] initWithArrangedSubviews:@[]];
    XCTAssertThrowsSpecificNamed([stack insertArrangedSubview:child atIndex:-1], NSException, NSRangeException);
    XCTAssertThrowsSpecificNamed([stack insertArrangedSubview:child atIndex:1], NSException, NSRangeException);
    XCTAssertEqual(child.superview, parent);
}


- (void)testSurvivingChildCanChangeVisibilityAfterStackDeallocation
{
    UIView *child = [self viewWithWidth:10 height:10];
    __weak TOStackView *weakStack;
    @autoreleasepool {
        TOStackView *stack = [[TOStackView alloc] initWithArrangedSubviews:@[child]];
        weakStack = stack;
        [stack layoutIfNeeded];
    }
    XCTAssertNil(weakStack);
    XCTAssertNoThrow(child.hidden = YES);
    XCTAssertNoThrow(child.hidden = NO);
}

- (void)testUndersizedRightToLeftStackOverflowsToTheLeft
{
    UIView *a = [self viewWithWidth:10 height:10];
    UIView *b = [self viewWithWidth:20 height:10];
    TOStackView *stack = [[TOStackView alloc] initWithArrangedSubviews:@[a, b]];
    stack.semanticContentAttribute = UISemanticContentAttributeForceRightToLeft;
    stack.bounds = CGRectMake(5, 0, 20, 10);
    [stack layoutIfNeeded];
    XCTAssertEqualWithAccuracy(a.frame.origin.x, 15, 0.001);
    XCTAssertEqualWithAccuracy(b.frame.origin.x, -25, 0.001);
    XCTAssertEqualWithAccuracy(CGRectGetMinX(a.frame) - CGRectGetMaxX(b.frame), 20, 0.001);
}

- (void)testStackSemanticOverrideTakesPrecedenceOverParent
{
    UIView *parent = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 300, 100)];
    parent.semanticContentAttribute = UISemanticContentAttributeForceRightToLeft;
    UIView *a = [self viewWithWidth:10 height:10];
    UIView *b = [self viewWithWidth:20 height:10];
    TOStackView *stack = [[TOStackView alloc] initWithArrangedSubviews:@[a, b]];
    stack.semanticContentAttribute = UISemanticContentAttributeForceLeftToRight;
    [parent addSubview:stack];
    [stack layoutIfNeeded];
    XCTAssertEqualWithAccuracy(a.frame.origin.x, 0, 0.001);
    XCTAssertEqualWithAccuracy(b.frame.origin.x, 30, 0.001);
}

- (void)testTransformedChildKeepsItsSizeAndTransform
{
    UIView *child = [self viewWithWidth:20 height:10];
    child.transform = CGAffineTransformMakeScale(2, 3);
    TOStackView *stack = [[TOStackView alloc] initWithArrangedSubviews:@[child]];
    [stack layoutIfNeeded];
    XCTAssertTrue(CGSizeEqualToSize(stack.bounds.size, CGSizeMake(20, 10)));
    XCTAssertTrue(CGSizeEqualToSize(child.bounds.size, CGSizeMake(20, 10)));
    XCTAssertTrue(CGAffineTransformEqualToTransform(child.transform, CGAffineTransformMakeScale(2, 3)));
    XCTAssertTrue(CGPointEqualToPoint(child.center, CGPointMake(10, 5)));
}

- (void)testTransformedSizeToFitPreservesLocalTopLeftCorner
{
    UIView *parent = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 300, 300)];
    TOStackView *stack = [[TOStackView alloc] initWithArrangedSubviews:@[[self viewWithWidth:20 height:10]]];
    stack.frame = CGRectMake(10, 20, 200, 100);
    [parent addSubview:stack];
    stack.transform = CGAffineTransformMakeRotation(0.5);
    CGPoint corner = [stack convertPoint:stack.bounds.origin toView:parent];
    [stack sizeToFit];
    CGPoint newCorner = [stack convertPoint:stack.bounds.origin toView:parent];
    XCTAssertEqualWithAccuracy(newCorner.x, corner.x, 0.001);
    XCTAssertEqualWithAccuracy(newCorner.y, corner.y, 0.001);
    XCTAssertTrue(CGSizeEqualToSize(stack.bounds.size, CGSizeMake(20, 10)));
}

- (void)testResizingStackDoesNotResizeChildrenWithAutoresizingMasks
{
    TOStackView *stack = [[TOStackView alloc] initWithFrame:CGRectMake(0, 0, 100, 100)];
    UIView *child = [self viewWithWidth:20 height:10];
    child.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [stack addArrangedSubview:child];
    [stack layoutIfNeeded];
    stack.bounds = CGRectMake(0, 0, 200, 200);
    [stack layoutIfNeeded];
    XCTAssertTrue(CGSizeEqualToSize(child.bounds.size, CGSizeMake(20, 10)));
}

- (void)testFractionalSizesKeepMinimumGapsWithoutWholePointRounding
{
    UIView *a = [self viewWithWidth:10.25 height:10];
    UIView *b = [self viewWithWidth:10.25 height:10];
    UIView *c = [self viewWithWidth:10.25 height:10];
    TOStackView *stack = [[TOStackView alloc] initWithArrangedSubviews:@[a, b, c]];
    stack.minimumSpacing = 0.5;
    [stack sizeToFit];
    [stack layoutIfNeeded];
    XCTAssertEqualWithAccuracy(CGRectGetMinX(b.frame) - CGRectGetMaxX(a.frame), 0.5, 0.001);
    XCTAssertEqualWithAccuracy(CGRectGetMinX(c.frame) - CGRectGetMaxX(b.frame), 0.5, 0.001);
}

- (void)testPlainSubviewIsNotArrangedAndDoesNotAffectFittingSize
{
    UIView *child = [self viewWithWidth:10 height:10];
    TOStackView *stack = [[TOStackView alloc] initWithArrangedSubviews:@[child]];
    UIView *decoration = [self viewWithWidth:100 height:100];
    decoration.frame = CGRectMake(50, 60, 100, 100);
    [stack addSubview:decoration];
    [stack sizeToFit];
    [stack layoutIfNeeded];
    XCTAssertTrue(CGSizeEqualToSize(stack.bounds.size, CGSizeMake(10, 10)));
    XCTAssertTrue(CGPointEqualToPoint(decoration.frame.origin, CGPointMake(50, 60)));
    [decoration removeFromSuperview];
    XCTAssertEqual(stack.arrangedSubviews.count, 1U);
}

@end

// Opt-in benchmarks: run this class alone in Release, preferably on a physical device.
@interface TOStackViewPerformanceTests : XCTestCase
@end

@implementation TOStackViewPerformanceTests

- (UIView *)stackUsingAutoLayout:(BOOL)autoLayout
{
    NSMutableArray<UILabel *> *labels = [NSMutableArray array];
    for (NSUInteger i = 0; i < 5; i++) {
        UILabel *label = [[UILabel alloc] init];
        label.font = [UIFont systemFontOfSize:14];
        label.text = [NSString stringWithFormat:@"Item %lu", (unsigned long)i];
        [label sizeToFit];
        [labels addObject:label];
    }
    UIView *container;
    if (autoLayout) {
        UIStackView *stack = [[UIStackView alloc] initWithArrangedSubviews:labels];
        stack.distribution = UIStackViewDistributionEqualSpacing;
        stack.alignment = UIStackViewAlignmentCenter;
        stack.spacing = 20;
        container = stack;
    } else {
        TOStackView *stack = [[TOStackView alloc] initWithArrangedSubviews:labels];
        stack.distribution = TOStackViewDistributionEqualSpacing;
        container = stack;
    }
    container.frame = CGRectMake(0, 0, 500, 44);
    [container layoutIfNeeded];
    return container;
}

- (void)measureConstructionUsingAutoLayout:(BOOL)autoLayout
{
    [self measureBlock:^{
        for (NSUInteger i = 0; i < 100; i++) {
            @autoreleasepool {
                [self stackUsingAutoLayout:autoLayout];
            }
        }
    }];
}

- (void)measureLayoutUsingAutoLayout:(BOOL)autoLayout resize:(BOOL)resize updateText:(BOOL)updateText
{
    UIView *stack = [self stackUsingAutoLayout:autoLayout];
    NSArray<UILabel *> *labels = autoLayout ? ((UIStackView *)stack).arrangedSubviews :
                                             ((TOStackView *)stack).arrangedSubviews;
    [self measureBlock:^{
        for (NSUInteger i = 0; i < 100; i++) {
            @autoreleasepool {
                if (resize) { stack.bounds = CGRectMake(0, 0, i % 2 ? 500 : 600, 44); }
                if (updateText) {
                    for (UILabel *label in labels) {
                        label.text = i % 2 ? @"Short" : @"Longer text";
                        // Include the caller's text-sizing work in the manual layout cost.
                        // UIStackView measures UILabel's intrinsic content size itself.
                        if (!autoLayout) { [label sizeToFit]; }
                    }
                }
                [stack setNeedsLayout];
                [stack layoutIfNeeded];
            }
        }
    }];
}

- (void)testTOStackViewConstruction { [self measureConstructionUsingAutoLayout:NO]; }
- (void)testUIStackViewConstruction { [self measureConstructionUsingAutoLayout:YES]; }
- (void)testTOStackViewRepeatedLayout { [self measureLayoutUsingAutoLayout:NO resize:NO updateText:NO]; }
- (void)testUIStackViewRepeatedLayout { [self measureLayoutUsingAutoLayout:YES resize:NO updateText:NO]; }
- (void)testTOStackViewResizing { [self measureLayoutUsingAutoLayout:NO resize:YES updateText:NO]; }
- (void)testUIStackViewResizing { [self measureLayoutUsingAutoLayout:YES resize:YES updateText:NO]; }
- (void)testTOStackViewTextUpdates { [self measureLayoutUsingAutoLayout:NO resize:NO updateText:YES]; }
- (void)testUIStackViewTextUpdates { [self measureLayoutUsingAutoLayout:YES resize:NO updateText:YES]; }

@end
