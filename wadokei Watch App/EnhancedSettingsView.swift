// EnhancedSettingsView.swift - 強化された設定画面

import SwiftUI
import CoreLocation

// MARK: - 強化された設定画面
struct EnhancedSettingsView: View {
    @EnvironmentObject private var timeManager: TimeManager
    @EnvironmentObject private var skyViewModel: SkyViewModel
    @StateObject private var locationManager = LocationManager()
    
    // 設定項目の状態
    @State private var manualLatitude: Double
    @State private var manualLongitude: Double
    @State private var useCurrentLocation = false
    @State private var locationError: String?
    @State private var minStarMagnitude: Double = 3.0
    @State private var showLocationDetails = false
    @State private var showStarSettings = false
    
    // 初期化時に現在の位置を設定
    init() {
        _manualLatitude = State(initialValue: 35.6762) // デフォルト東京
        _manualLongitude = State(initialValue: 139.6503)
    }
    
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                // 背景
                Color.black
                    .edgesIgnoringSafeArea(.all)
                
                timeManager.currentSolarTermBackgroundColor
                    .opacity(0.1)
                    .edgesIgnoringSafeArea(.all)
                
                ScrollView {
                    VStack(spacing: 16) {
                        // ヘッダー
                        VStack(spacing: 4) {
                            Text("設定")
                                .font(.system(size: 20, weight: .bold))
                                .foregroundColor(.white)
                            
                            Text("Settings")
                                .font(.system(size: 12))
                                .foregroundColor(.white.opacity(0.6))
                        }
                        .padding(.top, 10)
                        
                        // 現在の位置情報表示
                        LocationInfoCard()
                            .environmentObject(skyViewModel)
                        
                        // 位置設定セクション
                        LocationSettingsCard(
                            useCurrentLocation: $useCurrentLocation,
                            manualLatitude: $manualLatitude,
                            manualLongitude: $manualLongitude,
                            locationError: $locationError,
                            showLocationDetails: $showLocationDetails
                        )
                        .environmentObject(skyViewModel)
                        .environmentObject(locationManager)
                        
                        // 星座表示設定セクション
                        StarDisplaySettingsCard(
                            minStarMagnitude: $minStarMagnitude,
                            showStarSettings: $showStarSettings
                        )
                        
                        // 現在地取得ボタン
                        CurrentLocationButton(
                            useCurrentLocation: $useCurrentLocation,
                            locationError: $locationError
                        )
                        .environmentObject(locationManager)
                        
                        // 主要都市選択
                        MajorCitiesCard(
                            useCurrentLocation: $useCurrentLocation,
                            manualLatitude: $manualLatitude,
                            manualLongitude: $manualLongitude
                        )
                        .environmentObject(skyViewModel)
                        
                        Spacer(minLength: 20)
                    }
                    .padding(.horizontal, 16)
                }
            }
        }
        .onAppear {
            // 現在の位置情報で初期化
            manualLatitude = skyViewModel.location.latitude
            manualLongitude = skyViewModel.location.longitude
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
        .onChange(of: minStarMagnitude) { newValue in
            updateStarMagnitudeFilter(newValue)
        }
    }
    
    // MARK: - Private Methods
    
    /// 位置情報を更新
    private func updateLocation(latitude: Double, longitude: Double, isCurrentLocation: Bool) {
        skyViewModel.location = (latitude: latitude, longitude: longitude)
        
        if !isCurrentLocation {
            manualLatitude = latitude
            manualLongitude = longitude
        }
        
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
    
    /// 星の等級フィルターを更新
    private func updateStarMagnitudeFilter(_ magnitude: Double) {
        // DetailedStarChartModelに通知
        NotificationCenter.default.post(
            name: .starMagnitudeFilterChanged,
            object: nil,
            userInfo: ["magnitude": magnitude]
        )
        
        print("星の等級フィルター更新: \(magnitude)")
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

// MARK: - 位置情報表示カード
struct LocationInfoCard: View {
    @EnvironmentObject private var skyViewModel: SkyViewModel
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: "location.fill")
                    .foregroundColor(.blue)
                    .font(.system(size: 14))
                Text("現在の位置")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(.white)
                Spacer()
            }
            
            VStack(alignment: .leading, spacing: 4) {
                Text("緯度: \(String(format: "%.4f", skyViewModel.location.latitude))°")
                    .font(.system(size: 12))
                    .foregroundColor(.white.opacity(0.8))
                
                Text("経度: \(String(format: "%.4f", skyViewModel.location.longitude))°")
                    .font(.system(size: 12))
                    .foregroundColor(.white.opacity(0.8))
                
                Text(getCurrentLocationName())
                    .font(.system(size: 11))
                    .foregroundColor(.cyan)
            }
        }
        .padding(12)
        .background(Color.white.opacity(0.1))
        .cornerRadius(12)
    }
    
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
            ("北京", 39.9042, 116.4074)
        ]
        
        for city in majorCities {
            if abs(skyViewModel.location.latitude - city.latitude) < 0.1 &&
               abs(skyViewModel.location.longitude - city.longitude) < 0.1 {
                return city.name
            }
        }
        
        return "カスタム位置"
    }
}

// MARK: - 位置設定カード
struct LocationSettingsCard: View {
    @Binding var useCurrentLocation: Bool
    @Binding var manualLatitude: Double
    @Binding var manualLongitude: Double
    @Binding var locationError: String?
    @Binding var showLocationDetails: Bool
    @EnvironmentObject private var skyViewModel: SkyViewModel
    @EnvironmentObject private var locationManager: LocationManager
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Button(action: {
                showLocationDetails.toggle()
            }) {
                HStack {
                    Image(systemName: "slider.horizontal.3")
                        .foregroundColor(.orange)
                        .font(.system(size: 14))
                    Text("位置調整")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(.white)
                    Spacer()
                    Image(systemName: showLocationDetails ? "chevron.up" : "chevron.down")
                        .foregroundColor(.white.opacity(0.6))
                        .font(.system(size: 12))
                }
            }
            
            if showLocationDetails {
                VStack(spacing: 12) {
                    // 緯度調整
                    VStack(alignment: .leading, spacing: 4) {
                        Text("緯度: \(String(format: "%.4f", manualLatitude))°")
                            .font(.system(size: 12))
                            .foregroundColor(.white.opacity(0.8))
                        
                        Slider(value: $manualLatitude, in: -90...90, step: 0.0001)
                            .disabled(useCurrentLocation)
                            .opacity(useCurrentLocation ? 0.5 : 1.0)
                            .onChange(of: manualLatitude) { newValue in
                                if !useCurrentLocation {
                                    updateLocation(latitude: newValue, longitude: manualLongitude)
                                }
                            }
                    }
                    
                    // 経度調整
                    VStack(alignment: .leading, spacing: 4) {
                        Text("経度: \(String(format: "%.4f", manualLongitude))°")
                            .font(.system(size: 12))
                            .foregroundColor(.white.opacity(0.8))
                        
                        Slider(value: $manualLongitude, in: -180...180, step: 0.0001)
                            .disabled(useCurrentLocation)
                            .opacity(useCurrentLocation ? 0.5 : 1.0)
                            .onChange(of: manualLongitude) { newValue in
                                if !useCurrentLocation {
                                    updateLocation(latitude: manualLatitude, longitude: newValue)
                                }
                            }
                    }
                    
                    if useCurrentLocation {
                        Text("現在位置を使用中のため手動調整は無効です")
                            .font(.system(size: 10))
                            .foregroundColor(.yellow.opacity(0.8))
                    }
                }
            }
            
            // エラーメッセージ
            if let error = locationError {
                Text(error)
                    .font(.system(size: 10))
                    .foregroundColor(.red)
            }
        }
        .padding(12)
        .background(Color.white.opacity(0.1))
        .cornerRadius(12)
    }
    
    private func updateLocation(latitude: Double, longitude: Double) {
        skyViewModel.location = (latitude: latitude, longitude: longitude)
        skyViewModel.update()
        
        NotificationCenter.default.post(
            name: .locationChanged,
            object: nil,
            userInfo: ["latitude": latitude, "longitude": longitude]
        )
    }
}

// MARK: - 星座表示設定カード
struct StarDisplaySettingsCard: View {
    @Binding var minStarMagnitude: Double
    @Binding var showStarSettings: Bool
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Button(action: {
                showStarSettings.toggle()
            }) {
                HStack {
                    Image(systemName: "star.fill")
                        .foregroundColor(.yellow)
                        .font(.system(size: 14))
                    Text("星座表示")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(.white)
                    Spacer()
                    Image(systemName: showStarSettings ? "chevron.up" : "chevron.down")
                        .foregroundColor(.white.opacity(0.6))
                        .font(.system(size: 12))
                }
            }
            
            if showStarSettings {
                VStack(alignment: .leading, spacing: 8) {
                    Text("表示する星の最小等級")
                        .font(.system(size: 12))
                        .foregroundColor(.white.opacity(0.8))
                    
                    Text("\(String(format: "%.1f", minStarMagnitude))等級まで表示")
                        .font(.system(size: 11))
                        .foregroundColor(.cyan)
                    
                    Slider(value: $minStarMagnitude, in: 1.0...6.0, step: 0.1)
                    
                    HStack {
                        Text("明るい星のみ")
                            .font(.system(size: 9))
                            .foregroundColor(.white.opacity(0.6))
                        Spacer()
                        Text("暗い星も表示")
                            .font(.system(size: 9))
                            .foregroundColor(.white.opacity(0.6))
                    }
                    
                    Text("※ 数値が大きいほど暗い星まで表示されます")
                        .font(.system(size: 9))
                        .foregroundColor(.white.opacity(0.5))
                }
            }
        }
        .padding(12)
        .background(Color.white.opacity(0.1))
        .cornerRadius(12)
    }
}

// MARK: - 現在地取得ボタン
struct CurrentLocationButton: View {
    @Binding var useCurrentLocation: Bool
    @Binding var locationError: String?
    @EnvironmentObject private var locationManager: LocationManager
    
    var body: some View {
        Button(action: {
            requestCurrentLocation()
        }) {
            HStack {
                if locationManager.isLoading {
                    ProgressView()
                        .frame(width: 16, height: 16)
                        .padding(.trailing, 8)
                } else {
                    Image(systemName: useCurrentLocation ? "location.fill" : "location")
                        .foregroundColor(.blue)
                        .padding(.trailing, 8)
                }
                
                Text(useCurrentLocation ? "現在位置を更新" : "現在位置を使用")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(.white)
                
                Spacer()
            }
            .padding(12)
            .background(Color.blue.opacity(0.2))
            .cornerRadius(12)
        }
        .disabled(locationManager.isLoading)
    }
    
    private func requestCurrentLocation() {
        locationError = nil
        
        if !locationManager.isAuthorized {
            locationManager.requestAuthorization()
        } else {
            useCurrentLocation = true
            locationManager.requestLocation()
        }
    }
}

// MARK: - 主要都市カード
struct MajorCitiesCard: View {
    @Binding var useCurrentLocation: Bool
    @Binding var manualLatitude: Double
    @Binding var manualLongitude: Double
    @EnvironmentObject private var skyViewModel: SkyViewModel
    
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
        ("北京", 39.9042, 116.4074)
    ]
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("主要都市")
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(.white)
                .padding(.horizontal, 4)
            
            LazyVGrid(columns: [
                GridItem(.flexible()),
                GridItem(.flexible())
            ], spacing: 8) {
                ForEach(majorCities, id: \.name) { city in
                    Button(action: {
                        selectCity(city)
                    }) {
                        VStack(spacing: 4) {
                            Text(city.name)
                                .font(.system(size: 11, weight: .medium))
                                .foregroundColor(.white)
                            
                            Text("\(String(format: "%.1f", city.latitude))°N")
                                .font(.system(size: 9))
                                .foregroundColor(.white.opacity(0.7))
                            
                            if !useCurrentLocation &&
                               abs(skyViewModel.location.latitude - city.latitude) < 0.01 &&
                               abs(skyViewModel.location.longitude - city.longitude) < 0.01 {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundColor(.green)
                                    .font(.system(size: 10))
                            }
                        }
                        .padding(8)
                        .background(Color.white.opacity(0.1))
                        .cornerRadius(8)
                    }
                }
            }
        }
    }
    
    private func selectCity(_ city: (name: String, latitude: Double, longitude: Double)) {
        useCurrentLocation = false
        manualLatitude = city.latitude
        manualLongitude = city.longitude
        
        skyViewModel.location = (latitude: city.latitude, longitude: city.longitude)
        skyViewModel.update()
        
        NotificationCenter.default.post(
            name: .locationChanged,
            object: nil,
            userInfo: ["latitude": city.latitude, "longitude": city.longitude]
        )
    }
}

// MARK: - 新しい通知名
extension Notification.Name {
    static let starMagnitudeFilterChanged = Notification.Name("starMagnitudeFilterChanged")
}
