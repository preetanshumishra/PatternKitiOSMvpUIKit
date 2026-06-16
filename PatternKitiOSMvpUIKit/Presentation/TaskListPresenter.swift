//
//  TaskListPresenter.swift
//  PatternKitiOSMvpUIKit
//
//  Created by Preetanshu Mishra on 2026-06-07.
//
//  MVP, purist form. The view is *passive*: it implements `TaskListViewProtocol`
//  and the presenter drives it exclusively through those calls — the view never
//  reads state back from the presenter. The presenter owns all presentation
//  logic and the repository, builds an immutable `TaskListViewState`, and pushes
//  it to the view via `render(_:)`. Navigation is a presenter decision too,
//  expressed through the contract (`routeToDetail`, `routeToCreate`).
//

import Foundation

/// Immutable snapshot the presenter hands the view to render.
struct TaskListViewState {
    let tasks: [TaskItem]
    let filter: TaskFilter
    let sort: TaskSort
    let isLoading: Bool
}

/// The passive view contract — the only surface the presenter talks to.
@MainActor
protocol TaskListViewProtocol: AnyObject {
    func render(_ state: TaskListViewState)
    func showError(_ message: String)
    func routeToDetail(taskID: UUID)
    func routeToCreate()
}

@MainActor
final class TaskListPresenter {
    weak var view: TaskListViewProtocol?

    private let repository: TaskRepository
    private var allTasks: [TaskItem] = []
    private var filter: TaskFilter = .all
    private var sort: TaskSort = .dueDate
    private var isLoading = false

    init(repository: TaskRepository) {
        self.repository = repository
    }

    func attach(_ view: TaskListViewProtocol) {
        self.view = view
    }

    // MARK: - Inputs from the view

    /// Called every time the screen appears, so edits/deletes made on other
    /// screens are reflected (the repository is the shared source of truth).
    func didAppear() {
        isLoading = allTasks.isEmpty
        render()
        Task { await fetch() }
    }

    func didSelectFilter(_ filter: TaskFilter) {
        self.filter = filter
        render()
    }

    func didSelectSort(_ sort: TaskSort) {
        self.sort = sort
        render()
    }

    func didSelectTask(id: UUID) {
        view?.routeToDetail(taskID: id)
    }

    func didTapAdd() {
        view?.routeToCreate()
    }

    func didToggle(_ task: TaskItem) {
        Task {
            do {
                var updated = task
                updated.isCompleted.toggle()
                updated.updatedAt = Date()
                upsert(try await repository.update(updated))
                render()
            } catch {
                view?.showError(error.localizedDescription)
            }
        }
    }

    func didDelete(_ task: TaskItem) {
        Task {
            do {
                try await repository.delete(id: task.id)
                allTasks.removeAll { $0.id == task.id }
                render()
            } catch {
                view?.showError(error.localizedDescription)
            }
        }
    }

    func didPullToRefresh(completion: @escaping @MainActor () -> Void) {
        Task {
            await fetch()
            completion()
        }
    }

    // MARK: - Internals

    private func fetch() async {
        do {
            allTasks = try await repository.fetchAll()
        } catch {
            view?.showError(error.localizedDescription)
        }
        isLoading = false
        render()
    }

    private func upsert(_ task: TaskItem) {
        if let index = allTasks.firstIndex(where: { $0.id == task.id }) {
            allTasks[index] = task
        } else {
            allTasks.append(task)
        }
    }

    private func render() {
        let displayed = sort.sorted(allTasks.filter(filter.matches))
        view?.render(
            TaskListViewState(tasks: displayed, filter: filter, sort: sort, isLoading: isLoading)
        )
    }
}
