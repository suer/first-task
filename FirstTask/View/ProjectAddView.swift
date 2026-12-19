import SwiftUI

struct ProjectAddView: View {
    @Environment(\.presentationMode) var presentationMode
    @State var project: Project = Project()

    var body: some View {
        NavigationStack {
            ProjectFormView(project: project)
                .navigationTitle(.newProject)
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
            _ = Project.create(project)
            self.presentationMode.wrappedValue.dismiss()
        }) {
            Text(.save)
        }
    }

    private var cancelButton: some View {
        Button(action: {
            Project.destroy(project: project)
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

struct ProjectAddView_Previews: PreviewProvider {
    static var previews: some View {
        ProjectAddView(project: Project())
    }
}
