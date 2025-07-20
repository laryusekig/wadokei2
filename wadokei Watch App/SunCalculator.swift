import Foundation

// 太陽の日の出・日の入り時刻を計算するためのヘルパークラス
class SunCalculator {
    // 緯度、経度、日付から日の出・日の入り時刻を計算
    static func calculateSunriseSunset(
        latitude: Double,
        longitude: Double,
        date: Date
    ) -> (sunrise: (hour: Int, minute: Int), sunset: (hour: Int, minute: Int)) {
        
        // 日付から年、月、日を取得
        let calendar = Calendar.current
        let components = calendar.dateComponents([.year, .month, .day], from: date)
        
        guard let year = components.year,
              let month = components.month,
              let day = components.day else {
            // デフォルト値を返す（エラー時）
            return ((6, 0), (18, 0))
        }
        
        // 1. 通算日（1月1日を1日目として計算）
        let n1 = floor(275 * Double(month) / 9)
        let n2 = floor(Double(month + 9) / 12)
        let n3 = (1 + floor((Double(year) - 4 * floor(Double(year) / 4) + 2) / 3))
        let n = n1 - (n2 * n3) + Double(day) - 30
        
        // 2. 経度補正 - 地方平均時と標準時の差を計算
        let lngHour = longitude / 15.0
        
        // 3. 日の出のためのおおよその時間（小数部分）を計算
        let tRise = n + ((6.0 - lngHour) / 24.0)
        
        // 4. 日の入りのためのおおよその時間（小数部分）を計算
        let tSet = n + ((18.0 - lngHour) / 24.0)
        
        // 5. 太陽の平均近点角を計算
        let mRise = (0.9856 * tRise) - 3.289
        let mSet = (0.9856 * tSet) - 3.289
        
        // 6. 太陽の黄経を計算
        func calculateSunTrueLongitude(_ m: Double) -> Double {
            var l = m + (1.916 * sin(m.degreesToRadians)) + (0.020 * sin(2 * m.degreesToRadians)) + 282.634
            // 0-360度の範囲に調整
            while l >= 360.0 {
                l -= 360.0
            }
            while l < 0.0 {
                l += 360.0
            }
            return l
        }
        
        let lRise = calculateSunTrueLongitude(mRise)
        let lSet = calculateSunTrueLongitude(mSet)
        
        // 7. 太陽の赤経を計算
        func calculateSunRightAscension(_ l: Double) -> Double {
            var ra = atan(0.91764 * tan(l.degreesToRadians)).radiansToDegrees
            // 同じ象限に調整
            let lQuadrant = floor(l / 90.0) * 90.0
            let raQuadrant = floor(ra / 90.0) * 90.0
            ra = ra + (lQuadrant - raQuadrant)
            // 24時間形式に変換
            ra = ra / 15.0
            return ra
        }
        
        let raRise = calculateSunRightAscension(lRise)
        let raSet = calculateSunRightAscension(lSet)
        
        // 8. 太陽の赤緯を計算
        func calculateSunDeclination(_ l: Double) -> Double {
            let sinDec = 0.39782 * sin(l.degreesToRadians)
            return asin(sinDec).radiansToDegrees
        }
        
        let decRise = calculateSunDeclination(lRise)
        let decSet = calculateSunDeclination(lSet)
        
        // 9. 観測者の時角を計算
        let latitudeRad = latitude.degreesToRadians
        
        func calculateLocalHourAngle(_ dec: Double, forRise: Bool) -> Double {
            let cosH = (sin((-0.83).degreesToRadians) - (sin(latitudeRad) * sin(dec.degreesToRadians))) /
                       (cos(latitudeRad) * cos(dec.degreesToRadians))
            
            // 極域では日の出/日の入りが発生しない場合がある
            if cosH > 1.0 {
                // 極夜 - 日の出が起きない
                return forRise ? 0 : 12
            }
            if cosH < -1.0 {
                // 白夜 - 日の入りが起きない
                return forRise ? 12 : 0
            }
            
            // 安全対策：cosHが±1の範囲内にあることを確認
            let secureH = acos(max(-0.99999, min(0.99999, cosH))).radiansToDegrees
            return forRise ? 360.0 - secureH : secureH
            
//            let h = acos(cosH).radiansToDegrees
//            return forRise ? 360.0 - h : h
        }
        
        let hRise = calculateLocalHourAngle(decRise, forRise: true)
        let hSet = calculateLocalHourAngle(decSet, forRise: false)
        
        // 10. ローカル平均時での日の出・日の入り時刻を計算
        let tLocalRise = (hRise / 15.0) + raRise - (0.06571 * tRise) - 6.622
        let tLocalSet = (hSet / 15.0) + raSet - (0.06571 * tSet) - 6.622
        
        // 11. UTCでの日の出・日の入り時刻を調整
        var utcRise = tLocalRise - lngHour
        var utcSet = tLocalSet - lngHour
        
        // 0-24時間の範囲に調整
        while utcRise < 0.0 {
            utcRise += 24.0
        }
        while utcRise >= 24.0 {
            utcRise -= 24.0
        }
        
        while utcSet < 0.0 {
            utcSet += 24.0
        }
        while utcSet >= 24.0 {
            utcSet -= 24.0
        }
        
        // タイムゾーンの調整
        let timeZoneOffset = Double(TimeZone.current.secondsFromGMT()) / 3600.0
        var localRise = utcRise + timeZoneOffset
        var localSet = utcSet + timeZoneOffset
        
        // 0-24時間の範囲に調整
        if localRise >= 24.0 { localRise -= 24.0 }
        if localRise < 0.0 { localRise += 24.0 }
        if localSet >= 24.0 { localSet -= 24.0 }
        if localSet < 0.0 { localSet += 24.0 }
        
        // 時間と分に分割
        let sunriseHour = Int(localRise)
        let sunriseMinute = Int((localRise - Double(sunriseHour)) * 60.0)
        
        let sunsetHour = Int(localSet)
        let sunsetMinute = Int((localSet - Double(sunsetHour)) * 60.0)
        
        return ((sunriseHour, sunriseMinute), (sunsetHour, sunsetMinute))
    }
}

// MARK: - 角度変換拡張
extension Double {
    var degreesToRadians: Double {
        return self * .pi / 180.0
    }
    
    var radiansToDegrees: Double {
        return self * 180.0 / .pi
    }
}
