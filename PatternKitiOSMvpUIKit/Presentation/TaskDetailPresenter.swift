//
//  TaskDetailPresenter.swift
//  PatternKitiOSMvpUIKit
//
//  Created by Preetanshu Mishra on 2026-06-07.
//
//  Detail screen, MVP. The presenter loads its task from the repository by id
//  (re-reading on each appearance, so edits made on the form screen show up),
//  and drives the passive view through `TaskDetailViewProtocol`.
//

import Foundation

@MainActor
protocol TaskDetailViewProtocol: AnyObject {
    func render(_ task: TaskItem)
    func showUnavailable()
    func showError(_ message: String)
    func routeToEdit(task: TaskItem)
    func close()
}

@MainActor
final class TaskDetailPresenter {
    weak var view: TaskDetailViewProtocol?

    private let taskID: UUID
    private let repository: TaskRepository
    private var task: TaskItem?

    init(taskID: UUID, repository: TaskRepository) {
        self.taskID = taskID
        self.repository = repository
    }

    func attach(_ view: TaskDetailViewProtocol) {
        self.view = view
    }

    func didAppear() {
        Task { await load() }
    }

    func didTapToggle() {
        guard var current = task else { return }
        Task {
            do {
                current.isCompleted.toggle()
                current.updatedAt = Date()
                let saved = try await repository.update(current)
                task = saved
                view?.render(saved)
            } catch {
                view?.showError(error.localizedDescription)
            }
        }
    }

    func didTapEdit() {
        guard let task else { return }
        view?.routeToEdit(task: task)
    }

    func didTapDelete() {
        guard let task else { return }
        Task {
            do {
                try await repository.delete(id: task.id)
                view?.close()
            } catch {
                view?.showError(error.localizedDescription)
            }
        }
    }

    private func load() async {
        do {
            let all = try await repository.fetchAll()
            task = all.first { $0.id == taskID }
            if let task {
                view?.render(task)
            } else {
                view?.showUnavailable()
            }
        } catch {
            view?.showError(error.localizedDescription)
        }
    }
}
