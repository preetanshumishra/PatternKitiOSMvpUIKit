# PatternKit — MVP (UIKit)

Part of **PatternKit**, a side-by-side reference codebase where the same small **Tasks** CRUD app is implemented once per architecture pattern across iOS and Android. Every module ships identical behaviour — the same domain model, the same three screens, the same mock data layer — so the only thing that varies is the architecture itself.

This module is the **MVP (Model–View–Presenter)** flavour on **UIKit** — MVP's natural home. It's a deliberately *purist* take: each screen's view controller is a **passive view** that implements a **view-contract protocol** (`TaskListViewProtocol`, `TaskDetailViewProtocol`, `TaskFormViewProtocol`), and the **Presenter** drives it exclusively through those calls. The view holds no presentation logic and never reads state back from the presenter — it forwards user actions and renders whatever the presenter pushes.

> **Why purist?** PatternKit already has MVVM, Clean, MVI, and TCA modules. MVP exists here as a faithful *reference*, so it's written in its classic passive-view form rather than softened toward MVVM. On UIKit that classic form reads naturally; the SwiftUI sibling (`PatternKitiOSMvpSwiftUI`) shows the same contract deliberately against the grain of a declarative UI.

## Stack

- **Language:** Swift
- **UI:** UIKit (`UITableView`, view controllers, programmatic flow)
- **Architecture:** MVP — passive view controllers behind view-contract protocols, presenters own all logic
- **DI:** Manual constructor injection (`AppContainer`)
- **Navigation:** in the views, on the presenter's command (no Coordinator). The container builds the next screen.
- **Deployment target:** iOS 17.0 minimum (built against the iOS 26.5 SDK)
- **Bundle ID:** `com.preetanshumishra.PatternKitiOSMvpUIKit`

## The Tasks feature

A single-user task list. One entity (`TaskItem`: title, optional notes, optional due date, priority, completion). Three screens:

1. **List** (`TaskListViewController`) — filter (All / Active / Completed), sort by due date or priority, swipe-to-delete, `+` to create.
2. **Detail** (`TaskDetailViewController`) — read-only fields, toggle completion, edit, delete.
3. **Form** (`TaskFormViewController`) — create or edit (mode-driven), title validation, 600 ms mock async save.

Data comes from `MockTaskRepository` — an in-memory store seeded with ~12 tasks, with configurable artificial latency and failure rate. No real network, no local persistence — intentionally, so the architecture stays the focus.

## The MVP shape

- **View (passive)** — a view controller conforming to a `…ViewProtocol`. It exposes `render(_:)` / `seed(_:)` / `setSaveEnabled(_:)` / `showError(_:)` and navigation commands (`routeToDetail`, `routeToCreate`, `routeToEdit`, `close`). It forwards user actions to the presenter (`didTapAdd`, `didSelectFilter`, `didToggle`, …) and does nothing else.
- **Presenter** — owns the presentation logic and the repository, builds an immutable `…ViewState`, and pushes it to the view. It holds the view **weakly** (the view controller retains the presenter). Navigation is a presenter decision, expressed through the contract; the view performs the actual UIKit transition.
- **Model** — `TaskItem` + the `TaskRepository`. The repository is the shared source of truth, so each screen re-reads on `viewWillAppear` and edits elsewhere are reflected (no shared view-model is passed around).

## Dependency injection

Manual constructor-based DI, no third-party container. `AppContainer` builds each screen as a (view controller + presenter) pair wired to the shared repository, and is handed to the list/detail controllers so they can build the next screen when their presenter routes.

## Project layout

```
PatternKitiOSMvpUIKit/
├── Domain/            # TaskItem, Priority, TaskFilter, TaskSort
├── Data/              # TaskRepository (contract), MockTaskRepository, seed data
├── Presentation/      # TaskList/Detail/Form Presenter + view-contract protocols + view states
├── ViewControllers/   # Passive List / Detail / Form controllers + TaskCell
├── AppContainer.swift
├── AppDelegate.swift
└── SceneDelegate.swift
```

## Build & run

Open `PatternKitiOSMvpUIKit.xcodeproj` in Xcode, then ⌘R to build and run (⌘U for tests).
