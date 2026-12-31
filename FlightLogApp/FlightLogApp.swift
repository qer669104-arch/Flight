import SwiftUI
import SwiftData

@main
struct FlightLogApp: App {
    let container: ModelContainer

    init() {
        do {
            container = try ModelContainer(for: FlightRecord.self)
        } catch {
            fatalError("无法初始化 SwiftData 容器: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            RootMapSheetView()
                .preferredColorScheme(.dark)
        }
        .modelContainer(container)
    }
}
