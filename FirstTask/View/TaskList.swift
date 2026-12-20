import FirebaseAuth
import FirebaseFirestore
import SwiftUI

struct TaskList: View {
    @Environment(\.presentationMode) var presentation
    @EnvironmentObject var appSettings: AppSettings

    @State var tasks: [Task] = []
    @State var isLoadingTasks = true

    @StateObject var modalState = ModalState()
    @State var editing: Bool = false
    @State var newTaskTitle: String = ""
    @State var showingAddTaskModal = false
    @State var filteringTagName = ""
    @State var filteringTitle = ""
    @State var navigationBarTitle = "Tasks"
    @State var editingTaskID: String?
    @State var movingTask: Task?
    @State var showingProjectActionSheet = false
    @State var showingProjectEditModal = false
    @State var showingProjectMoveModal = false
    @State var showingCompleteConfirmation = false
    @State var scrollTargetTaskID: String?

    var filter: (Task) -> Bool = { _ in true }
    var project: Project?
    var taskListType: TaskListType

    var filteredTasks: [Task] {
        tasks.filter {
            filter($0)
                && $0.hasTagByName(tags: self.appSettings.tags, name: self.filteringTagName)
                && (self.filteringTitle.isEmpty || $0.title.localizedCaseInsensitiveContains(self.filteringTitle))
        }
    }

    private var isEditing: Binding<Bool> {
        Binding(
            get: { self.editingTaskID != nil },
            set: { isShowing in
                if !isShowing {
                    self.editingTaskID = nil
                }
            }
        )
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            if self.isLoadingTasks {
                ProgressView()
            } else if self.filteredTasks.isEmpty {
                ContentUnavailableView {
                    Label(.noTasks, systemImage: "checklist")
                } description: {
                    Text(.addATaskToGetStarted)
                }
            } else {
                ScrollViewReader { proxy in
                    List {
                        ForEach(self.filteredTasks) { task in
                            taskRow(task: task)
                        }
                        .onDelete(perform: removeRow)
                        .onMove(perform: move)
                        .onTapGesture {}  // work around to scroll list with onLongPressGesture
                    }
                    .environment(\.editMode, self.editing ? .constant(.active) : .constant(.inactive))
                    // Keep the added task visible above the add task sheet
                    .safeAreaInset(edge: .bottom, spacing: 0) {
                        Color.clear.frame(height: self.showingAddTaskModal ? 88 : 0)
                    }
                    .onChange(of: self.filteredTasks.map(\.id)) { _, ids in
                        guard let id = self.scrollTargetTaskID, ids.contains(id) else { return }
                        self.scrollTargetTaskID = nil
                        DispatchQueue.main.async {
                            withAnimation {
                                proxy.scrollTo(id)
                            }
                        }
                    }
                }
            }
            VStack {
                Spacer()
                HStack {
                    Spacer()
                    FabButton {
                        self.showingAddTaskModal = true
                    }
                }.padding(10)
            }.padding(10)

            BottomTextFieldSheetModal(isShown: self.$showingAddTaskModal, text: self.$newTaskTitle) {
                let tag: Tag? =
                    if self.taskListType == .tag {
                        self.appSettings.tags.first { $0.name == navigationBarTitle }
                    } else if self.taskListType == .today {
                        self.appSettings.tags.first { $0.kind == "today" }
                    } else {
                        nil
                    }

                let task = Task.create(
                    title: self.$newTaskTitle.wrappedValue,
                    projectId: self.project?.id ?? "",
                    tagId: tag?.id ?? "",
                    tasks: self.tasks)
                self.scrollTargetTaskID = task.id
            }
            .onChange(of: self.showingAddTaskModal) { _, isShown in
                if !isShown {
                    self.scrollTargetTaskID = nil
                }
            }

            let movingTaskProjectId = self.movingTask?.projectId ?? ""
            BottomSheetModal(isShown: self.$showingProjectMoveModal) {
                ProjectSelectView(projectId: movingTaskProjectId) { project in
                    self.movingTask.map { task in
                        task.projectId = project?.id ?? ""
                        task.save()
                    }
                    self.showingProjectMoveModal = false
                }
            }
        }
        .navigationTitle(self.navigationBarTitle)
        .navigationSubtitleForiOS26(self.taskListType.subtitle())
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                HStack {
                    searchButton
                    if let project = self.project {
                        projectButton(for: project)
                    }
                }
            }
        }
        .onAppear {
            let user = User(id: Auth.auth().currentUser?.uid ?? "NotFound")
            let tasksCollection = user.collection(path: .tasks)
            let query: Query =
                switch self.taskListType {
                case .tag, .today:
                    tasksCollection
                case .inbox, .project:
                    tasksCollection.whereField("projectId", isEqualTo: project?.documentReference.documentID ?? "")
                }
            query
                .order(by: "displayOrder")
                .addSnapshotListener { querySnapshot, _ in
                    guard let documents = querySnapshot?.documents else { return }

                    self.tasks = documents.map { queryDocumentSnapshot -> Task? in
                        return try? Task(snapshot: queryDocumentSnapshot)
                    }.compactMap { $0 }
                    self.isLoadingTasks = false
                }
        }
        .sheet(isPresented: isEditing) {
            if let id = self.editingTaskID, let task = self.tasks.first(where: { $0.id == id }) {
                TaskEditView(task: task)
            } else {
                ProgressView()
            }
        }
    }

    func removeRow(offsets: IndexSet) {
        for i in offsets {
            Task.destroy(task: self.filteredTasks[i])
        }
    }

    func move(from source: IndexSet, to destination: Int) {
        Task.reorder(tasks: self.filteredTasks.map { $0 }, source: source, destination: destination)
        // Apply the new order locally so the list does not wait for the snapshot listener
        self.tasks.sort { $0.displayOrder < $1.displayOrder }

        withAnimation {
            self.editing = false
        }
    }

    private var searchButton: some View {
        Button(action: {
            self.modalState.showingSearchModal = true
        }) {
            Image(systemName: "magnifyingglass")
                .frame(width: 40, height: 40)
                .imageScale(.large)
                .clipShape(Circle())
        }
        .accessibilityLabel(Text(.search))
        .sheet(
            isPresented: self.$modalState.showingSearchModal,
            onDismiss: {
                self.modalState.showingSearchModal = false
            }
        ) {
            SearchView(filteringTagName: self.$filteringTagName, filteringTitle: self.$filteringTitle)
                .environmentObject(AppSettings())
        }
    }

    private func projectButton(for project: Project) -> some View {
        Button(action: {
            self.showingProjectActionSheet = true
        }) {
            Image(systemName: "ellipsis")
                .frame(width: 40, height: 40)
                .imageScale(.large)
                .clipShape(Circle())
        }
        .accessibilityLabel(Text(.more))
        .sheet(isPresented: self.$showingProjectEditModal) {
            ProjectEditView(project: project)
                .onDisappear {
                    self.navigationBarTitle = self.project?.title ?? self.navigationBarTitle
                }
        }.confirmationDialog(
            self.project?.title ?? "Task",
            isPresented: self.$showingProjectActionSheet,
            titleVisibility: .visible
        ) {
            Button(.edit) {
                self.showingProjectEditModal = true
            }
            Button(.complete) {
                self.showingCompleteConfirmation = true
            }
            Button(.delete, role: .destructive) {
                self.presentation.wrappedValue.dismiss()
                Project.destroy(project: project)
            }
        }
        .confirmationDialog(
            .confirmCompletion,
            isPresented: self.$showingCompleteConfirmation,
            titleVisibility: .visible
        ) {
            Button(.complete, role: .destructive) {
                self.presentation.wrappedValue.dismiss()
                project.toggleDone()
            }
            Button(.cancel) {
                // Do nothing
            }
        } message: {
            Text(.completeAllTasksAndTheProjectIncludedInThisProject)
        }
    }
}

extension TaskList {
    func taskRow(task: Task) -> some View {
        TaskRow(task: task)
            .contentShape(Rectangle())  // can tap Spacer
            .onTapGesture {
                self.editingTaskID = task.id
            }
            .contextMenu {
                Button(action: {
                    withAnimation {
                        // XXX: editing with filtered view
                        self.editing = self.filteringTagName.isEmpty
                    }
                }) {
                    Text(.reorder)
                    Image(systemName: "arrow.up.arrow.down")
                }
                Button(action: {
                    self.movingTask = task
                    self.showingProjectMoveModal = true
                }) {
                    Text(.move)
                    Image(systemName: "arrow.turn.up.right")
                }
                Button(action: {
                    UIPasteboard.general.string = task.title
                }) {
                    Text(.copyTitle)
                    Image(systemName: "doc.on.doc")
                }
                Button(
                    role: .destructive,
                    action: {
                        Task.destroy(task: task)
                    }
                ) {
                    Text(.delete)
                    Image(systemName: "trash")
                }
            }
    }
}

extension View {
    @ViewBuilder
    fileprivate func navigationSubtitleForiOS26(_ subtitle: String?) -> some View {
        if let subtitle = subtitle, #available(iOS 26.0, *) {
            self.navigationSubtitle(subtitle)
        } else {
            self
        }
    }
}

struct TaskList_Previews: PreviewProvider {
    static var previews: some View {
        NavigationStack {
            TaskList(taskListType: .project)
                .environmentObject(AppSettings())
        }
    }
}
