import SwiftUI

@main
struct FitApp: App {
    // AppStorage değişkenleri
    @AppStorage("startDateString") var storedStartDateString: String = ""
    @AppStorage("endDateString") var storedEndDateString: String = ""
    @AppStorage("startWeight") var storedStartWeight: Double = 100.0
    @AppStorage("endWeight") var storedEndWeight: Double = 75.0
    @AppStorage("selectedOption") var storedOption: String = ""
    
    var body: some Scene {
        WindowGroup {
            if isDataIncomplete {
                WelcomeView()
            } else {
                ContentView()
            }
        }
    }
    
    // Eksik veri kontrolü
    var isDataIncomplete: Bool {
        storedStartDateString.isEmpty ||
        storedEndDateString.isEmpty ||
        storedOption.isEmpty ||
        storedStartWeight == 0 ||
        storedEndWeight == 0
    }
}
