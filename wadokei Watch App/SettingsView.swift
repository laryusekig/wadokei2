import SwiftUI
import CoreLocation

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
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
    
    // ★追加★ 現在地使用フラグ
    @State private var useCurrentLocation = false
    
    // ★追加★ 位置情報エラーメッセージ
    @State private var locationError: String?
    
    // 初期化時に現在の位置を設定
    init(skyViewModel: SkyViewModel) {
        self.skyViewModel = skyViewModel
        _manualLatitude = State(initialValue: skyViewModel.location.latitude)
        _manualLongitude = State(initialValue: skyViewModel.location.longitude)
    }
    
    var body: some View {
        NavigationView {
            List {
                Section(header: Text("現在の位置")) {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("緯度: \(String(format: "%.4f", skyViewModel.location.latitude))°")
                                .font(.system(size: 14))
                            Text("経度: \(String(format: "%.4f", skyViewModel.location.longitude))°")
                                .font(.system(size: 14))
                        }
                        Spacer()
                        
                        // 現在地使用の表示
                        if useCurrentLocation {
                            HStack {
                                Image(systemName: "location.fill")
                                    .foregroundColor(.blue)
                                    .font(.system(size: 12))
                                Text("現在地")
                                    .font(.system(size: 12))
                                    .foregroundColor(.blue)
                            }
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
            .navigationTitle("位置設定")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("完了") {
                        dismiss()
                    }
                }
            }
            .onAppear {
                // 位置情報の権限状態をチェック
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
        
        // ★追加★ すべての関連ビューを強制更新
        skyViewModel.update()
        
        // ★追加★ TimeManagerにも位置変更を通知（DayNightDonutView更新用）
        NotificationCenter.default.post(
            name: .locationChanged,
            object: nil,
            userInfo: [
                "latitude": latitude,
                "longitude": longitude
            ]
        )
        
        // ★追加★ DetailedSkyViewの強制更新
        NotificationCenter.default.post(name: .forceStarChartUpdate, object: nil)
        
        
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

// ★追加★ 位置変更通知用の拡張
extension Notification.Name {
    static let locationChanged = Notification.Name("locationChanged")
}
