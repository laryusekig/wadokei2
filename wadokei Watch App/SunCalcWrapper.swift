import Foundation
import SunCalc

/// Timac/SunCalcライブラリを使用するためのラッパークラス
class SunCalcWrapper {
    // シングルトンインスタンス
    static let shared = SunCalcWrapper()
    
    // 初期化
    private init() {}
    
    /// 指定された日付と位置の日の出・日の入り時刻を取得
    /// - Parameters:
    ///   - date: 計算する日付
    ///   - latitude: 位置の緯度
    ///   - longitude: 位置の経度
    /// - Returns: 日の出・日の入り時刻を時間と分のタプルとDateオブジェクトで返す
    ///
    ///
    ///
    func getSunTimes(date: Date, latitude: Double, longitude: Double) -> (sunrise: (hour: Int, minute: Int), sunset: (hour: Int, minute: Int), sunriseDate: Date?, sunsetDate: Date?) {
        // Timac/SunCalcを使用して日の出・日の入り時刻を計算
        let sunCalc = SunCalc.getTimes(date: date, latitude: latitude, longitude: longitude)
        
        // 日の出時刻を取得
        var sunriseHour = 6
        var sunriseMinute = 0
        var sunriseDate: Date? = nil
        
        if let sunrise = sunCalc.sunrise {
            let calendar = Calendar.current
            let components = calendar.dateComponents([.hour, .minute], from: sunrise)
            sunriseHour = components.hour ?? 6
            sunriseMinute = components.minute ?? 0
            sunriseDate = sunrise
        }
        
        // 日の入り時刻を取得
        var sunsetHour = 18
        var sunsetMinute = 0
        var sunsetDate: Date? = nil
        
        if let sunset = sunCalc.sunset {
            let calendar = Calendar.current
            let components = calendar.dateComponents([.hour, .minute], from: sunset)
            sunsetHour = components.hour ?? 18
            sunsetMinute = components.minute ?? 0
            sunsetDate = sunset
        }
        
        return ((sunriseHour, sunriseMinute), (sunsetHour, sunsetMinute), sunriseDate, sunsetDate)
    }
    
    /// 現在の太陽光の時間帯を取得
    /// - Parameters:
    ///   - date: 計算する日付
    ///   - latitude: 位置の緯度
    ///   - longitude: 位置の経度
    /// - Returns: 現在の太陽光の時間帯
    func getCurrentSunlightPeriod(date: Date, latitude: Double, longitude: Double) -> String {
        // SunCalcを使用して太陽の時間帯を計算
        let sunTimes = SunCalc.getTimes(date: date, latitude: latitude, longitude: longitude)
        
        // 現在の時間がどの時間帯に属するか判定
        if date < sunTimes.nightEnd ?? Date.distantFuture {
            return "night" // 深夜
        } else if date < sunTimes.nauticalDawn ?? Date.distantFuture {
            return "nightEnd" // 夜明け前
        } else if date < sunTimes.dawn ?? Date.distantFuture {
            return "nauticalDawn" // 航海薄明
        } else if date < sunTimes.sunrise ?? Date.distantFuture {
            return "dawn" // 夜明け
        } else if date < sunTimes.sunriseEnd ?? Date.distantFuture {
            return "sunrise" // 日の出
        } else if date < sunTimes.goldenHourEnd ?? Date.distantFuture {
            return "goldenHourMorning" // 朝のゴールデンアワー
        } else if date < sunTimes.solarNoon ?? Date.distantFuture {
            return "morning" // 午前
        } else if date < sunTimes.goldenHour ?? Date.distantFuture {
            return "afternoon" // 午後
        } else if date < sunTimes.sunset ?? Date.distantFuture {
            return "goldenHourEvening" // 夕方のゴールデンアワー
        } else if date < sunTimes.dusk ?? Date.distantFuture {
            return "sunset" // 日没
        } else if date < sunTimes.nauticalDusk ?? Date.distantFuture {
            return "dusk" // 薄暮
        } else if date < sunTimes.night ?? Date.distantFuture {
            return "nauticalDusk" // 航海薄暮
        } else {
            return "night" // 夜
        }
    }
    
    /// 月相情報を取得
    /// - Parameter date: 計算する日付
    /// - Returns: 月相情報（輝き割合、位相、角度、満ち欠け）
    func getMoonIllumination(date: Date) -> (phase: Double, angle: Double, isWaxing: Bool) {
        // Timac/SunCalcを使用して月の輝き割合を取得
        let fraction = SunCalc.getMoonIllumination(timeAndDate: date)
        
        // 月齢を取得（0～29.53日）
        let moonAge = calculateMoonAge(date: date)
        
        // 月齢から位相を計算（0～1の範囲）
        let phase = moonAge / 29.53
        
        // 月が満ちているか欠けているかを判断（月齢14.765日が満月）
        let isWaxing = moonAge < 14.765
        
        // 角度（ラジアン）- 満ちているときは負、欠けているときは正
        let angle = isWaxing
            ? -Double.pi * (moonAge / 14.765)
            : Double.pi * ((moonAge - 14.765) / 14.765)
        
        return (phase, angle, isWaxing)
    }
    
    /// 月齢を計算（0～29.53日）
    /// - Parameter date: 計算する日付
    /// - Returns: 月齢（日数）

    func calculateMoonAge(date: Date) -> Double {
        // Timac/SunCalcのgetMoonIlluminationを使用して月齢を計算
        let illuminationFraction = SunCalc.getMoonIllumination(timeAndDate: date)
        
        // 朔望月（約29.53日）をかけて月齢に変換
        let lunarCycle = 29.53
        let moonAge = illuminationFraction.phase * lunarCycle
        

        
        return moonAge
    }
    
    /// 月の位置を取得
    /// - Parameters:
    ///   - date: 計算する日付
    ///   - latitude: 位置の緯度
    ///   - longitude: 位置の経度
    /// - Returns: 月の高度と方位角（ラジアン）
    func getMoonPosition(date: Date, latitude: Double, longitude: Double) -> (altitude: Double, azimuth: Double) {
        // Timac/SunCalcを使用して月の位置を計算
        let moonPosition = SunCalc.getMoonPosition(timeAndDate: date, latitude: latitude, longitude: longitude)
        
        // ★修正★ SunCalcの方位角は既に北=0°基準の標準的な天文学座標系
        // 追加の変換は不要（以前の変換を削除）
        return (moonPosition.altitude, moonPosition.azimuth)
    }

    /// 太陽の位置を取得
    /// - Parameters:
    ///   - date: 計算する日付
    ///   - latitude: 位置の緯度
    ///   - longitude: 位置の経度
    /// - Returns: 太陽の高度と方位角（ラジアン）、距離（km）
    func getSunPosition(date: Date, latitude: Double, longitude: Double) -> (altitude: Double, azimuth: Double, distance: Double) {
        // Timac/SunCalcを使用して太陽の位置を計算
        let sunPosition = SunCalc.getSunPosition(timeAndDate: date, latitude: latitude, longitude: longitude)
        
        // ★修正★ SunCalcの方位角は既に北=0°基準の標準的な天文学座標系
        // 追加の変換は不要（以前の変換を削除）
        
        // SunCalcでは距離は提供されていないため、平均距離を使用
        let distance = 149600000.0 // 太陽までの平均距離（km）
        
        return (sunPosition.altitude, sunPosition.azimuth, distance)
    }
    
    /// 月の出と入りの時刻を取得
    /// - Parameters:
    ///   - date: 計算する日付
    ///   - latitude: 位置の緯度
    ///   - longitude: 位置の経度
    /// - Returns: 月の出時刻と入り時刻（時間と分のタプル）、または存在しない場合はnil
    func getMoonTimes(date: Date, latitude: Double, longitude: Double) -> (moonrise: (hour: Int, minute: Int)?, moonset: (hour: Int, minute: Int)?) {
        // Timac/SunCalcを使用して月の出入り時刻を計算
        let moonTimes = SunCalc.getMoonTimes(date: date, latitude: latitude, longitude: longitude)
        
        // 月の出時刻を取得
        var moonriseResult: (hour: Int, minute: Int)? = nil
        if let moonrise = moonTimes.rise {
            let calendar = Calendar.current
            let components = calendar.dateComponents([.hour, .minute], from: moonrise)
            moonriseResult = (components.hour ?? 0, components.minute ?? 0)
        }
        
        // 月の入り時刻を取得
        var moonsetResult: (hour: Int, minute: Int)? = nil
        if let moonset = moonTimes.set {
            let calendar = Calendar.current
            let components = calendar.dateComponents([.hour, .minute], from: moonset)
            moonsetResult = (components.hour ?? 0, components.minute ?? 0)
        }
        
        return (moonriseResult, moonsetResult)
    }
}
