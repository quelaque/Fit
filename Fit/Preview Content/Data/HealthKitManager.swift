import Foundation
import HealthKit

struct WeightSample: Identifiable {
    let id = UUID()
    let weight: Double // Kilogram (kg)
    let date: Date
}

class HealthKitManager: ObservableObject {
    private let healthStore = HKHealthStore()
    
    @Published var weightHistory: [WeightSample] = []
    @Published var isAuthorized = false
    
    // MARK: - Yetki İsteme
    func requestAuthorization(completion: @escaping (Bool) -> Void) {
        guard HKHealthStore.isHealthDataAvailable(),
              let bodyMassType = HKObjectType.quantityType(forIdentifier: .bodyMass) else {
            completion(false)
            return
        }

        let readTypes: Set = [bodyMassType]
        
        healthStore.requestAuthorization(toShare: [], read: readTypes) { success, error in
            if let error = error {
                print("HealthKit Authorization Error: \(error.localizedDescription)")
            }
            DispatchQueue.main.async {
                self.isAuthorized = success
                completion(success)
            }
        }
    }
    
    // MARK: - Kilo Verilerini Çekme
    func fetchWeightData(startDate: Date, endDate: Date) {
        guard let bodyMassType = HKObjectType.quantityType(forIdentifier: .bodyMass) else { return }
        
        let predicate = HKQuery.predicateForSamples(withStart: startDate, end: endDate, options: .strictStartDate)
        
        let query = HKSampleQuery(
            sampleType: bodyMassType,
            predicate: predicate,
            limit: 1000,
            sortDescriptors: [NSSortDescriptor(key: HKSampleSortIdentifierEndDate, ascending: true)]
        ) { _, samples, error in
            guard let samples = samples as? [HKQuantitySample], error == nil else {
                print("HealthKit Query Error: \(error?.localizedDescription ?? "Bilinmeyen hata")")
                return
            }
            
            DispatchQueue.main.async {
                self.weightHistory = samples.map {
                    WeightSample(
                        weight: $0.quantity.doubleValue(for: .gramUnit(with: .kilo)),
                        date: $0.endDate
                    )
                }
            }
        }
        
        healthStore.execute(query)
    }
}
