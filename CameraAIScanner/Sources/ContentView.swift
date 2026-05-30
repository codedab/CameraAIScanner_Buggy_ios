import SwiftUI

struct ContentView: View {
    @StateObject private var cameraViewModel = CameraViewModel()

    var body: some View {
        TabView {
            CameraView()
                .environmentObject(cameraViewModel)
                .tabItem {
                    Label("Scanner", systemImage: "camera.viewfinder")
                }

            ResultsView()
                .environmentObject(cameraViewModel)
                .tabItem {
                    Label("Results", systemImage: "doc.text.magnifyingglass")
                }
        }
        .accentColor(.blue)
    }
}

struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
    }
}
