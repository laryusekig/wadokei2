// ExpandedSkyView.swift - 拡大スカイビュー専用画面

import SwiftUI

// MARK: - 拡大スカイビュー画面
struct ExpandedSkyView: View {
    @EnvironmentObject private var timeManager: TimeManager
    @EnvironmentObject private var skyViewModel: SkyViewModel
    @State private var showingSettings = false
    
    var body: some View {
        GeometryReader { geometry in
            let viewSize = min(geometry.size.width, geometry.size.height)
            
            ZStack {
                // 背景
                Color.black
                    .edgesIgnoringSafeArea(.all)
                
                // 節気による背景色（薄く）
                timeManager.currentSolarTermBackgroundColor
                    .opacity(0.1)
                    .edgesIgnoringSafeArea(.all)
                
                VStack(spacing: 0) {
                    // 上部の情報表示
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(timeManager.currentSolarTerm)
                                .font(.system(size: 16, weight: .medium))
                                .foregroundColor(.white)
                            
                            Text(timeManager.moonPhaseName)
                                .font(.system(size: 14))
                                .foregroundColor(.white.opacity(0.8))
                        }
                        
                        Spacer()
                        
                        VStack(alignment: .trailing, spacing: 2) {
                            if timeManager.isManualAdjusting {
                                Text(getManualAdjustmentDateString())
                                    .font(.system(size: 14))
                                    .foregroundColor(.cyan)
                            } else {
                                Text(getCurrentDateTimeString())
                                    .font(.system(size: 14))
                                    .foregroundColor(.white.opacity(0.7))
                            }
                            
                            Text(getCurrentLocationName())
                                .font(.system(size: 12))
                                .foregroundColor(.white.opacity(0.6))
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 10)
                    
                    Spacer(minLength: 10)
                    
                    // メインの拡大スカイビュー
                    ZStack {
                        // 詳細な星座表示
                        DetailedSkyView()
                            .frame(width: viewSize * 0.85, height: viewSize * 0.85)
                            .environmentObject(skyViewModel)
                        
                        // 太陽の軌道線（薄く表示）
                        SunPathView(size: viewSize * 0.85)
                            .environmentObject(timeManager)
                            .environmentObject(skyViewModel)
                            .opacity(0.3)
                        
                        // 月の軌道線（薄く表示）
                        MoonPathView(size: viewSize * 0.85)
                            .environmentObject(timeManager)
                            .environmentObject(skyViewModel)
                            .opacity(0.2)
                        
                        // 方位表示
                        CompassView(size: viewSize * 0.85)
                    }
                    
                    Spacer(minLength: 10)
                    
                    // 下部の太陽・月情報
                    HStack(spacing: 30) {
                        // 太陽情報
                        VStack(spacing: 4) {
                            HStack {
                                Image("sun")
                                    .resizable()
                                    .frame(width: 16, height: 16)
                                Text("太陽")
                                    .font(.system(size: 14, weight: .medium))
                                    .foregroundColor(.yellow)
                            }
                            
                            Text("高度: \(String(format: "%.1f", skyViewModel.sunHorizontal.altitude))°")
                                .font(.system(size: 12))
                                .foregroundColor(.white.opacity(0.8))
                            
                            Text("方位: \(String(format: "%.1f", skyViewModel.sunHorizontal.azimuth))°")
                                .font(.system(size: 12))
                                .foregroundColor(.white.opacity(0.8))
                            
                            Text("\(timeManager.sunriseTimeString) - \(timeManager.sunsetTimeString)")
                                .font(.system(size: 10))
                                .foregroundColor(.white.opacity(0.6))
                        }
                        
                        // 月情報
                        VStack(spacing: 4) {
                            HStack {
                                Image("moon")
                                    .resizable()
                                    .frame(width: 16, height: 16)
                                Text("月")
                                    .font(.system(size: 14, weight: .medium))
                                    .foregroundColor(.blue.opacity(0.8))
                            }
                            
                            Text("高度: \(String(format: "%.1f", skyViewModel.moonHorizontal.altitude))°")
                                .font(.system(size: 12))
                                .foregroundColor(.white.opacity(0.8))
                            
                            Text("方位: \(String(format: "%.1f", skyViewModel.moonHorizontal.azimuth))°")
                                .font(.system(size: 12))
                                .foregroundColor(.white.opacity(0.8))
                            
                            Text(timeManager.moonAgeString)
                                .font(.system(size: 10))
                                .foregroundColor(.white.opacity(0.6))
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 15)
                }
            }
        }
        .onTapGesture {
            // 設定画面を表示
            showingSettings = true
        }
        .sheet(isPresented: $showingSettings) {
            SettingsView(skyViewModel: skyViewModel)
        }
    }
    
    // 手動調整中の日付表示
    private func getManualAdjustmentDateString() -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd HH:mm"
        return formatter.string(from: timeManager.currentDate)
    }
    
    // 現在日時の表示
    private func getCurrentDateTimeString() -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd HH:mm"
        return formatter.string(from: Date())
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

// MARK: - 太陽の軌道線表示
struct SunPathView: View {
    @EnvironmentObject private var timeManager: TimeManager
    @EnvironmentObject private var skyViewModel: SkyViewModel
    let size: CGFloat
    
    var body: some View {
        ZStack {
            // 太陽の軌道を描画（簡易版）
            ForEach(0..<24, id: \.self) { hour in
                let calendar = Calendar.current
                let baseDate = timeManager.currentDate
                
                if let hourDate = calendar.date(bySettingHour: hour, minute: 0, second: 0, of: baseDate) {
                    let sunPos = SunCalcWrapper.shared.getSunPosition(
                        date: hourDate,
                        latitude: skyViewModel.location.latitude,
                        longitude: skyViewModel.location.longitude
                    )
                    
                    let altitude = sunPos.altitude * 180 / Double.pi
                    let azimuth = sunPos.azimuth * 180 / Double.pi
                    
                    if altitude > -5 { // 地平線付近まで表示
                        let viewRadius = size / 2
                        let position = skyViewModel.horizontalToPolar(
                            azimuth: azimuth,
                            altitude: altitude,
                            viewRadius: viewRadius
                        )
                        
                        Circle()
                            .fill(Color.yellow)
                            .frame(width: 2, height: 2)
                            .position(position)
                    }
                }
            }
        }
    }
}

// MARK: - 月の軌道線表示
struct MoonPathView: View {
    @EnvironmentObject private var timeManager: TimeManager
    @EnvironmentObject private var skyViewModel: SkyViewModel
    let size: CGFloat
    
    var body: some View {
        ZStack {
            // 月の軌道を描画（簡易版）
            ForEach(0..<24, id: \.self) { hour in
                let calendar = Calendar.current
                let baseDate = timeManager.currentDate
                
                if let hourDate = calendar.date(bySettingHour: hour, minute: 0, second: 0, of: baseDate) {
                    let moonPos = SunCalcWrapper.shared.getMoonPosition(
                        date: hourDate,
                        latitude: skyViewModel.location.latitude,
                        longitude: skyViewModel.location.longitude
                    )
                    
                    let altitude = moonPos.altitude * 180 / Double.pi
                    let azimuth = moonPos.azimuth * 180 / Double.pi
                    
                    if altitude > -5 { // 地平線付近まで表示
                        let viewRadius = size / 2
                        let position = skyViewModel.horizontalToPolar(
                            azimuth: azimuth,
                            altitude: altitude,
                            viewRadius: viewRadius
                        )
                        
                        Circle()
                            .fill(Color.blue.opacity(0.7))
                            .frame(width: 2, height: 2)
                            .position(position)
                    }
                }
            }
        }
    }
}

// MARK: - 方位表示
struct CompassView: View {
    let size: CGFloat
    
    var body: some View {
        ZStack {
            let viewRadius = size / 2
            
            // 方位文字を表示

        }
    }
}
