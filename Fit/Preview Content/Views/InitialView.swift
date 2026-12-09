import SwiftUI

struct InitialSetupView: View {
    
    // 1. AppStorage: Persistent Data Storage
    @AppStorage("startDateString") var storedStartDateString: String = ""
    @AppStorage("endDateString") var storedEndDateString: String = ""
    @AppStorage("startWeight") var storedStartWeight: Double = 100.0
    @AppStorage("endWeight") var storedEndWeight: Double = 75.0
    @AppStorage("selectedOption") var storedOption: String = ""
    
    // 2. Control Variables
    @State private var currentStep: Int = 1 // Steps 1 to 5
    @State private var tempStartDate: Date = Date()
    @State private var tempEndDate: Date = Date()
    @State private var selectedOptionUI: String = ""
    
    // Yükleme durumu kaldırıldı: @State private var showLoadingScreen: Bool = false
    
    let isInitialSetup: Bool
    @Environment(\.dismiss) var dismiss
    
    // Weight Constants
    let minWeight = 30.0
    let maxWeight = 280.0
    let weightStep = 0.5
    
    var weightOptions: [Double] {
        stride(from: minWeight, through: maxWeight, by: weightStep).map { $0 }
    }
    
    // MARK: - Computed Property (Title Text)
    var navigationTitleText: String {
        switch currentStep {
        case 1: return "Starting Weight"
        case 2: return "Target Weight"
        case 3: return "Start Date"
        case 4: return "Target Date"
        case 5: return "Plan Selection"
        default: return "Settings"
        }
    }
    
    // Engelleme kontrolü
    var isNextButtonDisabled: Bool {
        // 2. adımda hedef kilo başlangıçtan düşük olmalı; 5. adımda bir plan seçilmeli
        (currentStep == 2 && storedEndWeight >= storedStartWeight) ||
        (currentStep == 5 && selectedOptionUI.isEmpty)
    }
    
    // MARK: - Date Constraint Helper
    // Başlangıç tarihinden en az 4 gün sonrası
    var minimumTargetDate: Date {
        Calendar.current.date(byAdding: .day, value: 4, to: tempStartDate) ?? tempStartDate
    }
    
    var body: some View {
        NavigationView {
            // ZStack ve showLoadingScreen kontrolü kaldırıldı
            VStack {
                // Step Indicator
                VStack(spacing: 6) {
                    Text("Step \(currentStep) / 5")
                        .font(.caption)
                        .foregroundColor(.gray)
                    ProgressView(value: Double(currentStep), total: 5)
                }
                .padding(.top, 8)
                
                // --- CONDITIONAL CONTENT ---
                if currentStep <= 4 {
                    // Use Form for steps 1-4
                    Form {
                        if currentStep == 1 {
                            weightPicker(selection: $storedStartWeight)
                        } else if currentStep == 2 {
                            weightPicker(selection: $storedEndWeight)
                            if storedEndWeight >= storedStartWeight {
                                Text("Target weight must be lower than your starting weight (\(storedStartWeight, specifier: "%.1f") kg).")
                                    .font(.footnote)
                                    .foregroundColor(.red)
                            }
                        } else if currentStep == 3 {
                            // Step 3: Start Date (No constraint needed here)
                            datePicker(title: "Start Date", selection: $tempStartDate)
                        } else if currentStep == 4 {
                            // Step 4: Target Date (Uses constrained date picker)
                            targetDatePicker(selection: $tempEndDate)
                        }
                    }
                    .navigationTitle(navigationTitleText)
                } else if currentStep == 5 {
                    // Use direct content for step 5 (Plan Selection)
                    optionSelectionSection
                        .navigationTitle(navigationTitleText)
                }
                
                // PROGRESS / SAVE BUTTON
                nextButton
                
            }
            .padding(.horizontal)
            .toolbar {
                // BACK BUTTON (Visible from step 2 onwards)
                ToolbarItem(placement: .navigationBarLeading) {
                    if currentStep > 1 {
                        Button("Back") {
                            currentStep -= 1
                        }
                    }
                }
                
            }
            .onAppear {
                loadInitialValues()
            }
        }
    }
    
    // MARK: - Step 5: Option Selection
    var optionSelectionSection: some View {
        ScrollView {
            VStack(alignment: .center, spacing: 25) {
                Text("Plan Selection")
                    .font(.title3).bold()
                    .padding(.bottom, 5)
                
                Text("Please select your preferred plan:")
                    .font(.subheadline)
                    .foregroundColor(.gray)

                VStack(spacing: 15) {
                    optionButton(label: "Balanced Plan", detail: "Steady, even loss every day (straight line).", value: "balanced");
                    optionButton(label: "Fast Start", detail: "More weight early on, a little less later.", value: "fast");
                    optionButton(label: "Super Fast (Not Recommended)", detail: "Most of the loss comes in the first weeks.", value: "super")
                }
            }
            .padding()
        }
    }

    // Option Button Helper Function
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
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(selectedOptionUI == value ? Color.accentColor : Color.gray.opacity(0.3), lineWidth: 2)
            )
        }
    }
    
    // MARK: - Custom View Helpers
    
    // Weight Picker Component
    func weightPicker(selection: Binding<Double>) -> some View {
        Section {
            VStack(spacing: 20) {
                Text("\(selection.wrappedValue, specifier: "%.1f") kg")
                    .font(.largeTitle)
                    .bold()
                    .foregroundColor(.accentColor)
                
                Picker("Select Weight", selection: selection) {
                    ForEach(weightOptions, id: \.self) { weight in
                        Text("\(weight, specifier: "%.1f") kg").tag(weight)
                    }
                }
                .pickerStyle(.wheel)
                .frame(maxWidth: .infinity, alignment: .center)
            }
            .frame(maxWidth: .infinity, alignment: .center)
        }
    }
    
    // Date Picker Component (Step 3: Start Date - Standard)
    func datePicker(title: String, selection: Binding<Date>) -> some View {
        Section {
            VStack(alignment: .center, spacing: 15) {
                Text("Selected Date:")
                    .foregroundColor(.gray)

                Text(selection.wrappedValue, style: .date)
                    .font(.title2)
                    .bold()
                    .foregroundColor(.primary)

                DatePicker(title, selection: selection, displayedComponents: .date)
                    .datePickerStyle(.graphical)
                    .labelsHidden()
                    .frame(maxWidth: 300)
            }
            .frame(maxWidth: .infinity, alignment: .center)
        }
    }
    
    // Kısıtlı Tarih Seçici (Step 4: Target Date) — başlangıçtan en az 4 gün sonrası
    func targetDatePicker(selection: Binding<Date>) -> some View {
        Section {
            VStack(alignment: .center, spacing: 15) {
                Text("Selected Date:")
                    .foregroundColor(.gray)

                Text(selection.wrappedValue, style: .date)
                    .font(.title2)
                    .bold()
                    .foregroundColor(.primary)

                DatePicker("Target Date", selection: selection, in: minimumTargetDate..., displayedComponents: .date)
                    .datePickerStyle(.graphical)
                    .labelsHidden()
                    .frame(maxWidth: 300)

                Text("Target date must be at least 4 days after the start date.")
                    .font(.caption)
                    .foregroundColor(.gray)
            }
            .frame(maxWidth: .infinity, alignment: .center)
        }
    }

    // MARK: - Navigation Button
    var nextButton: some View {
        Button(action: {
            // Adım 3'ten 4'e veya 4'ten 5'e geçerken kısıtlamayı kontrol et
            if currentStep >= 3 && currentStep < 5 {
                // Hedef tarihi (tempEndDate) minimum hedeften (minimumTargetDate) önceyse, onu minimum hedefe ayarla.
                if tempEndDate < minimumTargetDate {
                    tempEndDate = minimumTargetDate
                }
            }
            
            if currentStep < 5 {
                currentStep += 1
            } else if currentStep == 5 {
                saveSettingsAndDismiss() // Doğrudan kaydet ve kapat
            }
        }) {
            Text(currentStep < 5 ? "Next" : "Save and Finish")
                .font(.headline)
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding()
                .background(Color.accentColor)
                .cornerRadius(10)
        }
        .disabled(isNextButtonDisabled)
        .opacity(isNextButtonDisabled ? 0.5 : 1)
        .padding(.bottom)
    }

    // MARK: - Helper Methods
    
    func saveSettingsAndDismiss() {
        // 1. Save data to AppStorage
        let formatter = ISO8601DateFormatter()
        storedStartDateString = formatter.string(from: tempStartDate)
        storedEndDateString = formatter.string(from: tempEndDate)
        storedOption = selectedOptionUI
        
        // 2. Yükleme ekranı mantığı kaldırıldı. Doğrudan kapatılıyor.
        dismiss()
    }
    
    func loadInitialValues() {
        let formatter = ISO8601DateFormatter()
        
        // Load Start Date
        if let startDate = formatter.date(from: storedStartDateString) {
            tempStartDate = startDate
        }
        
        // Load End Date
        if let endDate = formatter.date(from: storedEndDateString) {
            tempEndDate = endDate
        }
        
        // If stored dates are invalid or empty, ensure tempEndDate is not before the minimum allowed date (Start Date + 4 days)
        if tempEndDate < minimumTargetDate {
            tempEndDate = minimumTargetDate
        }

        selectedOptionUI = storedOption
    }
}
