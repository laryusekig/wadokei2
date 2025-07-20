import SwiftUI
import WatchKit

// MARK: - Notification Names Extension


extension Notification.Name {
    static let appWillEnterForeground = Notification.Name("appWillEnterForeground")
    static let backgroundRefreshTriggered = Notification.Name("backgroundRefreshTriggered")
    static let scheduleBackgroundRefresh = Notification.Name("scheduleBackgroundRefresh")
    static let animationStateChanged = Notification.Name("animationStateChanged")
//    static let locationChanged = Notification.Name("locationChanged")
//    static let forceStarChartUpdate = Notification.Name("forceStarChartUpdate")
}

// MARK: - ContentView の修正版（Always-On Display対応を維持）
        struct ContentView: View {
            @EnvironmentObject private var timeManager: TimeManager
            @EnvironmentObject private var skyViewModel: SkyViewModel
            @EnvironmentObject private var crownManager: DigitalCrownEventManager
            @State private var showingCrownHint = true
            @State private var showSettings = false
            
            // Always-On Display状態の管理
            @State private var isAlwaysOnActive = false
            @State private var lastActiveTime = Date()
            
            // アニメーション状態の管理
            @State private var isAnimationActive = false
            
            // バックグラウンドリフレッシュ対応
            @State private var backgroundRefreshTimer: Timer?
            @State private var alwaysOnTimer: Timer?
            
            var body: some View {
                GeometryReader { geometry in
                    ZStack {
                        // 通常表示時の背景
                        if !isAlwaysOnActive {
                            // 通常の背景
                            Color.black
                                .edgesIgnoringSafeArea(.all)
                            
                            timeManager.currentSolarTermBackgroundColor
                                .opacity(0.15)
                                .edgesIgnoringSafeArea(.all)
                        } else {
                            // Always-On Display時の背景（バッテリー節約のため暗く）
                            Color.black
                                .edgesIgnoringSafeArea(.all)
                        }
                        
                        VStack(spacing: 14) {
                            // 和時計 - Always-On Display時は少し暗く表示
                            let dialSize = min(geometry.size.width * 1.2, geometry.size.height * 1)
                            
                            WadokeiClockView()
                                .environmentObject(timeManager)
                                .environmentObject(skyViewModel)
                                .frame(width: dialSize, height: dialSize)
                                .opacity(isAlwaysOnActive ? 0.6 : 1.0) // Always-On時は暗く
                                .animation(.easeInOut(duration: 0.3), value: isAlwaysOnActive)
                            
                            Spacer()
                            
                            // 情報表示 - Always-On Display時は簡素化
                            if !isAlwaysOnActive {
                                // 通常時は追加情報なし（簡潔に）
                            } else {
                                // Always-On Display時は簡易表示
                                VStack(spacing: 2) {
                                    // Always-On Display状態のインジケーター
                                    HStack {
                                        Image(systemName: "moon.fill")
                                            .font(.system(size: 12))
                                            .foregroundColor(.white.opacity(0.4))
                                        Text("Always-On")
                                            .font(.system(size: 10))
                                            .foregroundColor(.white.opacity(0.4))
                                    }
                                    .padding(.bottom, 2)
                                    
                                    Text(timeManager.currentSolarTerm)
                                        .font(.system(size: 15))
                                        .foregroundColor(.white.opacity(0.6))
                                    
                                    Text(timeManager.moonPhaseName)
                                        .font(.system(size: 15))
                                        .foregroundColor(.white.opacity(0.6))
                                }
                                .padding(.bottom, 5)
                            }
                        }
                        .frame(width: geometry.size.width, height: geometry.size.height)
                        
                        // スワイプヒント表示（下部中央）
                        if !isAlwaysOnActive {
                            VStack {
                                Spacer()
                                HStack {
                                    Spacer()
                                    HStack(spacing: 4) {
                                        Image(systemName: "chevron.left")
                                            .font(.system(size: 8))
                                        Text("スカイビュー")
                                            .font(.system(size: 10))
                                        Image(systemName: "chevron.right")
                                            .font(.system(size: 8))
                                    }
                                    .foregroundColor(.white.opacity(0.4))
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(Color.black.opacity(0.3))
                                    .cornerRadius(12)
                                    Spacer()
                                }
                                .padding(.bottom, 10)
                            }
                        }
                    }
                }
                .sheet(isPresented: $showSettings) {
                    SettingsView(skyViewModel: skyViewModel)
                }
                .onLongPressGesture {
                    // Always-On Display中はアニメーションを実行しない
                    if !isAlwaysOnActive {

                        updateLastActiveTime()
                        startYearAnimationWithStateTracking()
                    } else {
                        // Always-On Display中の場合は通常表示に戻すだけ
                        updateLastActiveTime()
                    }
                }
                .onTapGesture {
                    // Always-On Display中はアニメーションを実行しない
                    if !isAlwaysOnActive {
                        updateLastActiveTime()
                        startDayAnimationWithStateTracking()
                    } else {
                        // Always-On Display中の場合は通常表示に戻すだけ
                        updateLastActiveTime()
                    }
                }
                .onAppear {
                    setupAppLifecycle()
                    syncDateWithTimeManager()
                    crownManager.setInitialRotation(timeManager.seasonHandDegrees)
                    
                    // 定期的な同期タイマー
                    Timer.scheduledTimer(withTimeInterval: 60.0, repeats: true) { _ in
                        if !timeManager.isManualAdjusting {
                            syncDateWithTimeManager()
                        }
                    }
                }
                .onDisappear {
                    backgroundRefreshTimer?.invalidate()
                    alwaysOnTimer?.invalidate()
                    crownManager.reset()
                }
                .onReceive(NotificationCenter.default.publisher(for: .appWillEnterForeground)) { _ in
                    // フォアグラウンドに戻った時の処理
                    updateLastActiveTime()
                    isAlwaysOnActive = false
                    syncDateWithTimeManager()
                }
                .onReceive(NotificationCenter.default.publisher(for: .backgroundRefreshTriggered)) { _ in
                    // バックグラウンドリフレッシュ時の処理
                    syncDateWithTimeManager()
                }
                .onReceive(NotificationCenter.default.publisher(for: .scheduleBackgroundRefresh)) { _ in
                    // バックグラウンドリフレッシュのスケジュール
                    scheduleBackgroundRefresh()
                }
                // アニメーション状態変更の監視
                .onReceive(NotificationCenter.default.publisher(for: .animationStateChanged)) { notification in
                    if let userInfo = notification.userInfo,
                       let isActive = userInfo["isActive"] as? Bool {
                        isAnimationActive = isActive
                        
                        // アニメーション開始時は必ずアクティブ表示に
                        if isActive {
                            updateLastActiveTime()
                            if isAlwaysOnActive {
                                withAnimation(.easeInOut(duration: 0.3)) {
                                    isAlwaysOnActive = false
                                }
                                                   }
                                               }
                                           }
                                       }
                                   }
            
            
            // アニメーション状態管理付きの1日アニメーション
            private func startDayAnimationWithStateTracking() {
                // アニメーション開始を通知
                NotificationCenter.default.post(
                    name: .animationStateChanged,
                    object: nil,
                    userInfo: ["isActive": true]
                )
                
                // アニメーションを開始
                timeManager.startDayAnimation()
                
                // 10秒後（アニメーション完了後）にアニメーション状態をリセット
                DispatchQueue.main.asyncAfter(deadline: .now() + 10.5) {
                    NotificationCenter.default.post(
                        name: .animationStateChanged,
                        object: nil,
                        userInfo: ["isActive": false]
                    )
                }
            }
            
            // アニメーション状態管理付きの1年アニメーション
            private func startYearAnimationWithStateTracking() {
                // アニメーション開始を通知
                NotificationCenter.default.post(
                    name: .animationStateChanged,
                    object: nil,
                    userInfo: ["isActive": true]
                )
                
                // アニメーションを開始
                timeManager.startYearAnimation()
                
                // 10秒後（アニメーション完了後）にアニメーション状態をリセット
                DispatchQueue.main.asyncAfter(deadline: .now() + 10.5) {
                    NotificationCenter.default.post(
                        name: .animationStateChanged,
                        object: nil,
                        userInfo: ["isActive": false]
                    )
                }
            }
            
            // App Lifecycle Setup
            private func setupAppLifecycle() {
                
                // Always-On Display の状態監視タイマー（アニメーション状態を考慮）
                alwaysOnTimer = Timer.scheduledTimer(withTimeInterval: 5.0, repeats: true) { _ in
                    let timeSinceLastActive = Date().timeIntervalSince(lastActiveTime)
                    
                    // アニメーション中はAlways-On Displayにしない
                    // 30秒間操作がない場合 かつ アニメーション中でない場合 は Always-On Display モードに移行
                    if timeSinceLastActive > 30.0 && !isAlwaysOnActive && !isAnimationActive {
                         withAnimation(.easeInOut(duration: 0.5)) {
                            isAlwaysOnActive = true
                        }
                    }
                }
                
                // バックグラウンドでの定期更新
                scheduleBackgroundRefresh()
            }
            
            // バックグラウンドリフレッシュのスケジュール
            private func scheduleBackgroundRefresh() {
                backgroundRefreshTimer?.invalidate()
                
                backgroundRefreshTimer = Timer.scheduledTimer(withTimeInterval: 60.0, repeats: true) { _ in
                    if !timeManager.isManualAdjusting {
                        timeManager.updateTime()
                        syncDateWithTimeManager()
                    }
                }
            }
            
            // 最後のアクティブ時間を更新
            private func updateLastActiveTime() {
                lastActiveTime = Date()
                if isAlwaysOnActive {
                    withAnimation(.easeInOut(duration: 0.3)) {
                        isAlwaysOnActive = false
                    }
                }
            }
            
            // TimeManagerとSkyViewModelの同期
            private func syncDateWithTimeManager() {
                skyViewModel.currentDate = timeManager.currentDate
                skyViewModel.update()
            }
        
    
    // 現在時刻の文字列を取得
    private func getCurrentTimeString() -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        return formatter.string(from: timeManager.currentDate)
    }
    
    // 現在地名を取得
    private func getCurrentLocationName() -> String {
        let majorCities: [(name: String, latitude: Double, longitude: Double)] = [
            ("東京", 35.6762, 139.6503),
            ("大阪", 34.6937, 135.5023),
            ("名古屋", 35.1815, 136.9066),
            ("札幌", 43.0618, 141.3545),
            ("福岡", 33.5902, 130.4017),
            ("那覇", 26.2124, 127.6809),
            ("ニューヨーク", 40.7128, -74.0060),
            ("ロンドン", 51.5074, -0.1278),
            ("パリ", 48.8566, 2.3522),
            ("北京", 39.9042, 116.4074),
            ("シドニー", -33.8688, 151.2093),
            ("リオデジャネイロ", -22.9068, -43.1729),
            ("ケープタウン", -33.9249, 18.4241),
            ("モスクワ", 55.7558, 37.6173),
            ("デリー", 28.7041, 77.1025),
            ("シンガポール", 1.3521, 103.8198),
            ("カイロ", 30.0444, 31.2357),
            ("イスタンブール", 41.0082, 28.9784)
        ]
        
        for city in majorCities {
            if abs(skyViewModel.location.latitude - city.latitude) < 0.1 &&
               abs(skyViewModel.location.longitude - city.longitude) < 0.1 {
                return city.name
            }
        }
        
        return "緯度: \(String(format: "%.1f", skyViewModel.location.latitude))° 経度: \(String(format: "%.1f", skyViewModel.location.longitude))°"
    }
}
