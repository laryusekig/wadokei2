import Foundation
import SwiftUI
import Combine

class SkyViewModel: ObservableObject {
    @Published var currentDate = Date()
    @Published var location = (latitude: 35.6762, longitude: 139.6503) // デフォルトは東京
    @Published var sunEquatorial = (declination: 0.0, rightAscension: 0.0)
    @Published var sunHorizontal = (azimuth: 0.0, altitude: 0.0)
    @Published var moonHorizontal = (azimuth: 0.0, altitude: 0.0)
    @Published var timeOffset: Double = 0.0 // デジタルクラウン用の時間オフセット（時間単位）
    
    // 詳細な星座表示はDetailedSkyViewで処理するため、簡易版は削除
    // @Published var constellations: [Constellation] = []
    // @Published var showConstellations: Bool = true
    
    let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()
    var cancellables = Set<AnyCancellable>()
    
    init() {
        timer
            .sink { [weak self] _ in
                // タイマーによる自動更新は、オフセットが0の時のみ行う
                if self?.timeOffset == 0 {
                    self?.update()
                }
            }
            .store(in: &cancellables)
        
        update() // 初期値を設定
    }
    

    // デジタルクラウンによる時間調整
//    func updateTimeWithOffset() {
//        let offsetSeconds = timeOffset * 3600 // 時間をセカンドに変換
//        let newDate = Date().addingTimeInterval(offsetSeconds)
//        currentDate = newDate
//        update()
//    }
    
    func deg2rad(_ degrees: Double) -> Double {
        return degrees * .pi / 180
    }
    
    func rad2deg(_ radians: Double) -> Double {
        return radians * 180 / .pi
    }
    
    // ★強化★ updateメソッドの更新
      func update() {
          
          // 太陽と月の位置を更新
          updateSunPosition()
          updateMoonPosition()
          
          
          // UIの明示的な更新を促す
          DispatchQueue.main.async { [weak self] in
              self?.objectWillChange.send()
          }
      }
    
    // ★強化★ 太陽位置の更新メソッド
     private func updateSunPosition() {

         
         // 日の出・日の入り時刻を取得
         let sunriseSunset = SunCalcWrapper.shared.getSunTimes(
             date: currentDate,
             latitude: location.latitude,
             longitude: location.longitude
         )
         
         // SunCalcから太陽の位置を取得
         let sunPos = SunCalcWrapper.shared.getSunPosition(
             date: currentDate,
             latitude: location.latitude,
             longitude: location.longitude
         )
         
         // 地平座標に変換（ラジアンから度に変換）
         let newSunHorizontal = (azimuth: sunPos.azimuth * 180 / Double.pi, altitude: sunPos.altitude * 180 / Double.pi)
         
         // 値が変更された場合のみ更新
         if abs(sunHorizontal.azimuth - newSunHorizontal.azimuth) > 0.01 ||
            abs(sunHorizontal.altitude - newSunHorizontal.altitude) > 0.01 {
             sunHorizontal = newSunHorizontal

         }
     }
    
    // ★強化★ 月位置の更新メソッド
     private func updateMoonPosition() {

         
         // 月相情報を取得
         let moonInfo = SunCalcWrapper.shared.getMoonIllumination(date: currentDate)
         
         // SunCalcで月の位置（高度・方位角）を取得
         let moonPos = SunCalcWrapper.shared.getMoonPosition(
             date: currentDate,
             latitude: location.latitude,
             longitude: location.longitude
         )
         
         // 地平座標を更新（ラジアンから度に変換）
         let newMoonHorizontal = (azimuth: moonPos.azimuth * 180 / Double.pi, altitude: moonPos.altitude * 180 / Double.pi)
         
         // 値が変更された場合のみ更新
         if abs(moonHorizontal.azimuth - newMoonHorizontal.azimuth) > 0.01 ||
            abs(moonHorizontal.altitude - newMoonHorizontal.altitude) > 0.01 {
             moonHorizontal = newMoonHorizontal

         }
     }
    
    // ★新規追加★ 強制更新メソッド
    func forceUpdate() {

        update()
        objectWillChange.send()
    }
    
    
    // 地方恒星時の計算
    func getLocalSiderealTime() -> Double {
        let calendar = Calendar.current
        let dayOfYear = calendar.ordinality(of: .day, in: .year, for: currentDate) ?? 1
        let components = calendar.dateComponents([.hour, .minute, .second], from: currentDate)
        let hours = Double(components.hour ?? 0)
        let minutes = Double(components.minute ?? 0)
        let seconds = Double(components.second ?? 0)
        let ut = hours + minutes/60.0 + seconds/3600.0
        
        // 地方恒星時の近似計算
        let jd = 2451545.0 + Double(dayOfYear) - 1 + ut/24.0
        let t = (jd - 2451545.0) / 36525.0
        let theta0 = 280.46061837 + 360.98564736629 * (jd - 2451545.0) +
        0.000387933 * t * t - t * t * t / 38710000.0
        
        // 経度を考慮した地方恒星時
        let lst = (theta0 + location.longitude).truncatingRemainder(dividingBy: 360.0)
        return lst
    }
    
    // 赤道座標から地平座標への変換（標準的な天文学計算）
    func equatorialToHorizontal(dec: Double, ra: Double) -> (azimuth: Double, altitude: Double) {
        let lst = getLocalSiderealTime()
        let ha = lst - ra  // 時角
        
        let lat = deg2rad(location.latitude)
        let decRad = deg2rad(dec)
        let haRad = deg2rad(ha)
        
        // 高度の計算
        let sinAlt = sin(lat) * sin(decRad) + cos(lat) * cos(decRad) * cos(haRad)
        let alt = asin(sinAlt)
        
        // 方位角の計算（天文学標準：北=0°基準）
        let cosA = (sin(decRad) - sin(lat) * sin(alt)) / (cos(lat) * cos(alt))
        var az = acos(max(-1.0, min(1.0, cosA)))
        
        // 方位角の調整（天文学標準座標系）
        if sin(haRad) > 0 {
            az = 2 * .pi - az  // 西側
        }
        // az は既に北=0°基準なので、追加の変換は不要
        
        return (rad2deg(az), rad2deg(alt))
    }
    
    // 地平座標をビュー上の位置に変換（天文学標準座標系）
    func horizontalToPolar(azimuth: Double, altitude: Double, viewRadius: CGFloat) -> CGPoint {
        // 視野の中心は天頂（高度90度）
        let radius = CGFloat((90 - altitude) / 90) * viewRadius
        
        // ★修正★ 天文学標準の座標系：北=0°、東=90°、南=180°、西=270°
        // SunCalcと同じ座標系を使用
        let angle = CGFloat(azimuth * .pi / 180)
        
        let x = viewRadius + radius * sin(angle)
        let y = viewRadius - radius * cos(angle)
        
        return CGPoint(x: x, y: y)
    }
}
    
// 簡易星座データ関連のコードは削除
// - Star構造体
// - ConstellationLine構造体
// - Constellation構造体
// - initializeConstellations()関数
// これらは StarModels.swift と DetailedSkyView で処理される
