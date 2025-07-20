import SwiftUI

// MARK: - 24節気の色の帯ビュー
struct SolarTermsRingView: View {
    // 24節気の色情報（色と名前）
    private let solarTermColors: [(color: Color, name: String)] = [
        // 春（6節気）- ピンク系から黄緑系へのグラデーション
        (Color(red: 0.95, green: 0.7, blue: 0.8), "立春"),  // 薄いピンク
        (Color(red: 0.93, green: 0.75, blue: 0.8), "雨水"),
        (Color(red: 0.9, green: 0.8, blue: 0.8), "啓蟄"),
        (Color(red: 0.85, green: 0.85, blue: 0.7), "春分"),
        (Color(red: 0.8, green: 0.9, blue: 0.7), "清明"),
        (Color(red: 0.75, green: 0.95, blue: 0.7), "穀雨"),  // 黄緑色
        
        // 夏（6節気）- 黄緑系から青緑系へのグラデーション
        (Color(red: 0.7, green: 0.95, blue: 0.75), "立夏"),  // 黄緑色
        (Color(red: 0.65, green: 0.95, blue: 0.8), "小満"),
        (Color(red: 0.6, green: 0.9, blue: 0.85), "芒種"),
        (Color(red: 0.55, green: 0.85, blue: 0.9), "夏至"),
        (Color(red: 0.5, green: 0.8, blue: 0.9), "小暑"),
        (Color(red: 0.45, green: 0.75, blue: 0.9), "大暑"),  // 青緑色
        
        // 秋（6節気）- 青緑系からオレンジ系へのグラデーション
        (Color(red: 0.5, green: 0.7, blue: 0.85), "立秋"),  // 青緑色
        (Color(red: 0.6, green: 0.75, blue: 0.8), "処暑"),
        (Color(red: 0.7, green: 0.8, blue: 0.75), "白露"),
        (Color(red: 0.8, green: 0.8, blue: 0.7), "秋分"),
        (Color(red: 0.9, green: 0.8, blue: 0.6), "寒露"),
        (Color(red: 0.95, green: 0.75, blue: 0.5), "霜降"),  // オレンジ色
        
        // 冬（6節気）- オレンジ系から青色系へのグラデーション
        (Color(red: 0.9, green: 0.7, blue: 0.5), "立冬"),  // オレンジ色
        (Color(red: 0.8, green: 0.7, blue: 0.6), "小雪"),
        (Color(red: 0.7, green: 0.7, blue: 0.7), "大雪"),
        (Color(red: 0.6, green: 0.7, blue: 0.8), "冬至"),
        (Color(red: 0.5, green: 0.6, blue: 0.85), "小寒"),
        (Color(red: 0.4, green: 0.5, blue: 0.9), "大寒")   // 青色
    ]
    
    // 四季の色
    private let seasonColors: [Color] = [
        Color(red: 0.95, green: 0.8, blue: 0.9),   // 春のピンク
        Color(red: 0.8, green: 0.95, blue: 0.8),   // 夏の緑
        Color(red: 0.95, green: 0.85, blue: 0.7),  // 秋のオレンジ
        Color(red: 0.8, green: 0.9, blue: 0.95)    // 冬の水色
    ]
    
    // 四季の境目の角度（立春、立夏、立秋、立冬の位置）
    private let seasonBoundaryAngles: [Double] = [0, 90, 180, 270] // 立春、立夏、立秋、立冬
    
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                // 24節気の色の帯を描画
                ForEach(0..<24) { index in
                    SolarTermSegment(
                        startAngle: Angle(degrees: Double(index) * 15),
                        endAngle: Angle(degrees: Double(index + 1) * 15),
                        innerRadius: geometry.size.width * 0.4,
                        outerRadius: geometry.size.width * 0.5,
                        color: solarTermColors[index].color
                    )
                    
                    // 主要な節気（春分、夏至、秋分、冬至）にはマーカーを表示
                    if [3, 9, 15, 21].contains(index) {
                        let angle = Double(index) * 15
                        let radians = angle * .pi / 180
                        let midRadius = geometry.size.width * 0.45
                        let x = geometry.size.width/2 + midRadius * cos(radians)
                        let y = geometry.size.height/2 + midRadius * sin(radians)
                        
                        Circle()
                            .fill(Color.white)
                            .frame(width: 3, height: 3)
                            .position(x: x, y: y)
                    }
                }
                
                // 四季の色のリングを追加（24節気の内側）
                ForEach(0..<4) { index in
                    SeasonSegment(
                        startAngle: Angle(degrees: Double(index) * 90),
                        endAngle: Angle(degrees: Double(index + 1) * 90),
                        innerRadius: geometry.size.width * 0.37,
                        outerRadius: geometry.size.width * 0.4,
                        color: seasonColors[index]
                    )
                }
                
                // 四季の境目に太い線を描画
                ForEach(seasonBoundaryAngles, id: \.self) { angle in
                    SeasonBoundaryLine(
                        angle: Angle(degrees: angle),
                        innerRadius: geometry.size.width * 0.37,
                        outerRadius: geometry.size.width * 0.5,
                        geometry: geometry
                    )
                }
                
                // 内側の境界線（四季リングの内側）
 //               Circle()
 //                   .stroke(Color.brown.opacity(1), lineWidth: 0.5)
 //                   .frame(width: geometry.size.width * 0.75)
                
                // 四季リングと24節気リングの境界線
                Circle()
                    .stroke(Color.brown.opacity(1), lineWidth: 0.5)
                    .frame(width: geometry.size.width * 0.8)
                
                // 外側の境界線
                Circle()
                    .stroke(Color.brown.opacity(0.5), lineWidth: 0.5)
                    .frame(width: geometry.size.width)
            }
            .rotationEffect(.degrees(-90)) // 上から始まるように回転
        }
    }
}

// MARK: - 四季の境目線
struct SeasonBoundaryLine: View {
    let angle: Angle
    let innerRadius: CGFloat
    let outerRadius: CGFloat
    let geometry: GeometryProxy
    
    var body: some View {
        Path { path in
            let center = CGPoint(x: geometry.size.width/2, y: geometry.size.height/2)
            let angleRad = angle.radians
            
            let startX = center.x + innerRadius * cos(angleRad)
            let startY = center.y + innerRadius * sin(angleRad)
            let endX = center.x + outerRadius * cos(angleRad)
            let endY = center.y + outerRadius * sin(angleRad)
            
            path.move(to: CGPoint(x: startX, y: startY))
            path.addLine(to: CGPoint(x: endX, y: endY))
        }
        .stroke(Color.white.opacity(1), lineWidth: 2.0) // 太い境界線
    }
}

// MARK: - 節気のセグメント
struct SolarTermSegment: View {
    let startAngle: Angle
    let endAngle: Angle
    let innerRadius: CGFloat
    let outerRadius: CGFloat
    let color: Color
    
    var body: some View {
        GeometryReader { geometry in
            Path { path in
                let center = CGPoint(x: geometry.size.width/2, y: geometry.size.height/2)
                
                // 外側の弧
                path.addArc(
                    center: center,
                    radius: outerRadius,
                    startAngle: startAngle,
                    endAngle: endAngle,
                    clockwise: false
                )
                
                // 内側の弧（逆方向）
                path.addArc(
                    center: center,
                    radius: innerRadius,
                    startAngle: endAngle,
                    endAngle: startAngle,
                    clockwise: true
                )
                
                path.closeSubpath()
            }
            .fill(color)
        }
    }
}

// MARK: - 四季のセグメント
struct SeasonSegment: View {
    let startAngle: Angle
    let endAngle: Angle
    let innerRadius: CGFloat
    let outerRadius: CGFloat
    let color: Color
    
    var body: some View {
        GeometryReader { geometry in
            Path { path in
                let center = CGPoint(x: geometry.size.width/2, y: geometry.size.height/2)
                
                // 外側の弧
                path.addArc(
                    center: center,
                    radius: outerRadius,
                    startAngle: startAngle,
                    endAngle: endAngle,
                    clockwise: false
                )
                
                // 内側の弧（逆方向）
                path.addArc(
                    center: center,
                    radius: innerRadius,
                    startAngle: endAngle,
                    endAngle: startAngle,
                    clockwise: true
                )
                
                path.closeSubpath()
            }
            .fill(color)
        }
    }
}
