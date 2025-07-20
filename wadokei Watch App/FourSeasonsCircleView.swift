//
//  FourSeasonsCircleView.swift
//  wadokei
//
//  Created by user on 2025/04/11.
//

import SwiftUI

// MARK: - 四季の円盤ビュー
struct FourSeasonsCircleView: View {
    @EnvironmentObject private var timeManager: TimeManager
    
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                // 背景の白い円
                Circle()
                    .fill(Color.white.opacity(0.7))
                
                // 四季の円盤 - 4つのセグメント
                Group {
                    // 春（ピンク）- 右上
                    Path { path in
                        path.move(to: CGPoint(x: geometry.size.width/2, y: geometry.size.height/2))
                        path.addArc(
                            center: CGPoint(x: geometry.size.width/2, y: geometry.size.height/2),
                            radius: geometry.size.width/2 - 2,
                            startAngle: Angle(degrees: -90),
                            endAngle: Angle(degrees: 0),
                            clockwise: false
                        )
                        path.closeSubpath()
                    }
                    .fill(Color(red: 0.95, green: 0.8, blue: 0.9)) // 春のピンク
                    
                    // 夏（緑）- 右下
                    Path { path in
                        path.move(to: CGPoint(x: geometry.size.width/2, y: geometry.size.height/2))
                        path.addArc(
                            center: CGPoint(x: geometry.size.width/2, y: geometry.size.height/2),
                            radius: geometry.size.width/2 - 2,
                            startAngle: Angle(degrees: 0),
                            endAngle: Angle(degrees: 90),
                            clockwise: false
                        )
                        path.closeSubpath()
                    }
                    .fill(Color(red: 0.8, green: 0.95, blue: 0.8)) // 夏の緑
                    
                    // 秋（オレンジ）- 左下
                    Path { path in
                        path.move(to: CGPoint(x: geometry.size.width/2, y: geometry.size.height/2))
                        path.addArc(
                            center: CGPoint(x: geometry.size.width/2, y: geometry.size.height/2),
                            radius: geometry.size.width/2 - 2,
                            startAngle: Angle(degrees: 90),
                            endAngle: Angle(degrees: 180),
                            clockwise: false
                        )
                        path.closeSubpath()
                    }
                    .fill(Color(red: 0.95, green: 0.85, blue: 0.7)) // 秋のオレンジ
                    
                    // 冬（水色）- 左上
                    Path { path in
                        path.move(to: CGPoint(x: geometry.size.width/2, y: geometry.size.height/2))
                        path.addArc(
                            center: CGPoint(x: geometry.size.width/2, y: geometry.size.height/2),
                            radius: geometry.size.width/2 - 2,
                            startAngle: Angle(degrees: 180),
                            endAngle: Angle(degrees: 270),
                            clockwise: false
                        )
                        path.closeSubpath()
                    }
                    .fill(Color(red: 0.8, green: 0.9, blue: 0.95)) // 冬の水色
                }
                
                 //円の境界線
                 Circle()
                     .stroke(Color.brown, lineWidth: 1)
                     .frame(width: geometry.size.width - 4, height: geometry.size.height - 4)
                     .position(x: geometry.size.width/2, y: geometry.size.height/2)
            }
        }
    }
}
