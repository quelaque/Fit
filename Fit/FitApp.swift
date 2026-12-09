import SwiftUI

@main
struct FitApp: App {
    // AppStorage variables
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
    
    // Checks for missing setup data
    var isDataIncomplete: Bool {
        storedStartDateString.isEmpty ||
        storedEndDateString.isEmpty ||
        storedOption.isEmpty ||
        storedStartWeight == 0 ||
        storedEndWeight == 0
    }
}
