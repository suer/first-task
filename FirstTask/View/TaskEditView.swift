import SwiftUI

struct TaskEditView: View {
    @Environment(\.presentationMode) var presentationMode
    @EnvironmentObject var appSettings: AppSettings
    @ObservedObject var task: Task
    @State private var original: Task.EditableContent
    @State private var showingCloseConfirmation = false
    private let isReadOnly: Bool

    init(task: Task, isReadOnly: Bool = false) {
        self.task = task
        self.isReadOnly = isReadOnly
        _original = State(initialValue: task.editableContent)
    }

    var body: some View {
        NavigationStack {
            Group {
                if self.isReadOnly {
                    self.readOnlyForm
                } else {
                    self.editableForm
                }
            }
            .navigationTitle(self.isReadOnly ? .taskDetails : .editTask)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    self.closeButton
                }
                if !self.isReadOnly {
                    ToolbarItem(placement: .navigationBarTrailing) {
                        Button(action: {
                            self.presentationMode.wrappedValue.dismiss()
                        }) {
                            Image(systemName: "checkmark")
                                .frame(width: 40, height: 40)
                                .imageScale(.large)
                                .clipShape(Circle())
                        }
                        .buttonStyle(.borderedProminent)
                        .accessibilityLabel(Text(.save))
                    }
                }
            }
        }.onDisappear {
            if !self.isReadOnly && task.editableContent != original {
                task.save()
            }
        }
    }

    private var editableForm: some View {
        Form {
            TextField(String(localized: .inputTitle), text: $task.title)
            Section(header: Text(.memo)) {
                TextField(.memo, text: $task.memo, axis: .vertical)
                    .lineLimit(1...5)
            }
            Section(header: Text(.startDate)) {
                Toggle(.setStartDate, isOn: $task.useStartDate)
                if $task.useStartDate.wrappedValue {
                    DatePicker("", selection: $task.wrappedStartDate, displayedComponents: .date)
                        .accessibilityLabel(Text(.startDate))
                }
            }
            Section(header: Text(.dueDate)) {
                Toggle(.setDueDate, isOn: $task.useDueDate)
                if $task.useDueDate.wrappedValue {
                    DatePicker("", selection: $task.wrappedDueDate, displayedComponents: .date)
                        .accessibilityLabel(Text(.dueDate))
                }
            }

            Section(header: Text(.tags)) {
                List {
                    NavigationLink(destination: TagList(task: self.task)) {
                        Group {
                            if task.allTags(tags: appSettings.tags).count > 0 {
                                self.tagBubbles
                                Spacer()
                            } else {
                                Text(.tags)
                            }
                        }
                    }
                }
            }
        }
    }

    private var readOnlyForm: some View {
        Form {
            Text(task.title)
                .textSelection(.enabled)
            if !task.memo.isEmpty {
                Section(header: Text(.memo)) {
                    Text(TaskRow.linkedMemo(task.memo))
                        .textSelection(.enabled)
                }
            }
            if task.useStartDate {
                Section(header: Text(.startDate)) {
                    Text(task.wrappedStartDate.formatted(date: .long, time: .omitted))
                }
            }
            if task.useDueDate {
                Section(header: Text(.dueDate)) {
                    Text(task.wrappedDueDate.formatted(date: .long, time: .omitted))
                }
            }
            if task.allTags(tags: appSettings.tags).count > 0 {
                Section(header: Text(.tags)) {
                    HStack {
                        self.tagBubbles
                    }
                }
            }
        }
    }

    private var tagBubbles: some View {
        ForEach(task.allTags(tags: appSettings.tags)) { tag in
            TagBubble(tag: tag)
        }
    }

    private var closeButton: some View {
        Button(action: {
            if self.isReadOnly || self.task.editableContent == self.original {
                self.presentationMode.wrappedValue.dismiss()
            } else {
                self.showingCloseConfirmation = true
            }
        }) {
            Image(systemName: "xmark")
                .frame(width: 40, height: 40)
                .imageScale(.large)
                .foregroundColor(.secondary)
                .clipShape(Circle())
        }
        .accessibilityLabel(Text(.close))
        .confirmationDialog(
            "",
            isPresented: self.$showingCloseConfirmation,
            titleVisibility: .hidden
        ) {
            Button(.saveChanges) {
                self.presentationMode.wrappedValue.dismiss()
            }
            Button(.discardChanges, role: .destructive) {
                self.discardChanges()
                self.presentationMode.wrappedValue.dismiss()
            }
        }
    }

    private func discardChanges() {
        task.title = original.title
        task.memo = original.memo
        task.startDate = original.startDate
        task.dueDate = original.dueDate
    }
}

struct TaskEditView_Previews: PreviewProvider {
    static var previews: some View {
        let task = Task.make(title: "ミルクを買う")
        task.memo = "住まいは田舎がいい、森と日溜まりでひと寝入り、飛ぶ鳥、稲と日照り、まだ独りもいいが、家内はいます"
        return TaskEditView(task: task)
    }
}
