import Foundation
import HealthKit
import Combine
import SwiftUI

class HealthKitManager: ObservableObject {
    private let healthStore = HKHealthStore()
    
    @Published var hourlyStepCounts: [Int: Int] = [:] // 時間別歩数データ（0-23時）
    @Published var isAuthorized = false
    @Published var lastUpdateTime = Date()
    @Published var totalStepsToday = 0
    
    // 更新タイマー
    private var updateTimer: Timer?
    
    init() {
        requestAuthorization()
    }
    
    // HealthKitの認証を要求
    func requestAuthorization() {
        guard HKHealthStore.isHealthDataAvailable() else {
            print("HealthKit is not available on this device")
            return
        }
        
        let stepCountType = HKQuantityType.quantityType(forIdentifier: .stepCount)!
        let readTypes: Set<HKObjectType> = [stepCountType]
        
        healthStore.requestAuthorization(toShare: nil, read: readTypes) { [weak self] success, error in
            DispatchQueue.main.async {
                self?.isAuthorized = success
                if success {
                    print("HealthKit authorization granted")
                    self?.startPeriodicUpdates()
                    self?.fetchHourlyStepCounts()
                } else {
                    print("HealthKit authorization denied: \(error?.localizedDescription ?? "Unknown error")")
                }
            }
        }
    }
    
    // 定期的な更新を開始（15分ごと）
    private func startPeriodicUpdates() {
        updateTimer = Timer.scheduledTimer(withTimeInterval: 15 * 60, repeats: true) { [weak self] _ in
            self?.fetchHourlyStepCounts()
        }
    }
    
    // 1時間ごとの歩数を取得
    func fetchHourlyStepCounts() {
        guard isAuthorized else { return }
        
        let stepCountType = HKQuantityType.quantityType(forIdentifier: .stepCount)!
        let calendar = Calendar.current
        let now = Date()
        
        // 今日の開始時刻を取得
        guard let startOfDay = calendar.dateInterval(of: .day, for: now)?.start else {
            print("Failed to get start of day")
            return
        }
        
        var newHourlyStepCounts: [Int: Int] = [:]
        let group = DispatchGroup()
        
        // 各時間帯の歩数を取得
        for hour in 0..<24 {
            group.enter()
            
            let hourStart = calendar.date(byAdding: .hour, value: hour, to: startOfDay)!
            let hourEnd = calendar.date(byAdding: .hour, value: hour + 1, to: startOfDay)!
            
            // 現在時刻を超えない範囲で取得
            let actualEndTime = min(hourEnd, now)
            
            let predicate = HKQuery.predicateForSamples(withStart: hourStart, end: actualEndTime, options: .strictStartDate)
            
            let query = HKStatisticsQuery(
                quantityType: stepCountType,
                quantitySamplePredicate: predicate,
                options: .cumulativeSum
            ) { _, result, error in
                defer { group.leave() }
                
                if let error = error {
                    print("Error fetching step count for hour \(hour): \(error.localizedDescription)")
                    newHourlyStepCounts[hour] = 0
                    return
                }
                
                let stepCount = result?.sumQuantity()?.doubleValue(for: HKUnit.count()) ?? 0
                newHourlyStepCounts[hour] = Int(stepCount)
                
                print("Hour \(hour): \(Int(stepCount)) steps")
            }
            
            healthStore.execute(query)
        }
        
        // すべての時間帯の取得が完了したら結果を更新
        group.notify(queue: .main) {
            self.hourlyStepCounts = newHourlyStepCounts
            self.totalStepsToday = newHourlyStepCounts.values.reduce(0, +)
            self.lastUpdateTime = Date()
            
            print("Updated hourly step counts: \(newHourlyStepCounts)")
            print("Total steps today: \(self.totalStepsToday)")
        }
    }
    
    // 指定された時間の歩数を取得
    func getStepCount(for hour: Int) -> Int {
        return hourlyStepCounts[hour] ?? 0
    }
    
    // 歩数に基づく色を計算（青から赤のグラデーション）
    func getColorForSteps(_ steps: Int) -> Color {
        // 0歩 = 青、5000歩 = 赤
        let maxSteps = 5000
        let normalizedSteps = min(Double(steps), Double(maxSteps)) / Double(maxSteps)
        
        // HSBカラーモデルを使用（青 = 240°、赤 = 0°）
        let hue = (1.0 - normalizedSteps) * 120.0 / 360.0 // 240°から0°へ
        let saturation = 0.8
        let brightness = 0.9
        
        return Color(hue: hue, saturation: saturation, brightness: brightness)
    }
    
    // 現在の時間の歩数を取得
    func getCurrentHourSteps() -> Int {
        let currentHour = Calendar.current.component(.hour, from: Date())
        return getStepCount(for: currentHour)
    }
    
    // 手動更新
    func refreshStepCounts() {
        fetchHourlyStepCounts()
    }
    
    deinit {
        updateTimer?.invalidate()
    }
}
