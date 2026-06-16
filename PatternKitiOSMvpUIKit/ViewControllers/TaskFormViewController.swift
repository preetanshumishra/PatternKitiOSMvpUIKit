//
//  TaskFormViewController.swift
//  PatternKitiOSMvpUIKit
//
//  Created by Preetanshu Mishra on 2026-06-07.
//
//  Passive MVP view for the create/edit form. Forwards every field change to
//  the presenter and reflects the presenter's commands (seed values, Save
//  enabled state, close). It holds no validation or persistence logic itself.
//

import UIKit

final class TaskFormViewController: UIViewController {
    private let presenter: TaskFormPresenter

    private let titleField = UITextField()
    private let notesView = UITextView()
    private let dueDateSwitch = UISwitch()
    private let datePicker = UIDatePicker()
    private let priorityControl = UISegmentedControl(items: Priority.allCases.map(\.displayName))
    private lazy var saveButton = UIBarButtonItem(
        systemItem: .save,
        primaryAction: UIAction { [weak self] _ in self?.presenter.didTapSave() }
    )

    init(presenter: TaskFormPresenter) {
        self.presenter = presenter
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = presenter.screenTitle
        view.backgroundColor = .systemGroupedBackground
        navigationItem.largeTitleDisplayMode = .never
        navigationItem.leftBarButtonItem = UIBarButtonItem(
            systemItem: .cancel,
            primaryAction: UIAction { [weak self] _ in self?.presenter.didTapCancel() }
        )
        navigationItem.rightBarButtonItem = saveButton
        configureSubviews()
        presenter.attach(self)
    }

    private func configureSubviews() {
        titleField.placeholder = "What needs doing?"
        titleField.borderStyle = .roundedRect
        titleField.addAction(UIAction { [weak self] _ in
            self?.presenter.didChangeTitle(self?.titleField.text ?? "")
        }, for: .editingChanged)

        notesView.font = .preferredFont(forTextStyle: .body)
        notesView.layer.cornerRadius = 8
        notesView.layer.borderWidth = 1
        notesView.layer.borderColor = UIColor.separator.cgColor
        notesView.delegate = self
        notesView.heightAnchor.constraint(equalToConstant: 96).isActive = true

        dueDateSwitch.addAction(UIAction { [weak self] _ in
            guard let self else { return }
            presenter.didToggleDueDate(dueDateSwitch.isOn)
            datePicker.isHidden = !dueDateSwitch.isOn
        }, for: .valueChanged)

        datePicker.datePickerMode = .date
        datePicker.preferredDatePickerStyle = .compact
        datePicker.addAction(UIAction { [weak self] _ in
            self?.presenter.didChangeDueDate(self?.datePicker.date ?? Date())
        }, for: .valueChanged)

        priorityControl.addAction(UIAction { [weak self] _ in
            guard let self, let priority = Priority.allCases[safe: priorityControl.selectedSegmentIndex] else { return }
            presenter.didSelectPriority(priority)
        }, for: .valueChanged)

        let dueRow = UIStackView(arrangedSubviews: [label("Has due date"), UIView(), dueDateSwitch])
        dueRow.axis = .horizontal
        dueRow.spacing = 8
        dueRow.alignment = .center

        let stack = UIStackView(arrangedSubviews: [
            label("Title"), titleField,
            label("Notes"), notesView,
            dueRow, datePicker,
            label("Priority"), priorityControl,
        ])
        stack.axis = .vertical
        stack.spacing = 10
        stack.setCustomSpacing(20, after: titleField)
        stack.setCustomSpacing(20, after: notesView)
        stack.setCustomSpacing(20, after: datePicker)
        stack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(stack)

        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 20),
            stack.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 20),
            stack.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -20),
        ])
    }

    private func label(_ text: String) -> UILabel {
        let label = UILabel()
        label.text = text
        label.font = .preferredFont(forTextStyle: .headline)
        return label
    }
}

// MARK: - TaskFormViewProtocol (the passive view contract)

extension TaskFormViewController: TaskFormViewProtocol {
    func seed(_ seed: TaskFormSeed) {
        titleField.text = seed.title
        notesView.text = seed.notes
        dueDateSwitch.isOn = seed.hasDueDate
        datePicker.isHidden = !seed.hasDueDate
        datePicker.date = seed.dueDate
        priorityControl.selectedSegmentIndex = Priority.allCases.firstIndex(of: seed.priority) ?? 1
    }

    func setSaveEnabled(_ enabled: Bool) {
        saveButton.isEnabled = enabled
    }

    func showError(_ message: String) {
        let alert = UIAlertController(title: "Couldn't save", message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .cancel))
        present(alert, animated: true)
    }

    func close() {
        dismiss(animated: true)
    }
}

extension TaskFormViewController: UITextViewDelegate {
    func textViewDidChange(_ textView: UITextView) {
        presenter.didChangeNotes(textView.text)
    }
}

private extension Array {
    subscript(safe index: Int) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}
