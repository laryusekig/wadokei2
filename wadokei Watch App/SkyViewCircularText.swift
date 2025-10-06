// SkyViewCircularText.swift - 星空画面専用円周テキスト表示

import SwiftUI

// MARK: - 星空画面専用円周テキスト表示
struct SkyViewCircularText: View {
    @EnvironmentObject private var timeManager: TimeManager
    @EnvironmentObject private var skyViewModel: SkyViewModel
    let size: CGFloat
    
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                // 月齢表示（上左部）
                SkyCircularText(
                    text: getMoonAgeString() ,
                    radius: size * 0.58,
                    startAngle: 260, // 上部から開始
                    size: size,
                    fontSize: size * 0.040,
                    color: timeManager.isManualAdjusting ? .cyan : .white.opacity(0.9)
                )
                
                // 月齢表示（上右部）
                SkyCircularText(
                    text: getMoonPhaseString() ,
                    radius: size * 0.58,
                    startAngle: 300, // 上部から開始
                    size: size,
                    fontSize: size * 0.040,
                    color: timeManager.isManualAdjusting ? .cyan : .white.opacity(0.9)
                )
                
                // 月名表示（上右側）
                
                // 手動調整中/現在時の表示（下部）

                let dateColor = timeManager.isManualAdjusting ?
                    Color.cyan : Color.white.opacity(0.7)
                
                
                // 日時表示（下部）
                SkyCircularText(
                    text: getDateTimeString(),
                    radius: size * 0.58,
                    startAngle: 80, // 下部から開始
                    size: size,
                    fontSize: size * 0.050,
                    color: .blue.opacity(0.9)
                )
                
                // 地名表示（左側）
                SkyCircularText(
                    text: getLocationString(),
                    radius: size * 0.58,
                    startAngle: 190, // 左側から開始
                    size: size,
                    fontSize: size * 0.050,
                    color: .purple.opacity(0.8)
                )
            }
        }
    }
    
    // MARK: - テキスト生成メソッド
    
    /// 日時文字列を取得
    private func getDateTimeString() -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MM/dd HH:mm"
        return formatter.string(from: timeManager.currentDate)
    }
    
    /// 観測地文字列を取得
    private func getLocationString() -> String {
        let lat = skyViewModel.location.latitude
        let lng = skyViewModel.location.longitude
        
        // 主要都市名を確認
        let cityName = getCityName(lat: lat, lng: lng)
        if !cityName.isEmpty {
            return cityName
        }
        
        // 都市名がない場合は座標表示
        return String(format: "%.1f°N %.1f°E", lat, abs(lng))
    }
    
    /// 月齢文字列を取得
    private func getMoonAgeString() -> String {
        let moonAge = timeManager.calculateMoonAge()
        return String(format: "月齢 %.1f", moonAge)
    }
    
    /// 月相名文字列を取得
    private func getMoonPhaseString() -> String {
        return timeManager.moonPhaseName
    }
    
    /// 都市名を取得
    private func getCityName(lat: Double, lng: Double) -> String {
        let majorCities: [(name: String, latitude: Double, longitude: Double)] = [
            ("東京", 35.6762, 139.6503),
            ("大阪", 34.6937, 135.5023),
            ("名古屋", 35.1815, 136.9066),
            ("札幌", 43.0618, 141.3545),
            ("福岡", 33.5902, 130.4017),
            ("那覇", 26.2124, 127.6809),
            ("NY", 40.7128, -74.0060),
            ("London", 51.5074, -0.1278),
            ("Paris", 48.8566, 2.3522),
            ("Beijing", 39.9042, 116.4074),
            ("Sydney", -33.8688, 151.2093),
            ("Cairo", 30.0444, 31.2357)
        ]
        
        for city in majorCities {
            if abs(lat - city.latitude) < 0.5 && abs(lng - city.longitude) < 0.5 {
                return city.name
            }
        }
        
        return ""
    }
}

// MARK: - 星空画面専用円周テキストコンポーネント
struct SkyCircularText: View {
    let text: String
    let radius: CGFloat
    let startAngle: Double // 度数法
    let size: CGFloat
    let fontSize: CGFloat
    let color: Color
    
    var body: some View {
        ZStack {
            ForEach(Array(text.enumerated()), id: \.offset) { index, character in
                // 各文字の角度を計算
                let charAngle = startAngle + (Double(index) * characterSpacing)
                let angleRad = charAngle * .pi / 180
                
                // ★修正★ 文字の位置を計算（中心基準）
                let centerX = size / 2
                let centerY = size / 2
                let x = centerX + radius * cos(angleRad)
                let y = centerY + radius * sin(angleRad)
                
                Text(String(character))
                    .font(.system(size: fontSize, weight: .medium, design: .rounded))
                    .foregroundColor(color)
                    .rotationEffect(.degrees(charAngle + 90)) // 円の接線方向に回転
                    .position(x: x, y: y)
            }
        }
        .frame(width: size, height: size) // ★追加★ フレームサイズを明示的に設定
    }
    
    // 文字間隔（度数）
    private var characterSpacing: Double {
        // テキストの長さに応じて文字間隔を調整
        let baseSpacing = 8.0 // 基本間隔（少し広めに設定）
        let lengthAdjustment = max(1.0, Double(text.count) / 8.0) // 長いテキストは間隔を狭める
        return baseSpacing / lengthAdjustment
    }
}

// MARK: - 星空画面専用下向き円周テキスト（月齢表示用）
struct SkyCircularTextDown: View {
    let text: String
    let radius: CGFloat
    let startAngle: Double // 度数法
    let size: CGFloat
    let fontSize: CGFloat
    let color: Color
    
    var body: some View {
        ZStack {
            ForEach(Array(text.enumerated()), id: \.offset) { index, character in
                // 各文字の角度を計算（逆方向）
                let charAngle = startAngle - (Double(index) * characterSpacing)
                let angleRad = charAngle * .pi / 180
                
                // ★修正★ 文字の位置を計算（中心基準）
                let centerX = size / 2
                let centerY = size / 2
                let x = centerX + radius * cos(angleRad)
                let y = centerY + radius * sin(angleRad)
                
                Text(String(character))
                    .font(.system(size: fontSize, weight: .medium, design: .rounded))
                    .foregroundColor(color)
                    .rotationEffect(.degrees(charAngle - 90)) // 円の接線方向に回転（内向き）
                    .position(x: x, y: y)
            }
        }
        .frame(width: size, height: size) // ★追加★ フレームサイズを明示的に設定
    }
    
    // 文字間隔（度数）
    private var characterSpacing: Double {
        let baseSpacing = 6.0
        let lengthAdjustment = max(1.0, Double(text.count) / 8.0)
        return baseSpacing / lengthAdjustment
    }
}

// MARK: - 改良版星空画面円周テキスト表示（読みやすさ重視）
struct ImprovedSkyViewCircularText: View {
    @EnvironmentObject private var timeManager: TimeManager
    @EnvironmentObject private var skyViewModel: SkyViewModel
    let size: CGFloat
    
    var body: some View {
        // ★修正★ GeometryReaderを使わずに直接ZStackで配置
        ZStack {
            // 月齢表示（上部） - 通常方向
            SkyCircularText(
                text: getMoonAgeString(),
                radius: size * 0.53,
                startAngle: 220, // 上部左寄りから開始
                size: size,
                fontSize: size * 0.050,
                color: timeManager.isManualAdjusting ? .cyan : .white.opacity(0.9)
            )
            
            // 北表示（上部） - 通常方向
            SkyCircularText(
                text: "N",
                radius: size * 0.43,
                startAngle: 90, // 上部左寄りから開始
                size: size,
                fontSize: size * 0.060,
                color:timeManager.isManualAdjusting ? .cyan : .red.opacity(0.9)
            )
            
            // 北表示（上部） - 通常方向
            SkyCircularText(
                text: "E",
                radius: size * 0.43,
                startAngle: 180, // 上部左寄りから開始
                size: size,
                fontSize: size * 0.060,
                color:timeManager.isManualAdjusting ? .cyan : .red.opacity(0.9)
            )
            
            // 北表示（上部） - 通常方向
            SkyCircularText(
                text: "S",
                radius: size * 0.43,
                startAngle: 270, // 上部左寄りから開始
                size: size,
                fontSize: size * 0.060,
                color:timeManager.isManualAdjusting ? .cyan : .red.opacity(0.9)
            )
            
            // 北表示（上部） - 通常方向
            SkyCircularText(
                text: "W",
                radius: size * 0.43,
                startAngle: 0, // 上部左寄りから開始
                size: size,
                fontSize: size * 0.060,
                color:timeManager.isManualAdjusting ? .cyan : .red.opacity(0.9)
            )
            
            // 月名表示（上部） - 通常方向
            SkyCircularText(
                text: getMoonPhaseString(),
                radius: size * 0.53,
                startAngle: 300, // 上部右寄りから開始
                size: size,
                fontSize: size * 0.050,
                color: timeManager.isManualAdjusting ? .cyan : .white.opacity(0.9)
            )
            

            // 地名表示（下部左） - 下向き
            SkyCircularTextDown(
                text: getLocationString(),
                radius: size * 0.53,
                startAngle: 140, // 下部左寄りから開始
                size: size,
                fontSize: size * 0.045,
                color: .white.opacity(0.9)
            )
            
            // 手動調整中/現在時の表示（下部）

            let dateColor = timeManager.isManualAdjusting ?
                Color.cyan : Color.white.opacity(0.9)
            
            // 日時表示（下部右） - 下向き
            SkyCircularTextDown(
                text: getDateTimeString(),
                radius: size * 0.53,
                startAngle: 110, // 下部右寄りから開始
                size: size,
                fontSize: size * 0.050,
                color: dateColor //.white.opacity(0.9)
            )
            

            
        }
        .frame(width: size, height: size) // ★修正★ 明示的なフレーム設定
        
        
    }
    
    // MARK: - テキスト生成メソッド
    
    /// 日時文字列を取得
    private func getDateTimeString() -> String {
        let formatter = DateFormatter()
        if timeManager.isManualAdjusting {
            formatter.dateFormat = "MM/dd HH:mm"
        } else {
            formatter.dateFormat = "MM/dd HH:mm"
        }
        return formatter.string(from: timeManager.currentDate)
    }
    
    /// 観測地文字列を取得
    private func getLocationString() -> String {
        let lat = skyViewModel.location.latitude
        let lng = skyViewModel.location.longitude
        
        // 主要都市名を確認
        let cityName = getCityName(lat: lat, lng: lng)
        if !cityName.isEmpty {
            return cityName
        }
        
        // 都市名がない場合は座標表示
        let latStr = String(format: "%.1f°%@", abs(lat), lat >= 0 ? "N" : "S")
        let lngStr = String(format: "%.1f°%@", abs(lng), lng >= 0 ? "E" : "W")
        return "\(latStr) \(lngStr)"
    }
    
    /// 月齢文字列を取得
    private func getMoonAgeString() -> String {
        let moonAge = timeManager.calculateMoonAge()
        return String(format: "月齢 %.1f", moonAge)
    }
    
    /// 月相名文字列を取得
    private func getMoonPhaseString() -> String {
        return timeManager.moonPhaseName
    }
    
    /// 都市名を取得
    private func getCityName(lat: Double, lng: Double) -> String {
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
            ("カイロ", 30.0444, 31.2357)
        ]
        
        for city in majorCities {
            if abs(lat - city.latitude) < 0.3 && abs(lng - city.longitude) < 0.3 {
                return city.name
            }
        }
        
        return ""
    }
}

// MARK: - SkyViewCircularTextの使用（デフォルト実装）
extension SkyViewCircularText {
    // デフォルトでは改良版を使用
    static func create(size: CGFloat) -> some View {
        return ImprovedSkyViewCircularText(size: size)
    }
}
