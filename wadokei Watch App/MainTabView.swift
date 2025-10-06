// MainTabView.swift - スワイプで切り替えるメインビューコンテナ（3画面対応）

import SwiftUI

// MARK: - メインタブビューコンテナ
struct MainTabView: View {
    @StateObject private var timeManager = TimeManager()
    @StateObject private var skyViewModel = SkyViewModel()
    @StateObject private var crownManager = DigitalCrownEventManager()
    
    // タブの選択状態（0:設定, 1:メイン和時計, 2:スカイビュー）
    @State private var selectedTab = 1
    
    init() {
        // TimeManager、SkyViewModel、CrownManagerの関連付け
        let timeManager = TimeManager()
        let skyViewModel = SkyViewModel()
        let crownManager = DigitalCrownEventManager()
        
        timeManager.skyViewModel = skyViewModel
        crownManager.timeManager = timeManager
        timeManager.crownManager = crownManager
        timeManager.setupLocationNotifications()
        
        _timeManager = StateObject(wrappedValue: timeManager)
        _skyViewModel = StateObject(wrappedValue: skyViewModel)
        _crownManager = StateObject(wrappedValue: crownManager)
    }
    
    var body: some View {
        TabView(selection: $selectedTab) {
            // 設定画面（左）
            EnhancedSettingsView()
                .environmentObject(timeManager)
                .environmentObject(skyViewModel)
                .tag(0)
            
            // メイン和時計画面（中央）
            ContentView()
                .environmentObject(timeManager)
                .environmentObject(skyViewModel)
                .environmentObject(crownManager)
                .tag(1)
            
            // 拡大スカイビュー画面（右）- コンパス対応
            CompassSkyView()
                .environmentObject(timeManager)
                .environmentObject(skyViewModel)
                .tag(2)
        }
        .tabViewStyle(PageTabViewStyle(indexDisplayMode: .never))
        .ignoresSafeArea(.all)
        // デジタルクラウンの設定は全画面で共通
        .focusable(true)
        .digitalCrownRotation(
            detent: $crownManager.rotationValue,
            from: 0,
            through: 360,
            by: 1,
            sensitivity: .medium,
            isContinuous: true,
            isHapticFeedbackEnabled: true,
            onChange: { _ in
                // 設定画面以外でクラウン操作
                if selectedTab != 0 {
                    if selectedTab == 2 { // スカイビュー画面の場合
                        handleSkyViewCrownRotation()
                    } else { // メイン和時計画面の場合
                        crownManager.handleRotationChange(newValue: crownManager.rotationValue)
                    }
                }
            },
            onIdle: {
                if selectedTab != 0 {
                    if selectedTab == 2 { // スカイビュー画面の場合
                        handleSkyViewCrownIdle()
                    } else { // メイン和時計画面の場合
                        crownManager.handleCrownIdle()
                    }
                }
            }
        )
    }
    
    // MARK: - スカイビュー用のクラウン操作メソッド
    
    /// スカイビューでのクラウン回転処理（10分単位）
    private func handleSkyViewCrownRotation() {
        let currentRotation = crownManager.rotationValue
        let previousRotation = crownManager.previousRotationValue
        
        // 360度境界を考慮した差分計算
        var rotationDelta = currentRotation - previousRotation
        
        // 境界越えの補正
        if rotationDelta > 180 {
            rotationDelta -= 360
        } else if rotationDelta < -180 {
            rotationDelta += 360
        }
        
        // 1度の回転 = 10分の時間変化
        let minutesDelta = rotationDelta * 10.0
        
        // 現在の日時から分単位で調整
        let newDate = Calendar.current.date(byAdding: .minute, value: Int(minutesDelta), to: timeManager.currentDate) ?? timeManager.currentDate
        
        // TimeManagerを更新
        timeManager.currentDate = newDate
        
        // SkyViewModelを同期更新
        skyViewModel.currentDate = newDate
        skyViewModel.update()
        
        // 前回の回転値を更新
        crownManager.previousRotationValue = currentRotation
        
        print("Sky view crown rotation: \(minutesDelta) minutes, new date: \(newDate)")
    }
    
    /// スカイビューでのクラウンアイドル処理
    private func handleSkyViewCrownIdle() {
        // 3秒後に現在時刻に戻る（スカイビューでは短めに設定）
        DispatchQueue.main.asyncAfter(deadline: .now() + 15.0) {
            self.resetSkyViewToCurrentTime()
        }
    }
    
    /// スカイビューを現在時刻に戻す
    private func resetSkyViewToCurrentTime() {
//        let currentTime = Date()
        
//        timeManager.currentDate = currentTime
//        skyViewModel.currentDate = currentTime
//        skyViewModel.update()
        
        // クラウンの回転値もリセット
//        crownManager.rotationValue = 0
//        crownManager.previousRotationValue = 0
        
//        print("Sky view reset to current time: \(currentTime)")
    }
}
