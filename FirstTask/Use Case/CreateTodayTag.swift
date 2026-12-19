import FirebaseAuth

class CreateTodayTag {
    func call() {
        guard let userId = Auth.safeAuth()?.currentUser?.uid else { return }

        User(id: userId)
            .collection(path: .tags)
            .whereField("kind", isEqualTo: "today")
            .getDocuments(completion: { snapshot, err in
                if err == nil, let snapshot = snapshot, snapshot.isEmpty {
                    _ = Tag.create(name: "Today", kind: "today")
                }
            })
    }
}
