import SwiftUI

struct SettingsView: View {
    // MARK: - 1. Persistent Data Storage (MUST match InitialSetupView)
    @AppStorage("startDateString") var storedStartDateString: String = ""
    @AppStorage("endDateString") var storedEndDateString: String = ""
    @AppStorage("startWeight") var storedStartWeight: Double = 100.0
    @AppStorage("endWeight") var storedEndWeight: Double = 75.0
    @AppStorage("selectedOption") var storedOption: String = ""
    
    // MARK: - 2. Control Variables for UI
    // These hold the temporary changes until the user hits save
    @State private var tempStartDate: Date = Date()
    @State private var tempEndDate: Date = Date()
    @State private var tempStartWeight: Double = 100.0
    @State private var tempEndWeight: Double = 75.0
    @State private var selectedOptionUI: String = ""
    
    @Environment(\.dismiss) var dismiss
    
    // Weight Constants (MUST match InitialSetupView)
    let minWeight = 30.0
    let maxWeight = 280.0
    let weightStep = 0.5
    
    var weightOptions: [Double] {
        stride(from: minWeight, through: maxWeight, by: weightStep).map { $0 }
    }
    
    // MARK: - Date Constraint Helper
    // Target date must be at least 4 days after the start date
    var minimumTargetDate: Date {
        Calendar.current.date(byAdding: .day, value: 4, to: tempStartDate) ?? tempStartDate
    }
    
    // Validation check for the Save button
    var isTargetWeightInvalid: Bool {
        tempEndWeight >= tempStartWeight
    }

    var isSaveButtonDisabled: Bool {
        // Prevent saving without a plan option or with a target weight that isn't below the start weight
        selectedOptionUI.isEmpty || isTargetWeightInvalid
    }
    
    // MARK: - Main Body
    var body: some View {
        Group {
            Form {
                // --- Section 1: Weight Goals ---
                Section(header: Text("Weight Goals")) {
                    // Starting Weight
                    Picker("Starting Weight", selection: $tempStartWeight) {
                        ForEach(weightOptions, id: \.self) { weight in
                            Text("\(weight, specifier: "%.1f") kg").tag(weight)
                        }
                    }
                    .pickerStyle(.menu)
                    
                    // Target Weight
                    Picker("Target Weight", selection: $tempEndWeight) {
                        ForEach(weightOptions, id: \.self) { weight in
                            Text("\(weight, specifier: "%.1f") kg").tag(weight)
                        }
                    }
                    .pickerStyle(.menu)

                    if isTargetWeightInvalid {
                        Text("Target weight must be lower than your starting weight.")
                            .font(.footnote)
                            .foregroundColor(.red)
                    }
                }
                
                // --- Section 2: Date Goals ---
                Section(header: Text("Timeline")) {
                    // Start Date
                    DatePicker("Start Date", selection: $tempStartDate, displayedComponents: .date)
                        .onChange(of: tempStartDate) { _, _ in
                            if tempEndDate < minimumTargetDate { tempEndDate = minimumTargetDate }
                        }
                    
                    // Target Date (Constrained by Start Date + 4 days)
                    VStack(alignment: .leading) {
                        DatePicker("Target Date", selection: $tempEndDate, in: minimumTargetDate..., displayedComponents: .date)

                        Text("Target date must be at least 4 days after the start date.")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                
                // --- Section 3: Plan Selection ---
                Section(header: Text("Plan Selection")) {
                    VStack(spacing: 12) {
                        optionButton(label: "Balanced Plan", detail: "Steady, even loss every day (straight line).", value: "balanced")
                        optionButton(label: "Fast Start", detail: "More weight early on, a little less later.", value: "fast")
                        optionButton(label: "Super Fast (Not Recommended)", detail: "Most of the loss comes in the first weeks.", value: "super")
                    }
                    .padding(.vertical, 6)
                }
            }
            .navigationTitle("Edit Goals")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Save Changes") {
                        saveSettingsAndDismiss()
                    }
                    .disabled(isSaveButtonDisabled)
                }
            }
            .onAppear {
                loadInitialValues()
            }
        }
    }
    
    // MARK: - Option Selection Helper
    func optionButton(label: String, detail: String, value: String) -> some View {
        Button(action: {
            selectedOptionUI = value
        }) {
            VStack(alignment: .leading) {
                Text(label)
                    .font(.headline)
                    .foregroundColor(selectedOptionUI == value ? .white : .primary)
                Text(detail)
                    .font(.caption)
                    .foregroundColor(selectedOptionUI == value ? .white.opacity(0.8) : .gray)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding()
            .background(selectedOptionUI == value ? Color.accentColor : Color.gray.opacity(0.15))
            .cornerRadius(12)
        }
        // Without a plain style, every button in a single Form row fires on any tap
        .buttonStyle(.plain)
    }
    
    // MARK: - Helper Methods
    
    func saveSettingsAndDismiss() {
        let formatter = ISO8601DateFormatter()
        
        // 1. Enforce minimum target date before saving
        if tempEndDate < minimumTargetDate {
            tempEndDate = minimumTargetDate
        }
        
        // 2. Save UI states back to AppStorage
        storedStartWeight = tempStartWeight
        storedEndWeight = tempEndWeight
        storedStartDateString = formatter.string(from: tempStartDate)
        storedEndDateString = formatter.string(from: tempEndDate)
        storedOption = selectedOptionUI
        
        // 3. Close the view
        dismiss()
    }
    
    func loadInitialValues() {
        let formatter = ISO8601DateFormatter()
        
        // Load weights
        tempStartWeight = storedStartWeight
        tempEndWeight = storedEndWeight
        
        // Load Start Date
        if let startDate = formatter.date(from: storedStartDateString) {
            tempStartDate = startDate
        } else {
            // Default if storage is empty
            tempStartDate = Date()
        }
        
        // Load End Date
        if let endDate = formatter.date(from: storedEndDateString) {
            tempEndDate = endDate
        } else {
            // Default if storage is empty
            tempEndDate = minimumTargetDate // Ensure initial load respects constraint
        }
        
        // Ensure the loaded target date is valid
        if tempEndDate < minimumTargetDate {
            tempEndDate = minimumTargetDate
        }
        
        // Load Option
        selectedOptionUI = storedOption
    }
}

// Example Preview (only for context, remove for actual use if placed in the main app)
// struct SettingsView_Previews: PreviewProvider {
//     static var previews: some View {
//         SettingsView()
//     }
// }
