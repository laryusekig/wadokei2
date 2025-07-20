import SwiftUI
import SunCalc

// MARK: - 季節の節気ドーナツ上を移動する月の満ち欠け表示ビュー
struct SeasonalMoonPhaseView: View {
    @EnvironmentObject private var timeManager: TimeManager
    let size: CGFloat
    
    init(size: CGFloat = 160) {
        self.size = size
    }
    
    // 季節針の角度と同期して月の位置を計算
    private var moonPositionAngle: Double {
        // TimeManagerの季節針の角度を使用
        return timeManager.seasonHandDegrees
    }
    
    // 月齢から進行度を計算（-1から1の範囲）
    private var moonProgress: CGFloat {
        let moonAge = timeManager.calculateMoonAge()
        let normalizedAge = moonAge / 29.53
        let Progress = (normalizedAge * 2) - 1
        return Progress
        
    }
    
    // 安全な進行度値
       private var safeProgress: CGFloat {
           let progress = abs(moonProgress)
           return max(0.001, min(0.999, progress))
       }
    
    var body: some View {
            GeometryReader { geometry in
                let moonSize = size * 0.0835
                let ringRadius = size * 0.279
                let center = CGPoint(x: geometry.size.width / 2, y: geometry.size.height / 2)
                
                // 月の位置を計算
                let angleRad = (moonPositionAngle - 90) * .pi / 180
                let moonX = center.x + ringRadius * cos(angleRad)
                let moonY = center.y + ringRadius * sin(angleRad)
                
                ZStack {
                    // 月の基本形状（暗い背景）
                                  Circle()
                                      .fill(Color.black)
                                      .frame(width: moonSize, height: moonSize)
                                      .position(x: moonX, y: moonY)
                                  
                                  // AllMoonPhasesDemo統合：月の満ち欠け表示
                                  MoonPhaseShape(progress: moonProgress)
                        .fill(Color.yellow)
                                      .frame(width: moonSize, height: moonSize)
                                      .position(x: moonX, y: moonY)
                                    //  .animation(.easeInOut(duration: 0.5), value: moonProgress)
                                      .drawingGroup() // Metal最適化
                                  
                           
            }
        }
    }
    
    }



// MARK: - 中央の装飾用の小さい赤丸表示
struct CenterRedDotView: View {
    let size: CGFloat
    
    init(size: CGFloat = 160) {
        self.size = size
    }
    
    var body: some View {
        let dotSize = size * 0.04 // 小さい赤丸のサイズ
        
        Circle()
            .fill(Color.red)
            .frame(width: dotSize, height: dotSize)
    }
}


// MARK: - AllMoonPhasesDemo統合版 月の満ち欠け形状
struct MoonPhaseShape: Shape, Animatable {
    var progress: CGFloat
    
    var animatableData: CGFloat {
        get { progress }
        set { progress = newValue }
    }
    
    func path(in rect: CGRect) -> Path {
        // progress inverted: 0 -> -1, -1 -> 1, 1 -> 0
        let invertedProgress = max(min(-progress, 1), -1)

        if invertedProgress <= 0 {
            // 満ちていく月用のプログレス変換 [-1, 0] -> [-1, 1]
            let waxingProgress = (invertedProgress + 1) * 2 - 1
            return WaxingMoonPhaseShape(progress: waxingProgress).path(in: rect)
        } else {
            // 欠けていく月用のプログレス変換 (0, 1] -> [-1, 1]
            let waningProgress = invertedProgress * 2 - 1
            return WaningMoonPhaseShape(progress: waningProgress).path(in: rect)
        }
    }
}

// MARK: - 満ちる月の形状（元コードから）
struct WaxingMoonPhaseShape: Shape, Animatable {
    var progress: CGFloat

    var animatableData: CGFloat {
        get { progress }
        set { progress = newValue }
    }

    func path(in rect: CGRect) -> Path {
        let dim = min(rect.width, rect.height)
        let factor = dim / 2
        let p = progress
        let c = (p * p - 1) / (2 * p)

        var path = Path()

        // 月の暗い部分の弧を描画
        path.addArc(
            center: CGPoint(x: factor, y: factor),
            radius: factor,
            startAngle: .degrees(p > 0 ? -90 : 90),
            endAngle: .degrees(p > 0 ? -270 : 270),
            clockwise: p > 0
        )

        // 月の暗い部分の端を描画
        if p == 0 {
            path.closeSubpath()
        } else {
            let angle = atan2(1, abs(c))
            path.addArc(
                center: CGPoint(x: (c + 1) * factor, y: factor),
                radius: (p - c) * factor,
                startAngle: .radians(Double(angle)),
                endAngle: .radians(Double(2 * CGFloat.pi - angle)),
                clockwise: true
            )
        }

        return path
    }
}

// MARK: - 欠ける月の形状（元コードから）
struct WaningMoonPhaseShape: Shape, Animatable {
    var progress: CGFloat
    
    var animatableData: CGFloat {
        get { progress }
        set { progress = newValue }
    }
    
    func path(in rect: CGRect) -> Path {
        let dim = min(rect.width, rect.height)
        let factor = dim / 2
        let p = progress
        let c = (p * p - 1) / (2 * p)
        
        var path = Path()
        
        // 月の暗い部分の弧を描画
        path.addArc(
            center: CGPoint(x: factor, y: factor),
            radius: factor,
            startAngle: .degrees(p > 0 ? 270 : -270),
            endAngle: .degrees(p > 0 ? 90 : -90),
            clockwise: p <= 0
        )
        
        // 月の暗い部分の端を描画
        if p == 0 {
            path.closeSubpath()
        } else {
            let angle = atan2(1, abs(c))
            path.addArc(
                center: CGPoint(x: (c + 1) * factor, y: factor),
                radius: (p - c) * factor,
                startAngle: .radians(Double(angle)),
                endAngle: .radians(Double(2 * CGFloat.pi - angle)),
                clockwise: true
            )
        }
        
        return path
    }
}

