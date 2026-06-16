//
//  TaskFormPresenter.swift
//  PatternKitiOSMvpUIKit
//
//  Created by Preetanshu Mishra on 2026-06-07.
//
//  Create/edit form, MVP. The presenter holds the editable field state, recom-
//  putes validity on every change and pushes the Save button's enabled state to
//  the passive view, and runs the create/update against the repository on save.
//

import Foundation

enum TaskFormMode {
    case create
    case edit(TaskItem)
}

/// The initial values the view seeds its controls from.
struct TaskFormSeed {
    let title: String
    let notes: String
    let hasDueDate: Bool
    let dueDate: Date
    let priority: Priority
}

@MainActor
protocol TaskFormViewProtocol: AnyObject {
    func seed(_ seed: TaskFormSeed)
    func setSaveEnabled(_ enabled: Bool)
    func showError(_ message: String)
    func close()
}

@MainActor
final class TaskFormPresenter {
    weak var view: TaskFormViewProtocol?

    let mode: TaskFormMode
    private let repository: TaskRepository

    private var title: String
    private var notes: String
    private var hasDueDate: Bool
    private var dueDate: Date
    private var priority: Priority

    init(mode: TaskFormMode, repository: TaskRepository) {
        self.mode = mode
        self.repository = repository

        switch mode {
        case .create:
            title = ""
            notes = ""
            hasDueDate = false
            dueDate = Date()
            priority = .medium
        case .edit(let task):
            title = task.title
            notes = task.notes ?? ""
            hasDueDate = task.dueDate != nil
            dueDate = task.dueDate ?? Date()
            priority = task.priority
        }
    }

    var screenTitle: String {
        switch mode {
        case .create: return "New Task"
        case .edit:   return "Edit Task"
        }
    }

    private var isValid: Bool {
        !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    func attach(_ view: TaskFormViewProtocol) {
        self.view = view
        view.seed(TaskFormSeed(
            title: title, notes: notes, hasDueDate: hasDueDate, dueDate: dueDate, priority: priority
        ))
        view.setSaveEnabled(isValid)
    }

    // MARK: - Inputs from the view

    func didChangeTitle(_ value: String) { title = value; view?.setSaveEnabled(isValid) }
    func didChangeNotes(_ value: String) { notes = value }
    func didToggleDueDate(_ on: Bool) { hasDueDate = on }
    func didChangeDueDate(_ date: Date) { dueDate = date }
    func didSelectPriority(_ value: Priority) { priority = value }
    func didTapCancel() { view?.close() }

    func didTapSave() {
        guard isValid else { return }
        let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedNotes = notes.trimmingCharacters(in: .whitespacesAndNewlines)
        let resolvedNotes = trimmedNotes.isEmpty ? nil : trimmedNotes
        let resolvedDueDate = hasDueDate ? dueDate : nil

        Task {
            do {
                switch mode {
                case .create:
                    _ = try await repository.create(
                        TaskItem(
                            title: trimmedTitle,
                            notes: resolvedNotes,
                            dueDate: resolvedDueDate,
                            priority: priority
                        )
                    )
                case .edit(let original):
                    var edited = original
                    edited.title = trimmedTitle
                    edited.notes = resolvedNotes
                    edited.dueDate = resolvedDueDate
                    edited.priority = priority
                    edited.updatedAt = Date()
                    _ = try await repository.update(edited)
                }
                view?.close()
            } catch {
                view?.showError(error.localizedDescription)
            }
        }
    }
}
