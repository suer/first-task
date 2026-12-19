import FirebaseAuth
import FirebaseFirestore
import GoogleSignIn

class SessionState: ObservableObject {
    @Published var isSignedIn: Bool
    @Published var photoURL: String
    private var handle: AuthStateDidChangeListenerHandle?

    init() {
        let auth = Auth.safeAuth()
        self.isSignedIn = auth?.currentUser != nil
        self.photoURL = auth?.currentUser?.photoURL?.absoluteString ?? ""

        guard let auth = auth else { return }

        handle = auth.addStateDidChangeListener { (_, user) in
            if user != nil {
                print("Sign-in")
                if let user = user {
                    let u = User(id: user.uid)
                    u.email = user.email ?? ""
                    u.photoURL = user.photoURL?.absoluteString ?? ""
                    do {
                        try u.documentReference.setData(from: u, merge: true)
                    } catch {
                        print("Error saving user: \(error)")
                    }
                    self.photoURL = user.photoURL?.absoluteString ?? ""
                }
                _Concurrency.Task {
                    await ImportPendingTasks.call()
                }
                self.isSignedIn = true
            } else {
                print("Sign-out")
                self.isSignedIn = false
                self.photoURL = ""
            }
        }
    }

    var email: String {
        guard let user = Auth.auth().currentUser else {
            return ""
        }

        return user.email ?? ""
    }

    func signOut() throws {
        try Auth.auth().signOut()
        GIDSignIn.sharedInstance.signOut()
    }

    deinit {
        if let handle = handle {
            Auth.auth().removeStateDidChangeListener(handle)
        }
    }
}
