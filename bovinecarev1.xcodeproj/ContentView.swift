import SwiftUI
import SwiftData

struct ContentView: View {
    @StateObject private var auth = AuthViewModel()

    var body: some View {
        Group {
            if auth.isAuthenticated {
                TaskListView()
            } else {
                LoginView()
            }
        }
        .environmentObject(auth)
    }
}

#Preview {
    do {
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try ModelContainer(for: TaskDefinition.self, configurations: config)
        let context = container.mainContext
        return ContentView().environment(\.modelContext, context)
    } catch {
        return Text("Preview unavailable: \(error.localizedDescription)")
    }
}
