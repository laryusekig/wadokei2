import SwiftUI
import SunCalc

// MARK: - Day/Night Donut View with SunCalcWrapper
struct DayNightDonutView: View {
    @EnvironmentObject private var timeManager: TimeManager
    
    // ドーナツ型のセグメントを描画するビュー
    struct DonutSegmentShape: Shape {
        let startAngle: Angle
        let endAngle: Angle
        let innerRadius: CGFloat
        let outerRadius: CGFloat
        
        func path(in rect: CGRect) -> Path {
            let center = CGPoint(x: rect.midX, y: rect.midY)
            let shortestSide = min(rect.width, rect.height)
            let inner = innerRadius * shortestSide / 2
            let outer = outerRadius * shortestSide / 2
            
            var path = Path()
            
            // 外側の弧
            path.addArc(
                center: center,
                radius: outer,
                startAngle: startAngle,
                endAngle: endAngle,
                clockwise: false
            )
            
            // 内側の弧（逆方向）
            path.addArc(
                center: center,
                radius: inner,
                startAngle: endAngle,
                endAngle: startAngle,
                clockwise: true
            )
            
            path.closeSubpath()
            return path
        }
    }
    
    // SunCalcWrapperから太陽時間区分を取得してセグメントを作成
    private var sunTimeSegments: [(startAngle: Double, endAngle: Double, color: Color)] {
        guard let skyViewModel = timeManager.skyViewModel else {
            return defaultSegments
        }
        
        // SunCalcから詳細な太陽時間を取得
        let sunTimes = SunCalc.getTimes(
            date: timeManager.currentDate,
            latitude: skyViewModel.location.latitude,
            longitude: skyViewModel.location.longitude
        )
        
        // 時間区分を角度に変換してセグメントを作成
        return createSegmentsFromSunCalc(sunTimes)
    }
    
    // SunCalcの結果からセグメントを作成
    private func createSegmentsFromSunCalc(_ sunCalc: SunCalc) -> [(startAngle: Double, endAngle: Double, color: Color)] {
        
        let calendar = Calendar.current
        let startOfDay = calendar.startOfDay(for: timeManager.currentDate)
        
        // ★デバッグ★ 日の出・日の入り時刻をログ出力
        if let sunrise = sunCalc.sunrise, let sunset = sunCalc.sunset {
            let sunriseAngle = dateToAngle(sunrise, startOfDay: startOfDay)
            let sunsetAngle = dateToAngle(sunset, startOfDay: startOfDay)
            

        }
        
        // SunCalcから各時間区分を取得
        let timePeriods: [(time: Date?, periodName: String, color: Color)] = [
            (sunCalc.nightEnd, "nightEnd", Color(red: 0.05, green: 0.05, blue: 0.2)),
//            (sunCalc.astronomicalDawn, "astronomicalDawn", Color(red: 0.1, green: 0.1, blue: 0.25)),
            (sunCalc.nauticalDawn, "nauticalDawn", Color(red: 0.2, green: 0.2, blue: 0.35)),
            (sunCalc.dawn, "dawn", Color(red: 0.3, green: 0.3, blue: 0.5)),
            (sunCalc.sunrise, "sunrise", Color(red: 0.9, green: 0.6, blue: 0.4)),
            (sunCalc.sunriseEnd, "sunriseEnd", Color(red: 0.7, green: 0.7, blue: 0.8)),
            (sunCalc.goldenHourEnd, "goldenHourEnd", Color(red: 0.6, green: 0.8, blue: 0.9)),
            (sunCalc.solarNoon, "solarNoon", Color(red: 0.45, green: 0.75, blue: 0.95)),
            (sunCalc.goldenHour, "goldenHour", Color(red: 0.7, green: 0.6, blue: 0.5)),
            (sunCalc.sunset, "sunset", Color(red: 0.9, green: 0.5, blue: 0.3)),
            (sunCalc.dusk, "dusk", Color(red: 0.5, green: 0.3, blue: 0.4)),
            (sunCalc.nauticalDusk, "nauticalDusk", Color(red: 0.3, green: 0.2, blue: 0.4)),
//            (sunCalc.astronomicalDusk, "astronomicalDusk", Color(red: 0.15, green: 0.1, blue: 0.3)),
            (sunCalc.night, "night", Color(red: 0.05, green: 0.05, blue: 0.2))
        ]
        
        // 有効な時間区分のみを抽出し、角度に変換
        var validPeriods: [(angle: Double, periodName: String, color: Color)] = []
        
        for period in timePeriods {
            if let time = period.time {
                let angle = dateToAngle(time, startOfDay: startOfDay)
                validPeriods.append((angle: angle, periodName: period.periodName, color: period.color))
            }
        }
        
        // 角度でソート
        validPeriods.sort { $0.angle < $1.angle }
        
        // セグメントを作成
        var segments: [(startAngle: Double, endAngle: Double, color: Color)] = []
        
        for i in 0..<validPeriods.count {
            let currentPeriod = validPeriods[i]
            let nextPeriod = validPeriods[(i + 1) % validPeriods.count]
            
            var startAngle = currentPeriod.angle
            var endAngle = nextPeriod.angle
            
            // 日をまたぐ場合の調整
            if endAngle < startAngle {
                endAngle += 360.0
            }
            
            // セグメントを細分化してグラデーション効果を作成
            let subdivisions = max(1, Int((endAngle - startAngle) / 5.0)) // 5度ごと
            
            for j in 0..<subdivisions {
                let segmentStart = startAngle + (endAngle - startAngle) * Double(j) / Double(subdivisions)
                let segmentEnd = startAngle + (endAngle - startAngle) * Double(j + 1) / Double(subdivisions)
                
                // 現在の時間区分と次の時間区分の色を補間
                let progress = Double(j) / Double(subdivisions)
                let segmentColor = interpolateColor(currentPeriod.color, nextPeriod.color, progress)
                
                // 360度の範囲に正規化
                let normalizedStart = segmentStart.truncatingRemainder(dividingBy: 360.0)
                let normalizedEnd = segmentEnd.truncatingRemainder(dividingBy: 360.0)
                
                segments.append((startAngle: normalizedStart, endAngle: normalizedEnd, color: segmentColor))
            }
        }
        
        // セグメントが空の場合はデフォルトを使用
        return segments.isEmpty ? defaultSegments : segments
    }
    
    // 日付を角度に変換（TimeManagerのsunriseAngleDegrees/sunsetAngleDegreesと同じ方法）
    private func dateToAngle(_ date: Date, startOfDay: Date) -> Double {
        // UTC時間帯を使用（TimeManagerと同じ）
        let utcCalendar = Calendar(identifier: .gregorian)
        var cal = utcCalendar
        cal.timeZone = TimeZone(identifier: "UTC")!
        
        // UTC時間での時と分を取得
        let hour = cal.component(.hour, from: date)
        let minute = cal.component(.minute, from: date)
        
        // 一日の進行度を計算（0〜1の範囲）
        let minutesSinceMidnight = Double(hour * 60 + minute)
        let totalMinutesInDay = 24.0 * 60.0
        let dayProgress = minutesSinceMidnight / totalMinutesInDay
        
        // 進行度を角度に変換（TimeManagerと同じ方法）
        return dayProgress * 360.0 - 90
    }
    
    // 色の補間
    private func interpolateColor(_ color1: Color, _ color2: Color, _ factor: Double) -> Color {
        let factor = max(0, min(1, factor))
        
        let c1 = colorComponents(color1)
        let c2 = colorComponents(color2)
        
        return Color(
            red: c1.r + (c2.r - c1.r) * factor,
            green: c1.g + (c2.g - c1.g) * factor,
            blue: c1.b + (c2.b - c1.b) * factor
        )
    }
    
    // カラーコンポーネントを取得
    private func colorComponents(_ color: Color) -> (r: Double, g: Double, b: Double) {
        // 既知の色の定義をマッピング
        if color == Color(red: 0.05, green: 0.05, blue: 0.2) { return (0.05, 0.05, 0.2) }
        if color == Color(red: 0.1, green: 0.1, blue: 0.25) { return (0.1, 0.1, 0.25) }
        if color == Color(red: 0.2, green: 0.2, blue: 0.35) { return (0.2, 0.2, 0.35) }
        if color == Color(red: 0.3, green: 0.3, blue: 0.5) { return (0.3, 0.3, 0.5) }
        if color == Color(red: 0.9, green: 0.6, blue: 0.4) { return (0.9, 0.6, 0.4) }
        if color == Color(red: 0.7, green: 0.7, blue: 0.8) { return (0.7, 0.7, 0.8) }
        if color == Color(red: 0.6, green: 0.8, blue: 0.9) { return (0.6, 0.8, 0.9) }
        if color == Color(red: 0.45, green: 0.75, blue: 0.95) { return (0.45, 0.75, 0.95) }
        if color == Color(red: 0.7, green: 0.6, blue: 0.5) { return (0.7, 0.6, 0.5) }
        if color == Color(red: 0.9, green: 0.5, blue: 0.3) { return (0.9, 0.5, 0.3) }
        if color == Color(red: 0.5, green: 0.3, blue: 0.4) { return (0.5, 0.3, 0.4) }
        if color == Color(red: 0.3, green: 0.2, blue: 0.4) { return (0.3, 0.2, 0.4) }
        if color == Color(red: 0.15, green: 0.1, blue: 0.3) { return (0.15, 0.1, 0.3) }
        
        // デフォルト値
        return (0.45, 0.75, 0.95)
    }
    
    // デフォルトセグメント（SunCalcが利用できない場合）
    private var defaultSegments: [(startAngle: Double, endAngle: Double, color: Color)] {
        let steps = 48
        var result: [(startAngle: Double, endAngle: Double, color: Color)] = []
        
        for i in 0..<steps {
            let startAngle = Double(i) * 360.0 / Double(steps)
            let endAngle = Double(i + 1) * 360.0 / Double(steps)
            let color = defaultColorForAngle(startAngle)
            
            result.append((startAngle: startAngle, endAngle: endAngle, color: color))
        }
        
        return result
    }
    
    // デフォルトの色計算（SunCalcが利用できない場合）
    private func defaultColorForAngle(_ angle: Double) -> Color {
        let normalizedAngle = angle / 360.0
        
        // 簡易的な色の変化
        if normalizedAngle < 0.25 { // 0:00-6:00
            return Color(red: 0.05, green: 0.05, blue: 0.2)
        } else if normalizedAngle < 0.5 { // 6:00-12:00
            return Color(red: 0.6, green: 0.8, blue: 0.9)
        } else if normalizedAngle < 0.75 { // 12:00-18:00
            return Color(red: 0.45, green: 0.75, blue: 0.95)
        } else { // 18:00-24:00
            return Color(red: 0.2, green: 0.2, blue: 0.4)
        }
    }
    
    var body: some View {
        GeometryReader { geometry in
            let size = min(geometry.size.width, geometry.size.height)
            let center = size / 2
            
            ZStack {
                // 背景
                Circle()
                    .foregroundColor(Color.white.opacity(0.3))
                
                // SunCalcWrapperベースのセグメント
                ForEach(sunTimeSegments, id: \.startAngle) { segment in
                    DonutSegmentShape(
                        startAngle: Angle(degrees: segment.startAngle),
                        endAngle: Angle(degrees: segment.endAngle),
                        innerRadius: 0.70,
                        outerRadius: 0.98
                    )
                    .fill(segment.color)
                }
                // ★修正★ TimeManagerと同じ座標系に合わせて回転なし
                
                // 夜間の星空表現
                ForEach(0..<25, id: \.self) { index in
                    let currentPeriod = getCurrentSunlightPeriod()
                    
                    // 夜間の時間帯のみ星を表示
                    if isNightPeriod(currentPeriod) {
                        let randomAngle = Double.random(in: 0...360)
                        let randomRadius = Double.random(in: 0.35...0.85)
                        let radius = size/2 * CGFloat(randomRadius)
                        let starAngleRad = (randomAngle - 90) * .pi / 180
                        let starPosition = CGPoint(
                            x: center + radius * CGFloat(cos(starAngleRad)),
                            y: center + radius * CGFloat(sin(starAngleRad))
                        )
                        
                        let starSize = size * 0.004
                        let brightness = Double.random(in: 0.5...0.9)
                        
                        Circle()
                            .fill(Color.white)
                            .frame(width: starSize, height: starSize)
                            .position(starPosition)
                            .opacity(brightness)
                    }
                }
            }
        }
        // ★修正★ TimeManagerのdialRotationDegreesと同じ回転を適用
        .rotationEffect(.degrees(-timeManager.dialRotationDegrees))
        // 位置変更時の更新対応
        .onReceive(NotificationCenter.default.publisher(for: .locationChanged)) { _ in
            // 位置変更時にビューを更新
        }
    }
    
    // 現在の太陽光時間帯を取得
    private func getCurrentSunlightPeriod() -> String {
        guard let skyViewModel = timeManager.skyViewModel else {
            return "day"
        }
        
        return SunCalcWrapper.shared.getCurrentSunlightPeriod(
            date: timeManager.currentDate,
            latitude: skyViewModel.location.latitude,
            longitude: skyViewModel.location.longitude
        )
    }
    
    // 夜間の時間帯かどうかを判定
    private func isNightPeriod(_ period: String) -> Bool {
        return period.contains("night") || period.contains("astronomical")
    }
}
