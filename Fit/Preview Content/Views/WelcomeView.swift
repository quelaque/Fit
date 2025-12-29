import SwiftUI

struct WelcomeView: View {
    
    @State private var showingSetup = false
    
    var body: some View {
        VStack(spacing: 30) {
            
            Spacer()
            
            Image(systemName: "figure.walk")
                .resizable()
                .scaledToFit()
                .frame(width: 100, height: 100)
                .foregroundColor(.accentColor)
            
            Text("Welcome to Mfit")
                .font(.largeTitle).bold()
                .multilineTextAlignment(.center)
            
            Text("We need to complete a quick setup to set your personal goals and start tracking.")
                .font(.title3)
                .multilineTextAlignment(.center)
            
            Spacer()
            
            Button("Let's Get Started") {
                showingSetup = true
            }
            .font(.headline)
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding()
            .background(Color.accentColor)
            .cornerRadius(10)
            
        }
        .padding(30)
        // Present the setup wizard modally
        .fullScreenCover(isPresented: $showingSetup) {
            InitialSetupView(
                isInitialSetup: true
            )
        }
    }
}
