//
//  TaskListViewController.swift
//  PatternKitiOSMvpUIKit
//
//  Created by Preetanshu Mishra on 2026-06-07.
//
//  Passive MVP view. It owns no presentation logic: it forwards user actions to
//  the presenter and renders whatever `TaskListViewState` the presenter pushes
//  back through `render(_:)`. It performs the actual UIKit navigation when the
//  presenter commands it (building the next screen from the container).
//

import UIKit

final class TaskListViewController: UIViewController {
    // A single section. `Int` as the section identifier (a custom enum's
    // Hashable conformance is MainActor-isolated under this module's default
    // isolation, which the diffable data source's Sendable requirement rejects).
    private let mainSection = 0

    private let presenter: TaskListPresenter
    private let container: AppContainer

    private let filterControl = UISegmentedControl(items: TaskFilter.allCases.map(\.displayName))
    private let tableView = UITableView(frame: .zero, style: .plain)
    private let refreshControl = UIRefreshControl()
    private let loadingIndicator = UIActivityIndicatorView(style: .large)

    private var tasksByID: [UUID: TaskItem] = [:]
    private var currentSort: TaskSort = .dueDate

    private lazy var dataSource = UITableViewDiffableDataSource<Int, UUID>(
        tableView: tableView
    ) { [weak self] (tableView: UITableView, indexPath: IndexPath, id: UUID) -> UITableViewCell? in
        let cell = tableView.dequeueReusableCell(withIdentifier: TaskCell.reuseID, for: indexPath) as! TaskCell
        if let task = self?.tasksByID[id] {
            cell.configure(with: task)
            cell.onToggle = { [weak self] in
                guard let task = self?.tasksByID[id] else { return }
                self?.presenter.didToggle(task)
            }
        }
        return cell
    }

    init(presenter: TaskListPresenter, container: AppContainer) {
        self.presenter = presenter
        self.container = container
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Tasks"
        view.backgroundColor = .systemBackground
        configureNavigationBar()
        configureSubviews()
        presenter.attach(self)
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        presenter.didAppear()
    }

    // MARK: - Setup

    private func configureNavigationBar() {
        navigationItem.rightBarButtonItem = UIBarButtonItem(
            systemItem: .add,
            primaryAction: UIAction { [weak self] _ in self?.presenter.didTapAdd() }
        )
        navigationItem.leftBarButtonItem = UIBarButtonItem(
            image: UIImage(systemName: "arrow.up.arrow.down"),
            menu: sortMenu()
        )
    }

    private func sortMenu() -> UIMenu {
        UIMenu(title: "Sort by", children: TaskSort.allCases.map { sort in
            UIAction(
                title: sort.displayName,
                state: currentSort == sort ? .on : .off
            ) { [weak self] _ in self?.presenter.didSelectSort(sort) }
        })
    }

    private func configureSubviews() {
        filterControl.selectedSegmentIndex = 0
        filterControl.addAction(UIAction { [weak self] _ in
            guard let self, let filter = TaskFilter.allCases[safe: filterControl.selectedSegmentIndex] else { return }
            presenter.didSelectFilter(filter)
        }, for: .valueChanged)
        filterControl.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(filterControl)

        tableView.translatesAutoresizingMaskIntoConstraints = false
        tableView.register(TaskCell.self, forCellReuseIdentifier: TaskCell.reuseID)
        tableView.delegate = self
        tableView.refreshControl = refreshControl
        tableView.allowsSelectionDuringEditing = false
        view.addSubview(tableView)

        refreshControl.addAction(UIAction { [weak self] _ in
            self?.presenter.didPullToRefresh { [weak self] in self?.refreshControl.endRefreshing() }
        }, for: .valueChanged)

        loadingIndicator.hidesWhenStopped = true
        tableView.backgroundView = loadingIndicator

        let margins = view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([
            filterControl.topAnchor.constraint(equalTo: margins.topAnchor, constant: 8),
            filterControl.leadingAnchor.constraint(equalTo: margins.leadingAnchor, constant: 16),
            filterControl.trailingAnchor.constraint(equalTo: margins.trailingAnchor, constant: -16),

            tableView.topAnchor.constraint(equalTo: filterControl.bottomAnchor, constant: 8),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tableView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
        ])
    }

    private func apply(_ tasks: [TaskItem]) {
        tasksByID = Dictionary(uniqueKeysWithValues: tasks.map { ($0.id, $0) })

        let previousIDs = Set(dataSource.snapshot().itemIdentifiers)
        var snapshot = NSDiffableDataSourceSnapshot<Int, UUID>()
        snapshot.appendSections([mainSection])
        snapshot.appendItems(tasks.map(\.id), toSection: mainSection)

        let persisting = tasks.map(\.id).filter { previousIDs.contains($0) }
        if !persisting.isEmpty { snapshot.reconfigureItems(persisting) }

        dataSource.apply(snapshot, animatingDifferences: !previousIDs.isEmpty)
        updateEmptyState(isEmpty: tasks.isEmpty)
    }

    private func updateEmptyState(isEmpty: Bool) {
        guard !loadingIndicator.isAnimating else { return }
        if isEmpty {
            let label = UILabel()
            label.text = "No tasks\nTap + to add one."
            label.numberOfLines = 0
            label.textAlignment = .center
            label.textColor = .secondaryLabel
            tableView.backgroundView = label
        } else {
            tableView.backgroundView = loadingIndicator
        }
    }
}

// MARK: - TaskListViewProtocol (the passive view contract)

extension TaskListViewController: TaskListViewProtocol {
    func render(_ state: TaskListViewState) {
        currentSort = state.sort
        navigationItem.leftBarButtonItem?.menu = sortMenu()

        if let index = TaskFilter.allCases.firstIndex(of: state.filter),
           filterControl.selectedSegmentIndex != index {
            filterControl.selectedSegmentIndex = index
        }

        if state.isLoading && state.tasks.isEmpty {
            loadingIndicator.startAnimating()
        } else {
            loadingIndicator.stopAnimating()
        }

        apply(state.tasks)
    }

    func showError(_ message: String) {
        let alert = UIAlertController(title: "Something went wrong", message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .cancel))
        present(alert, animated: true)
    }

    func routeToDetail(taskID: UUID) {
        navigationController?.pushViewController(
            container.makeTaskDetailViewController(taskID: taskID), animated: true
        )
    }

    func routeToCreate() {
        let formVC = container.makeTaskFormViewController(mode: .create)
        present(UINavigationController(rootViewController: formVC), animated: true)
    }
}

extension TaskListViewController: UITableViewDelegate {
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        guard let id = dataSource.itemIdentifier(for: indexPath) else { return }
        presenter.didSelectTask(id: id)
    }

    func tableView(
        _ tableView: UITableView,
        trailingSwipeActionsConfigurationForRowAt indexPath: IndexPath
    ) -> UISwipeActionsConfiguration? {
        guard let id = dataSource.itemIdentifier(for: indexPath), let task = tasksByID[id] else { return nil }
        let delete = UIContextualAction(style: .destructive, title: "Delete") { [weak self] _, _, completion in
            self?.presenter.didDelete(task)
            completion(true)
        }
        return UISwipeActionsConfiguration(actions: [delete])
    }
}

private extension Array {
    subscript(safe index: Int) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}
