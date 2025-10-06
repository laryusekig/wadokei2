// DigitalCrownEventManager.swift - 修正版

import SwiftUI
import Combine

// MARK: - Digital Crown Event Manager
class DigitalCrownEventManager: ObservableObject {
    @Published var rotationValue: Double = 0.0
    @Published var isRotating: Bool = false
    @Published var velocity: Double = 0.0
    @Published var previousRotationValue: Double = 0.0 // ★修正★ @Publishedプロパティに変更
    
    weak var timeManager: TimeManager?
    
    init() {
        print("DigitalCrownEventManager initialized")
    }
    
    // クラウン回転開始時の処理
    func handleRotationStart() {
        guard !isRotating else { return }
        
        print("Crown rotation started")
        isRotating = true
        timeManager?.startManualAdjustment()
    }
    
    // クラウン回転中の処理
    func handleRotationChange(newValue: Double) {
        print("Crown rotation changed to: \(newValue)")
        
        // 回転開始を確実に検出
        handleRotationStart()
        
        // 前回の値を記録
        previousRotationValue = rotationValue
        
        // 回転値を更新
        rotationValue = newValue
        
        // 0-360度の範囲に正規化
        let normalizedValue = newValue.truncatingRemainder(dividingBy: 360.0)
        let finalValue = normalizedValue < 0 ? normalizedValue + 360.0 : normalizedValue
        
        // TimeManagerに回転値を通知
        timeManager?.updateSeasonRotation(finalValue)
    }
    
    // クラウンがアイドル状態になった時の処理
    func handleCrownIdle() {
        print("Crown became idle")
        
        isRotating = false
        velocity = 0.0
        
        // TimeManagerに停止を通知
        timeManager?.crownDidBecomeIdle()
    }
    
    // 手動でリセット
    func reset() {
        isRotating = false
        velocity = 0.0
        rotationValue = 0.0
        previousRotationValue = 0.0
    }
    
    // 初期回転値を設定（起動時に季節針の角度と同期）
    func setInitialRotation(_ value: Double) {
        print("Setting initial rotation to: \(value)")
        rotationValue = value
        previousRotationValue = value
        
        // 回転状態もリセット
        isRotating = false
        velocity = 0.0
    }
    
    // 完全リセット（回転値を現在の季節針に合わせる）
    func resetToSeasonHand(_ seasonHandDegrees: Double) {
        print("Resetting crown to season hand position: \(seasonHandDegrees)")
        rotationValue = seasonHandDegrees
        previousRotationValue = seasonHandDegrees
        isRotating = false
        velocity = 0.0
    }
}
