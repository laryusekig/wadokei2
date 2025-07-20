import SwiftUI

struct TickMarksView: View {
    @EnvironmentObject private var timeManager: TimeManager
    let size: CGFloat
    
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                // 各時間帯に対応する目盛りを描画
                ForEach(0..<12) { hourIndex in
                    HourTickMarks(hourIndex: hourIndex, size: size)
                }
            }
            .rotationEffect(.degrees(-timeManager.dialRotationDegrees))
        }
    }
}

// 各時間帯の目盛りを描画するコンポーネント
struct HourTickMarks: View {
    @EnvironmentObject private var timeManager: TimeManager
    let hourIndex: Int
    let size: CGFloat
    
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                // 10分割の目盛りを描画
                ForEach(0..<10) { tickIndex in
                    TickMark(hourIndex: hourIndex, tickIndex: tickIndex, size: size)
                }
            }
        }
    }
}

// 個別の目盛り線
struct TickMark: View {
    @EnvironmentObject private var timeManager: TimeManager
    let hourIndex: Int
    let tickIndex: Int
    let size: CGFloat
    
    var body: some View {
        GeometryReader { geometry in
            let center = CGPoint(x: geometry.size.width / 2, y: geometry.size.height / 2)
            let outerRadius = size / 2
            
            // 現在の時間位置を取得
            let currentAngle = timeManager.getHourPosition(for: hourIndex)
            
            // 次の時間位置を取得
            let nextHourIndex = hourIndex == 11 ? 0 : hourIndex + 1
            let nextAngle = timeManager.getHourPosition(for: nextHourIndex)
            
            // 角度差を計算（必要に応じて補正）
            let rawDifference = nextAngle - currentAngle
            let angleDifference = rawDifference < 0 ? rawDifference + 2 * .pi : rawDifference
            
            // 目盛りの角度を計算
            let tickProgress = Double(tickIndex) / 10.0
            let tickAngle = currentAngle + angleDifference * tickProgress
            
            // 目盛りの種類とスタイルを決定
            let isMainTick = tickIndex == 0
            let tickLength = isMainTick ? size * 0.04 : size * 0.02
            let tickWidth = isMainTick ? size * 0.01 : size * 0.003
            let innerRadius = outerRadius - tickLength
            
            // 目盛り線の描画
            Path { path in
                let startX = center.x + innerRadius * cos(tickAngle)
                let startY = center.y + innerRadius * sin(tickAngle)
                let endX = center.x + outerRadius * cos(tickAngle)
                let endY = center.y + outerRadius * sin(tickAngle)
                
                path.move(to: CGPoint(x: startX, y: startY))
                path.addLine(to: CGPoint(x: endX, y: endY))
            }
            .stroke(
                isMainTick ? Color.white.opacity(1) : Color.white.opacity(1),
                lineWidth: tickWidth
            )
        }
    }
}
