import SwiftUI

// MARK: - 時間別歩数表示リング
struct HourlyStepRingView: View {
    @EnvironmentObject private var timeManager: TimeManager
    @StateObject private var healthKitManager = HealthKitManager()
    let size: CGFloat
    
    init(size: CGFloat) {
        self.size = size
    }
    
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                // 24時間の数字表示
                ForEach(0..<24, id: \.self) { hour in
                    HourNumberView(hour: hour, size: size, healthKitManager: healthKitManager)
                        .environmentObject(timeManager)
                }
                
                // 10分ごとの目盛り
                ForEach(0..<144, id: \.self) { index in // 24時間 × 6 = 144個の目盛り
                    HourTickView(index: index, size: size)
                        .environmentObject(timeManager)
                }
            }
        }
        .onAppear {
            healthKitManager.requestAuthorization()
        }
        // ★新規追加★ 位置変更時の更新対応
        .onReceive(NotificationCenter.default.publisher(for: .locationChanged)) { _ in
            // 位置変更時にタイムゾーンの変更を反映
//            objectWillChange.send()
        }
    }
}

// MARK: - 時間数字表示
struct HourNumberView: View {
    let hour: Int
    let size: CGFloat
    @ObservedObject var healthKitManager: HealthKitManager
    @EnvironmentObject private var timeManager: TimeManager
    
    var body: some View {
        // 現地時間の日の出時刻に合わせた角度計算
        let localTimezoneOffset = getLocalTimezoneOffsetDegrees()
        
        // 現地時間の0時を日の出時刻に合わせて配置
        let baseAngle = 360 - localTimezoneOffset - 90.0 // -90度は上方向調整
        let angle = baseAngle + Double(hour) * 15.0 // 1時間 = 15度
        
        let radius = size * 0.57 // 数字の配置半径
        
        let angleRad = angle * .pi / 180
        let x = size / 2 + radius * cos(angleRad)
        let y = size / 2 + radius * sin(angleRad)
        
        let steps = healthKitManager.getStepCount(for: hour)
        let textColor = healthKitManager.getColorForSteps(steps)
        
        Text(String(format: "%02d", hour))
            .font(.system(size: size * 0.08, weight: .bold, design: .rounded))
            .foregroundColor(textColor)
            .rotationEffect(.degrees(angle + 90)) // 文字を円の外側向きに回転
            .position(x: x, y: y)
    }
    
    // 現地のタイムゾーンオフセットを度数で取得
    private func getLocalTimezoneOffsetDegrees() -> Double {
        let timeZoneOffset = Double(TimeZone.current.secondsFromGMT()) / 3600.0 // 時間単位
        return timeZoneOffset * 15.0 // 1時間 = 15度
    }
}

// MARK: - 時間目盛り
struct HourTickView: View {
    let index: Int
    let size: CGFloat
    @EnvironmentObject private var timeManager: TimeManager
    
    var body: some View {

        let localTimezoneOffset = getLocalTimezoneOffsetDegrees()
        
        // 現地時間の0時を日の出時刻に合わせて配置
        let baseAngle = 360 - localTimezoneOffset - 90.0 // -90度は上方向調整
        let angle = baseAngle + Double(index) * 2.5 // 10分ごと = 2.5度間隔
        
        let radius = size * 0.54 // 目盛りの半径
        
        let angleRad = angle * .pi / 180
        let innerRadius = radius - size * 0.015
        let outerRadius = radius
        
        let startX = size / 2 + innerRadius * cos(angleRad)
        let startY = size / 2 + innerRadius * sin(angleRad)
        let endX = size / 2 + outerRadius * cos(angleRad)
        let endY = size / 2 + outerRadius * sin(angleRad)
        
        // 時間の境界（0分）は太い線、その他は細い線
        let isHourMark = index % 6 == 0
        let lineWidth = isHourMark ? size * 0.009 : size * 0.003
        let opacity = isHourMark ? 0.9 : 0.8
        
        Path { path in
            path.move(to: CGPoint(x: startX, y: startY))
            path.addLine(to: CGPoint(x: endX, y: endY))
        }
        .stroke(Color.white.opacity(opacity), lineWidth: lineWidth)
    }
    
    // 現地のタイムゾーンオフセットを度数で取得
    private func getLocalTimezoneOffsetDegrees() -> Double {
        let timeZoneOffset = Double(TimeZone.current.secondsFromGMT()) / 3600.0 // 時間単位
        return timeZoneOffset * 15.0 // 1時間 = 15度
    }
}

// MARK: - 歩数リング全体表示（文字盤と一緒に回転）
struct RotatingStepRingView: View {
    @EnvironmentObject private var timeManager: TimeManager
    let size: CGFloat
    
    init(size: CGFloat) {
        self.size = size
    }
    
    var body: some View {
        HourlyStepRingView(size: size)
            .environmentObject(timeManager)
            .rotationEffect(.degrees(-timeManager.dialRotationDegrees))
    }
}
