import SwiftUI

struct ProjectEditView: View {
    @Environment(\.presentationMode) var presentationMode
    @ObservedObject var project: Project = Project()

    var body: some View {
        NavigationStack {
            ProjectFormView(project: project)
                .navigationTitle(.editProject)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .navigationBarLeading) {
                        cancelButton
                    }
                    ToolbarItem(placement: .navigationBarTrailing) {
                        saveButton
                    }
                }
        }
    }

    private var saveButton: some View {
        Button(action: {
            self.project.save()
            self.presentationMode.wrappedValue.dismiss()
        }) {
            Text(.save)
        }
    }

    private var cancelButton: some View {
        Button(action: {
            self.presentationMode.wrappedValue.dismiss()
        }) {
            Image(systemName: "xmark")
                .frame(width: 40, height: 40)
                .imageScale(.large)
                .foregroundColor(.secondary)
                .clipShape(Circle())
        }
        .accessibilityLabel(Text(.cancel))
    }
}

struct ProjectEditView_Previews: PreviewProvider {
    static var previews: some View {
        ProjectEditView()
    }
}
