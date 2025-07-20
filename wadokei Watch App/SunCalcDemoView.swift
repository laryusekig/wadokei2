import SwiftUI
import SunCalc

/// Timac/SunCalcライブラリの使用例を示すデモビュー
struct SunCalcDemoView: View {
    @State private var sunriseTime: String = "読み込み中..."
    @State private var sunsetTime: String = "読み込み中..."
    @State private var moonPhase: String = "読み込み中..."
    @State private var moonAge: String = "読み込み中..."
    @State private var sunPosition: String = "読み込み中..."
    @State private var moonPosition: String = "読み込み中..."
    @State private var moonIllumination: String = "読み込み中..."
    @State private var moonTimes: String = "読み込み中..."
    @State private var daytimeHiritu: Double = 10
    
    // 東京の座標
    private let latitude: Double = 40.46
    private let longitude: Double = 73.90
    
    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                Text("Timac/SunCalcデモ")
                    .font(.headline)
                    .padding(.top, 3)
                
                Group {
                    Text("daytime: \(daytimeHiritu)")
                    Text("太陽の位置: \(sunPosition)")
                    Text("月の位置: \(moonPosition)")
                    Text("日の出: \(sunriseTime)")
                    Text("日の入り: \(sunsetTime)")
                    Text("月齢: \(moonAge)")
                    Text("月の輝き: \(moonIllumination)")
                    Text("月の出入り: \(moonTimes)")
                    Text("月相: \(moonPhase)")
                }
                .font(.body)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal)
                
                Button("データを更新") {
                    updateAstronomicalData()
                }
                .padding()
                .background(Color.blue)
                .foregroundColor(.white)
                .cornerRadius(8)
            }
            .padding()
        }
        .onAppear {
            updateAstronomicalData()
        }
    }
    
    /// Timac/SunCalcを使用して天文データを更新
    private func updateAstronomicalData() {
        // 現在の日時
        let now = Date()
        
        // 日の出・日の入り時刻を計算
        let sunTimes = SunCalc.getTimes(date: now, latitude: latitude, longitude: longitude)
        
        let hinode = sunTimes.sunrise
        let hinoiri = sunTimes.sunset
        

        
        // 日の出時刻をフォーマット
        if let sunrise = sunTimes.sunrise {
            sunriseTime = formatTime(sunrise)
        } else {
            sunriseTime = "この位置では計算できません"
        }
        
        // 日の入り時刻をフォーマット
        if let sunset = sunTimes.sunset {
            sunsetTime = formatTime(sunset)
        } else {
            sunsetTime = "この位置では計算できません"
        }
        
           

            
         
        // 月齢の計算（直接SunCalcから取得）
        let illumination = SunCalc.getMoonIllumination(timeAndDate: now)
        let moonAgeValue = illumination.phase * 29.53 // 朔望月の日数をかけて月齢に変換
        moonAge = String(format: "%.1f日", moonAgeValue)
        
        // 月相名を取得
        moonPhase = getMoonPhaseName(moonAgeValue)
        
        // 月の輝き割合を取得
        moonIllumination = String(format: "%.1f%%", illumination.fraction * 100)
        
        // 太陽の位置を計算
        let sunPos = SunCalc.getSunPosition(timeAndDate: now, latitude: latitude, longitude: longitude)
        
        let normalizedSunAzimuth = (sunPos.azimuth + Double.pi).truncatingRemainder(dividingBy: 2 * Double.pi)
        
        // 太陽の位置を文字列に変換（度に変換）
        sunPosition = String(format: "高度: %.1f°, 方位角: %.1f°",
                             sunPos.altitude * 180 / Double.pi,
                             normalizedSunAzimuth * 180 / Double.pi)
        
        // 月の位置を計算
        let moonPos = SunCalc.getMoonPosition(timeAndDate: now, latitude: latitude, longitude: longitude)
        let normalizedMoonAzimuth = (moonPos.azimuth + Double.pi).truncatingRemainder(dividingBy: 2 * Double.pi)
        
        // 月の位置を文字列に変換（度に変換）
        moonPosition = String(format: "高度: %.1f°, 方位角: %.1f°",
                              moonPos.altitude * 180 / Double.pi,
                              normalizedMoonAzimuth * 180 / Double.pi)
        
        // 月の出入り時刻を計算
        let moonTimesData = SunCalc.getMoonTimes(date: now, latitude: latitude, longitude: longitude)
        
        // 月の出入り時刻を文字列に変換
        var moonTimesText = ""
        if let rise = moonTimesData.rise {
            moonTimesText += "月の出: \(formatTime(rise))"
        } else {
            moonTimesText += "月の出: なし"
        }
        
        moonTimesText += ", "
        
        if let set = moonTimesData.set {
            moonTimesText += "月の入り: \(formatTime(set))"
        } else {
            moonTimesText += "月の入り: なし"
        }
        
        if moonTimesData.alwaysUp {
            moonTimesText += " (常に出ている)"
        }
        
        if moonTimesData.alwaysDown {
            moonTimesText += " (常に沈んでいる)"
        }
        
        moonTimes = moonTimesText
    }
    
    /// Dateを時刻文字列（HH:MM）にフォーマット
    private func formatTime(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        return formatter.string(from: date)
    }
    
    


    /// 月齢から月相名を取得
    private func getMoonPhaseName(_ moonAge: Double) -> String {
        switch moonAge {
        case 0..<1.5: return "新月"
        case 1.5..<3: return "二日月"
        case 3..<5: return "三日月"
        case 5..<9: return "上弦の月"
        case 9..<12: return "十三夜月"
        case 12..<14: return "小望月"
        case 14..<15.5: return "十五夜の月"
        case 15.5..<17: return "十六夜月"
        case 17..<18: return "立待月"
        case 18..<19: return "居待月"
        case 19..<23: return "下弦の月"
        case 23..<29.53: return "有明の月"
        default: return "不明"
        }
    }
}

#Preview {
    SunCalcDemoView()
}
