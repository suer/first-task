import SwiftUI

struct TaskDetailView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var appSettings: AppSettings
    @ObservedObject var task: Task

    var body: some View {
        let tags = self.task.allTags(tags: self.appSettings.tags)
        NavigationStack {
            Form {
                Text(self.task.title)
                    .textSelection(.enabled)
                if !self.task.memo.isEmpty {
                    Section(header: Text(.memo)) {
                        Text(self.task.memo)
                            .textSelection(.enabled)
                    }
                }
                if self.task.useStartDate {
                    Section(header: Text(.startDate)) {
                        Text(self.task.wrappedStartDate, style: .date)
                    }
                }
                if self.task.useDueDate {
                    Section(header: Text(.dueDate)) {
                        Text(self.task.wrappedDueDate, style: .date)
                    }
                }
                if !tags.isEmpty {
                    Section(header: Text(.tags)) {
                        HStack {
                            ForEach(tags) { tag in
                                TagBubble(tag: tag)
                            }
                        }
                    }
                }
            }
            .navigationTitle(.taskDetails)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    closeButton
                }
            }
        }
    }

    private var closeButton: some View {
        Button(action: {
            self.dismiss()
        }) {
            Image(systemName: "xmark")
                .frame(width: 40, height: 40)
                .imageScale(.large)
                .foregroundColor(.secondary)
                .clipShape(Circle())
        }
        .accessibilityLabel(Text(.close))
    }
}

struct TaskDetailView_Previews: PreviewProvider {
    static var previews: some View {
        TaskDetailView(task: Task.make(title: "ミルクを買う", memo: "低脂肪のもの"))
            .environmentObject(AppSettings())
    }
}
