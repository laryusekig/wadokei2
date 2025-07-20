// MainTabView.swift - スワイプで切り替えるメインビューコンテナ

import SwiftUI

// MARK: - メインタブビューコンテナ
struct MainTabView: View {
    @StateObject private var timeManager = TimeManager()
    @StateObject private var skyViewModel = SkyViewModel()
    @StateObject private var crownManager = DigitalCrownEventManager()
    
    // タブの選択状態
    @State private var selectedTab = 0
    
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
            // メイン和時計画面
            ContentView()
                .environmentObject(timeManager)
                .environmentObject(skyViewModel)
                .environmentObject(crownManager)
                .tag(0)
            
            // 拡大スカイビュー画面
            ExpandedSkyView()
                .environmentObject(timeManager)
                .environmentObject(skyViewModel)
                .tag(1)
        }
        .tabViewStyle(PageTabViewStyle(indexDisplayMode: .never))
        .ignoresSafeArea(.all)
        // デジタルクラウンの設定は両画面で共通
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
                crownManager.handleRotationChange(newValue: crownManager.rotationValue)
            },
            onIdle: {
                crownManager.handleCrownIdle()
            }
        )
    }
}

