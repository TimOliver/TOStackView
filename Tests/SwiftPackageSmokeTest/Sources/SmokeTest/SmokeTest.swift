import UIKit
import TOStackView

// Compiled as a downstream package to verify module exports and Swift API names.
@MainActor
public func makeStack() -> StackView {
    let label = UILabel()
    label.text = "Swift package import works"
    label.sizeToFit()
    let stack = StackView(arrangedSubviews: [label])
    stack.axis = .vertical
    stack.distribution = .equalSpacing
    stack.alignment = .leading
    stack.minimumSpacing = 8
    stack.setAdditionalOffset(CGPoint(x: 1, y: 2), forArrangedSubview: label)
    stack.setAdditionalOffset(.zero, forArrangedSubviewAt: 0)
    _ = stack.sizeThatFits(.zero)
    stack.sizeToFit()
    return stack
}
