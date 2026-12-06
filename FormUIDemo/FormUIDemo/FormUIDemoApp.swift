import FormUI

@main
struct FormUIDemoApp: App {
    init() {
        registerDemoFormUIViews()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}
