//
//  TaskCell.swift
//  PatternKitiOSMvpUIKit
//
//  Created by Preetanshu Mishra on 2026-05-28.
//

import UIKit

final class TaskCell: UITableViewCell {
    static let reuseID = "TaskCell"

    var onToggle: (() -> Void)?

    private let toggleButton = UIButton(type: .system)
    private let titleLabel = UILabel()
    private let priorityBadge = PaddedLabel()
    private let dueLabel = UILabel()

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        setUp()
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    private func setUp() {
        accessoryType = .disclosureIndicator

        toggleButton.setContentHuggingPriority(.required, for: .horizontal)
        toggleButton.addAction(UIAction { [weak self] _ in self?.onToggle?() }, for: .touchUpInside)

        titleLabel.font = .preferredFont(forTextStyle: .body)
        titleLabel.numberOfLines = 1

        priorityBadge.font = .preferredFont(forTextStyle: .caption2)
        priorityBadge.layer.cornerRadius = 4
        priorityBadge.clipsToBounds = true
        priorityBadge.textInsets = UIEdgeInsets(top: 2, left: 6, bottom: 2, right: 6)

        dueLabel.font = .preferredFont(forTextStyle: .caption1)
        dueLabel.textColor = .secondaryLabel

        let metaRow = UIStackView(arrangedSubviews: [priorityBadge, dueLabel, UIView()])
        metaRow.axis = .horizontal
        metaRow.spacing = 8
        metaRow.alignment = .center

        let textColumn = UIStackView(arrangedSubviews: [titleLabel, metaRow])
        textColumn.axis = .vertical
        textColumn.spacing = 4

        let row = UIStackView(arrangedSubviews: [toggleButton, textColumn])
        row.axis = .horizontal
        row.spacing = 12
        row.alignment = .center
        row.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(row)

        NSLayoutConstraint.activate([
            row.leadingAnchor.constraint(equalTo: contentView.layoutMarginsGuide.leadingAnchor),
            row.trailingAnchor.constraint(equalTo: contentView.layoutMarginsGuide.trailingAnchor),
            row.topAnchor.constraint(equalTo: contentView.layoutMarginsGuide.topAnchor),
            row.bottomAnchor.constraint(equalTo: contentView.layoutMarginsGuide.bottomAnchor),
        ])
    }

    func configure(with task: TaskItem) {
        let symbol = task.isCompleted ? "checkmark.circle.fill" : "circle"
        toggleButton.setImage(UIImage(systemName: symbol), for: .normal)
        toggleButton.tintColor = task.isCompleted ? .tintColor : .secondaryLabel

        let attributes: [NSAttributedString.Key: Any] = task.isCompleted
            ? [.strikethroughStyle: NSUnderlineStyle.single.rawValue, .foregroundColor: UIColor.secondaryLabel]
            : [.foregroundColor: UIColor.label]
        titleLabel.attributedText = NSAttributedString(string: task.title, attributes: attributes)

        priorityBadge.text = task.priority.displayName
        let color = Self.color(for: task.priority)
        priorityBadge.textColor = color
        priorityBadge.backgroundColor = color.withAlphaComponent(0.15)

        if let due = task.dueDate {
            dueLabel.isHidden = false
            dueLabel.text = due.formatted(date: .abbreviated, time: .omitted)
        } else {
            dueLabel.isHidden = true
            dueLabel.text = nil
        }
    }

    static func color(for priority: Priority) -> UIColor {
        switch priority {
        case .high:   return .systemRed
        case .medium: return .systemOrange
        case .low:    return .systemBlue
        }
    }
}

/// A label that draws its text inside `textInsets` — used for the pill-shaped
/// priority badge.
final class PaddedLabel: UILabel {
    var textInsets: UIEdgeInsets = .zero { didSet { invalidateIntrinsicContentSize() } }

    override func drawText(in rect: CGRect) {
        super.drawText(in: rect.inset(by: textInsets))
    }

    override var intrinsicContentSize: CGSize {
        let size = super.intrinsicContentSize
        return CGSize(
            width: size.width + textInsets.left + textInsets.right,
            height: size.height + textInsets.top + textInsets.bottom
        )
    }
}
