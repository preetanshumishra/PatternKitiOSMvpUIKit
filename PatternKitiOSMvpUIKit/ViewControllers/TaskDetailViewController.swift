//
//  TaskDetailViewController.swift
//  PatternKitiOSMvpUIKit
//
//  Created by Preetanshu Mishra on 2026-06-07.
//
//  Passive MVP view for the detail screen. Forwards toolbar/button actions to
//  the presenter and renders the `TaskItem` the presenter hands it.
//

import UIKit

final class TaskDetailViewController: UIViewController {
    private let presenter: TaskDetailPresenter
    private let container: AppContainer

    private let titleLabel = UILabel()
    private let priorityBadge = PaddedLabel()
    private let notesLabel = UILabel()
    private let dueLabel = UILabel()
    private let statusLabel = UILabel()
    private let toggleButton = UIButton(configuration: .tinted())
    private let deleteButton = UIButton(configuration: .gray())

    init(presenter: TaskDetailPresenter, container: AppContainer) {
        self.presenter = presenter
        self.container = container
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Details"
        view.backgroundColor = .systemBackground
        navigationItem.largeTitleDisplayMode = .never
        navigationItem.rightBarButtonItem = UIBarButtonItem(
            title: "Edit",
            primaryAction: UIAction { [weak self] _ in self?.presenter.didTapEdit() }
        )
        configureSubviews()
        presenter.attach(self)
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        presenter.didAppear()
    }

    private func configureSubviews() {
        titleLabel.font = .preferredFont(forTextStyle: .title2)
        titleLabel.numberOfLines = 0

        priorityBadge.font = .preferredFont(forTextStyle: .caption1)
        priorityBadge.layer.cornerRadius = 6
        priorityBadge.clipsToBounds = true
        priorityBadge.textInsets = UIEdgeInsets(top: 4, left: 8, bottom: 4, right: 8)
        priorityBadge.setContentHuggingPriority(.required, for: .horizontal)

        let titleRow = UIStackView(arrangedSubviews: [titleLabel, priorityBadge])
        titleRow.axis = .horizontal
        titleRow.spacing = 8
        titleRow.alignment = .top

        notesLabel.font = .preferredFont(forTextStyle: .body)
        notesLabel.numberOfLines = 0
        notesLabel.textColor = .secondaryLabel

        dueLabel.font = .preferredFont(forTextStyle: .subheadline)
        statusLabel.font = .preferredFont(forTextStyle: .subheadline)

        toggleButton.addAction(UIAction { [weak self] _ in
            self?.presenter.didTapToggle()
        }, for: .touchUpInside)

        var deleteConfig = UIButton.Configuration.gray()
        deleteConfig.baseForegroundColor = .systemRed
        deleteButton.configuration = deleteConfig
        deleteButton.setTitle("Delete", for: .normal)
        deleteButton.addAction(UIAction { [weak self] _ in self?.confirmDelete() }, for: .touchUpInside)

        let stack = UIStackView(arrangedSubviews: [
            titleRow, notesLabel, dueLabel, statusLabel, toggleButton, deleteButton,
        ])
        stack.axis = .vertical
        stack.spacing = 16
        stack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(stack)

        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 20),
            stack.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 20),
            stack.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -20),
        ])
    }

    private func confirmDelete() {
        let alert = UIAlertController(title: "Delete task?", message: nil, preferredStyle: .actionSheet)
        alert.addAction(UIAlertAction(title: "Delete", style: .destructive) { [weak self] _ in
            self?.presenter.didTapDelete()
        })
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        present(alert, animated: true)
    }
}

// MARK: - TaskDetailViewProtocol (the passive view contract)

extension TaskDetailViewController: TaskDetailViewProtocol {
    func render(_ task: TaskItem) {
        let attributes: [NSAttributedString.Key: Any] = task.isCompleted
            ? [.strikethroughStyle: NSUnderlineStyle.single.rawValue] : [:]
        titleLabel.attributedText = NSAttributedString(string: task.title, attributes: attributes)

        priorityBadge.text = task.priority.displayName
        let color = TaskCell.color(for: task.priority)
        priorityBadge.textColor = color
        priorityBadge.backgroundColor = color.withAlphaComponent(0.15)

        if let notes = task.notes, !notes.isEmpty {
            notesLabel.isHidden = false
            notesLabel.text = notes
        } else {
            notesLabel.isHidden = true
        }

        if let due = task.dueDate {
            dueLabel.isHidden = false
            dueLabel.text = "Due: " + due.formatted(date: .abbreviated, time: .omitted)
        } else {
            dueLabel.isHidden = true
        }

        statusLabel.text = "Status: " + (task.isCompleted ? "Completed" : "Active")
        toggleButton.setTitle(task.isCompleted ? "Mark as active" : "Mark as completed", for: .normal)
    }

    func showUnavailable() {
        // The task was deleted out from under this screen — leave it.
        navigationController?.popViewController(animated: true)
    }

    func showError(_ message: String) {
        let alert = UIAlertController(title: "Something went wrong", message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .cancel))
        present(alert, animated: true)
    }

    func routeToEdit(task: TaskItem) {
        let formVC = container.makeTaskFormViewController(mode: .edit(task))
        present(UINavigationController(rootViewController: formVC), animated: true)
    }

    func close() {
        navigationController?.popViewController(animated: true)
    }
}
