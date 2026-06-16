//
//  AppContainer.swift
//  PatternKitiOSMvpUIKit
//
//  Created by Preetanshu Mishra on 2026-06-07.
//
//  Composition root. Builds each screen as a (view controller + presenter) pair
//  wired to the shared repository. The list and detail controllers are handed
//  the container so they can build the next screen when their presenter routes.
//

import Foundation

@MainActor
final class AppContainer {
    private let repository: TaskRepository

    init(repository: TaskRepository? = nil) {
        self.repository = repository ?? MockTaskRepository()
    }

    func makeTaskListViewController() -> TaskListViewController {
        TaskListViewController(
            presenter: TaskListPresenter(repository: repository),
            container: self
        )
    }

    func makeTaskDetailViewController(taskID: UUID) -> TaskDetailViewController {
        TaskDetailViewController(
            presenter: TaskDetailPresenter(taskID: taskID, repository: repository),
            container: self
        )
    }

    func makeTaskFormViewController(mode: TaskFormMode) -> TaskFormViewController {
        TaskFormViewController(
            presenter: TaskFormPresenter(mode: mode, repository: repository)
        )
    }
}
