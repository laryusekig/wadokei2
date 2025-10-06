// SettingsTabView.swift - スワイプ切り替え対応設定画面

import SwiftUI
import CoreLocation

// MARK: - 設定画面タブビューコンテナ
struct SettingsTabView: View {
    @ObservedObject var skyViewModel: SkyViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var selectedTab = 0
    
    var body: some View {
        NavigationView {
            ZStack(alignment: .bottom) {
                TabView(selection: $selectedTab) {
                    // 位置設定画面
                    LocationSettingsView(skyViewModel: skyViewModel)
                        .tag(0)
                    
                    // 表示設定画面
                    DisplaySettingsView()
                        .tag(1)
                    
                    // アプリ情報画面
                    AboutSettingsView()
                        .tag(2)
                }
                .tabViewStyle(PageTabViewStyle(indexDisplayMode: .automatic))
                
                // ページインジケーター（下部）
                HStack(spacing: 12) {
                    ForEach(0..<3, id: \.self) { index in
                        VStack(spacing: 2) {
                            Image(systemName: [
                                "location.fill",
                                "display",
                                "info.circle"
                            ][index])
                            .font(.system(size: 12))
                            .foregroundColor(selectedTab == index ? .blue : .gray)
                            
                            Text([
                                "位置",
                                "表示",
                                "情報"
                            ][index])
                            .font(.system(size: 10))
                            .foregroundColor(selectedTab == index ? .blue : .gray)
                        }
                        .opacity(selectedTab == index ? 1.0 : 0.6)
                    }
                }
                .padding(.bottom, 10)
                .background(Color.black.opacity(0.3))
                .cornerRadius(20)
                .padding(.horizontal, 40)
                .padding(.bottom, 20)
            }
            .navigationTitle("設定")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("完了") {
                        dismiss()
                    }
                    .foregroundColor(.blue)
                }
            }
        }
    }
}

// MARK: - 位置設定画面
struct LocationSettingsView: View {
    @ObservedObject var skyViewModel: SkyViewModel
    @StateObject private var locationManager = LocationManager()
    
    // 主要都市のリスト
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
    
    // 緯度と経度を手動で微調整するための状態
    @State private var manualLatitude: Double
    @State private var manualLongitude: Double
    
    // 現在地使用フラグ
    @State private var useCurrentLocation = false
    
    // 位置情報エラーメッセージ
    @State private var locationError: String?
    
    // 初期化時に現在の位置を設定
    init(skyViewModel: SkyViewModel) {
        self.skyViewModel = skyViewModel
        _manualLatitude = State(initialValue: skyViewModel.location.latitude)
        _manualLongitude = State(initialValue: skyViewModel.location.longitude)
    }
    
    var body: some View {
        List {
            // ページタイトル
            Section {
                HStack {
                    Image(systemName: "location.fill")
                        .foregroundColor(.blue)
                    Text("位置設定")
                        .font(.title2)
                        .fontWeight(.semibold)
                }
                .padding(.vertical, 4)
            }
            
            Section(header: Text("現在の位置")) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("緯度: \(String(format: "%.4f", skyViewModel.location.latitude))°")
                        .font(.system(size: 14))
                    Text("経度: \(String(format: "%.4f", skyViewModel.location.longitude))°")
                        .font(.system(size: 14))
                    
                    if useCurrentLocation {
                        HStack {
                            Image(systemName: "location.fill")
                                .foregroundColor(.blue)
                                .font(.system(size: 12))
                            Text("現在地を使用中")
                                .font(.system(size: 12))
                                .foregroundColor(.blue)
                        }
                        .padding(.top, 2)
                    }
                }
                
                // エラーメッセージ表示
                if let error = locationError {
                    Text(error)
                        .font(.system(size: 12))
                        .foregroundColor(.red)
                }
            }
            
            Section(header: Text("位置設定")) {
                // 現在位置を取得するボタン
                Button(action: {
                    requestCurrentLocation()
                }) {
                    HStack {
                        if locationManager.isLoading {
                            ProgressView()
                                .frame(width: 16, height: 16)
                                .padding(.trailing, 5)
                        } else {
                            Image(systemName: useCurrentLocation ? "location.fill" : "location")
                                .foregroundColor(.blue)
                        }
                        Text(useCurrentLocation ? "現在位置を更新" : "現在位置を使用")
                    }
                }
                .disabled(locationManager.isLoading)
                
                // 現在地使用中の場合は自動更新切り替え
                if useCurrentLocation {
                    Toggle("自動的に位置を更新", isOn: .constant(true))
                        .disabled(true)
                        .opacity(0.6)
                }
            }
            
            Section(header: Text("主要都市")) {
                ForEach(majorCities, id: \.name) { city in
                    Button(action: {
                        selectCity(city)
                    }) {
                        HStack {
                            Text(city.name)
                            Spacer()
                            Text("\(String(format: "%.2f", city.latitude))°, \(String(format: "%.2f", city.longitude))°")
                                .foregroundColor(.gray)
                                .font(.system(size: 12))
                            
                            if !useCurrentLocation &&
                               abs(skyViewModel.location.latitude - city.latitude) < 0.01 &&
                               abs(skyViewModel.location.longitude - city.longitude) < 0.01 {
                                Image(systemName: "checkmark")
                                    .foregroundColor(.blue)
                            }
                        }
                    }
                    .foregroundColor(.primary)
                }
            }
            
            Section(header: Text("手動調整")) {
                VStack(alignment: .leading) {
                    Text("緯度: \(String(format: "%.4f", manualLatitude))°")
                        .font(.footnote)
                    Slider(value: $manualLatitude, in: -90...90, step: 0.0001)
                        .disabled(useCurrentLocation)
                        .opacity(useCurrentLocation ? 0.6 : 1.0)
                        .onChange(of: manualLatitude) { newValue in
                            if !useCurrentLocation {
                                updateLocation(latitude: newValue, longitude: manualLongitude, isCurrentLocation: false)
                            }
                        }
                }
                
                VStack(alignment: .leading) {
                    Text("経度: \(String(format: "%.4f", manualLongitude))°")
                        .font(.footnote)
                    Slider(value: $manualLongitude, in: -180...180, step: 0.0001)
                        .disabled(useCurrentLocation)
                        .opacity(useCurrentLocation ? 0.6 : 1.0)
                        .onChange(of: manualLongitude) { newValue in
                            if !useCurrentLocation {
                                updateLocation(latitude: manualLatitude, longitude: newValue, isCurrentLocation: false)
                            }
                        }
                }
                
                if useCurrentLocation {
                    Text("現在位置を使用中のため手動調整は無効です")
                        .font(.caption)
                        .foregroundColor(.gray)
                }
            }
        }
        .onAppear {
            checkLocationPermission()
        }
        .onChange(of: locationManager.location) { newLocation in
            if let location = newLocation, useCurrentLocation {
                updateLocation(
                    latitude: location.coordinate.latitude,
                    longitude: location.coordinate.longitude,
                    isCurrentLocation: true
                )
                locationError = nil
            }
        }
        .onChange(of: locationManager.isAuthorized) { isAuthorized in
            if isAuthorized && useCurrentLocation {
                locationManager.requestLocation()
            }
        }
    }
    
    // MARK: - Private Methods
    
    /// 現在位置を要求
    private func requestCurrentLocation() {
        locationError = nil
        
        if !locationManager.isAuthorized {
            locationManager.requestAuthorization()
        } else {
            useCurrentLocation = true
            locationManager.requestLocation()
        }
    }
    
    /// 都市を選択
    private func selectCity(_ city: (name: String, latitude: Double, longitude: Double)) {
        useCurrentLocation = false
        locationError = nil
        updateLocation(latitude: city.latitude, longitude: city.longitude, isCurrentLocation: false)
    }
    
    /// 位置情報を更新
    private func updateLocation(latitude: Double, longitude: Double, isCurrentLocation: Bool) {
        // SkyViewModelの位置を更新
        skyViewModel.location = (latitude: latitude, longitude: longitude)
        
        // 手動調整用の変数も更新
        manualLatitude = latitude
        manualLongitude = longitude
        
        // すべての関連ビューを強制更新
        skyViewModel.update()
        
        // TimeManagerにも位置変更を通知
        NotificationCenter.default.post(
            name: .locationChanged,
            object: nil,
            userInfo: [
                "latitude": latitude,
                "longitude": longitude
            ]
        )
        
        // DetailedSkyViewの強制更新
        NotificationCenter.default.post(name: .forceStarChartUpdate, object: nil)
        
        print("位置更新: \(String(format: "%.4f", latitude))°N, \(String(format: "%.4f", longitude))°E")
    }
    
    /// 位置情報の権限をチェック
    private func checkLocationPermission() {
        switch CLLocationManager.authorizationStatus() {
        case .notDetermined:
            locationError = nil
        case .denied, .restricted:
            locationError = "位置情報の使用が許可されていません"
            useCurrentLocation = false
        case .authorizedWhenInUse, .authorizedAlways:
            locationError = nil
        @unknown default:
            locationError = "位置情報の状態が不明です"
            useCurrentLocation = false
        }
    }
}

// MARK: - 表示設定画面
struct DisplaySettingsView: View {
    @AppStorage("showConstellations") private var showConstellations = true
    @AppStorage("showStarNames") private var showStarNames = false
    @AppStorage("showPlanetPaths") private var showPlanetPaths = true
    @AppStorage("animationSpeed") private var animationSpeed = 1.0
    @AppStorage("starBrightness") private var starBrightness = 0.8
    @AppStorage("alwaysOnTimeout") private var alwaysOnTimeout = 30.0
    
    var body: some View {
        List {
            // ページタイトル
            Section {
                HStack {
                    Image(systemName: "display")
                        .foregroundColor(.green)
                    Text("表示設定")
                        .font(.title2)
                        .fontWeight(.semibold)
                }
                .padding(.vertical, 4)
            }
            
            Section(header: Text("星座表示")) {
                Toggle("星座線を表示", isOn: $showConstellations)
                Toggle("星の名前を表示", isOn: $showStarNames)
                Toggle("天体軌道を表示", isOn: $showPlanetPaths)
                
                VStack(alignment: .leading) {
                    Text("星の明るさ: \(String(format: "%.1f", starBrightness))")
                        .font(.footnote)
                    Slider(value: $starBrightness, in: 0.1...1.0, step: 0.1)
                }
            }
            
            Section(header: Text("アニメーション")) {
                VStack(alignment: .leading) {
                    Text("アニメーション速度: \(String(format: "%.1f", animationSpeed))x")
                        .font(.footnote)
                    Slider(value: $animationSpeed, in: 0.5...3.0, step: 0.1)
                }
                
                HStack {
                    Text("テストアニメーション")
                    Spacer()
                    Button("実行") {
                        // テストアニメーションを実行
                        withAnimation(.easeInOut(duration: 2.0 / animationSpeed)) {
                            // アニメーションテスト
                        }
                    }
                    .foregroundColor(.blue)
                }
            }
            
            Section(header: Text("Always-On Display")) {
                VStack(alignment: .leading) {
                    Text("自動移行時間: \(Int(alwaysOnTimeout))秒")
                        .font(.footnote)
                    Slider(value: $alwaysOnTimeout, in: 10...120, step: 5)
                }
                
                Text("指定した時間操作がないと省電力モードに移行します")
                    .font(.caption)
                    .foregroundColor(.gray)
            }
            
            Section(header: Text("リセット")) {
                Button("表示設定をリセット") {
                    showConstellations = true
                    showStarNames = false
                    showPlanetPaths = true
                    animationSpeed = 1.0
                    starBrightness = 0.8
                    alwaysOnTimeout = 30.0
                }
                .foregroundColor(.red)
            }
        }
    }
}

// MARK: - アプリ情報画面
struct AboutSettingsView: View {
    var body: some View {
        List {
            // ページタイトル
            Section {
                HStack {
                    Image(systemName: "info.circle")
                        .foregroundColor(.orange)
                    Text("アプリ情報")
                        .font(.title2)
                        .fontWeight(.semibold)
                }
                .padding(.vertical, 4)
            }
            
            Section(header: Text("アプリケーション")) {
                HStack {
                    Text("アプリ名")
                    Spacer()
                    Text("和時計")
                        .foregroundColor(.gray)
                }
                
                HStack {
                    Text("バージョン")
                    Spacer()
                    Text("1.0.0")
                        .foregroundColor(.gray)
                }
                
                HStack {
                    Text("ビルド")
                    Spacer()
                    Text("2025.01.23")
                        .foregroundColor(.gray)
                }
            }
            
            Section(header: Text("機能")) {
                VStack(alignment: .leading, spacing: 8) {
                    FeatureRow(icon: "clock", title: "伝統和時計", description: "江戸時代の不定時法を再現")
                    FeatureRow(icon: "star", title: "天体シミュレーション", description: "3000個以上の恒星と88星座")
                    FeatureRow(icon: "leaf", title: "二十四節気", description: "季節の移ろいを美しい色彩で表現")
                    FeatureRow(icon: "moon", title: "月相計算", description: "精密な月の満ち欠け表示")
                    FeatureRow(icon: "location", title: "GPS対応", description: "世界中どこでも正確な計算")
                }
            }
            
            Section(header: Text("技術情報")) {
                VStack(alignment: .leading, spacing: 8) {
                    TechRow(title: "天体計算", value: "SunCalc ライブラリ")
                    TechRow(title: "座標系", value: "J2000.0 赤道座標")
                    TechRow(title: "計算精度", value: "0.1度以内")
                    TechRow(title: "更新頻度", value: "リアルタイム")
                }
            }
            
            Section(header: Text("開発者情報")) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("この和時計アプリは、日本の伝統的な時刻システムと最新の天文学計算を組み合わせて作られています。")
                        .font(.caption)
                        .foregroundColor(.gray)
                    
                    Text("季節の移ろい、月の満ち欠け、星座の動きを通じて、自然のリズムに寄り添った時の流れを体験していただけます。")
                        .font(.caption)
                        .foregroundColor(.gray)
                }
            }
            
            Section(header: Text("サポート")) {
                Button("フィードバックを送信") {
                    // フィードバック機能
                }
                .foregroundColor(.blue)
                
                Button("アプリを評価") {
                    // App Store評価画面
                }
                .foregroundColor(.blue)
                
                Button("使い方ガイド") {
                    // ヘルプ画面
                }
                .foregroundColor(.blue)
            }
        }
    }
}

// MARK: - ヘルパービュー
struct FeatureRow: View {
    let icon: String
    let title: String
    let description: String
    
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 16))
                .foregroundColor(.blue)
                .frame(width: 20)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 14, weight: .medium))
                Text(description)
                    .font(.system(size: 12))
                    .foregroundColor(.gray)
            }
        }
    }
}

struct TechRow: View {
    let title: String
    let value: String
    
    var body: some View {
        HStack {
            Text(title)
                .font(.system(size: 14))
            Spacer()
            Text(value)
                .font(.system(size: 14))
                .foregroundColor(.gray)
        }
    }
}
