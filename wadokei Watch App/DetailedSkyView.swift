import SwiftUI

// MARK: - DetailedSkyView（詳細な星座表示版）
struct DetailedSkyView: View {
    @EnvironmentObject var skyViewModel: SkyViewModel
    @StateObject private var starChartModel = DetailedStarChartModel()
    @State private var showingSettings = false
    
    var body: some View {
        GeometryReader { geometry in
            let viewRadius = min(geometry.size.width, geometry.size.height) / 2
            
            ZStack {
                // 空の背景
                Circle()
                    .fill(Color.black.opacity(0.9))
                
                // 地平線
                Circle()
                    .stroke(Color.gray.opacity(0.6), lineWidth: 0.5)
                
                // 詳細な星座線を描画
                ForEach(starChartModel.screenLines.indices, id: \.self) { index in
                    let line = starChartModel.screenLines[index]
                    let startPos = horizontalToPolar(
                        azimuth: line.startPoint.x,
                        altitude: line.startPoint.y,
                        viewRadius: viewRadius
                    )
                    let endPos = horizontalToPolar(
                        azimuth: line.endPoint.x,
                        altitude: line.endPoint.y,
                        viewRadius: viewRadius
                    )
                    
                    // 画面の端をまたぐ線は描画しない
                    if abs(startPos.x - endPos.x) < viewRadius * 1.5 &&
                       abs(startPos.y - endPos.y) < viewRadius * 1.5 {
                        Path { path in
                            path.move(to: startPos)
                            path.addLine(to: endPos)
                        }
                        .stroke(Color.white.opacity(0.4), lineWidth: 0.5)
                    }
                }
                
                // 詳細な星を描画
                ForEach(starChartModel.screenStars.indices, id: \.self) { index in
                    let star = starChartModel.screenStars[index]
                    let starPos = horizontalToPolar(
                        azimuth: star.point.x,
                        altitude: star.point.y,
                        viewRadius: viewRadius
                    )
                    
                    Circle()
                        .fill(star.color)
                        .frame(width: star.radius, height: star.radius)
                        .position(starPos)
                }
                
                // 星座名は表示しない（コメントアウト）
                /*
                // 星座名を描画
                ForEach(starChartModel.screenConstellationNames.indices, id: \.self) { index in
                    let constellationName = starChartModel.screenConstellationNames[index]
                    let namePos = horizontalToPolar(
                        azimuth: constellationName.point.x,
                        altitude: constellationName.point.y,
                        viewRadius: viewRadius
                    )
                    
                    Text(constellationName.name)
                        .font(.system(size: 8, weight: .medium))
                        .foregroundColor(.white.opacity(0.6))
                        .position(namePos)
                }
                */
                
                // 太陽
                let sun = skyViewModel.horizontalToPolar(
                    azimuth: skyViewModel.sunHorizontal.azimuth,
                    altitude: skyViewModel.sunHorizontal.altitude,
                    viewRadius: 120
                )
                
                let scaledSun = CGPoint(
                    x: sun.x * viewRadius / 120,
                    y: sun.y * viewRadius / 120
                )
                
                if skyViewModel.sunHorizontal.altitude > -0.5 {
                    Image("sun")
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .frame(width: 18, height: 18)
                        .position(x: scaledSun.x, y: scaledSun.y)
                }
                
                // 月
                let moon = skyViewModel.horizontalToPolar(
                    azimuth: skyViewModel.moonHorizontal.azimuth,
                    altitude: skyViewModel.moonHorizontal.altitude,
                    viewRadius: 120
                )
                
                let scaledMoon = CGPoint(
                    x: moon.x * viewRadius / 120,
                    y: moon.y * viewRadius / 120
                )
                
                if skyViewModel.moonHorizontal.altitude > -0.5 {
                    Image("moon")
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .frame(width: 12, height: 12)
                        .position(x: scaledMoon.x, y: scaledMoon.y)
                }
            }
            .contentShape(Circle())
            .onTapGesture {
                showingSettings = true
            }
            .sheet(isPresented: $showingSettings) {
                SettingsView(skyViewModel: skyViewModel)
            }
            .onAppear {
                updateStarChart()
            }
            .onChange(of: skyViewModel.currentDate) { _ in
                updateStarChart()
            }
            .onChange(of: skyViewModel.location.latitude) { _ in
                updateStarChart()
            }
            .onChange(of: skyViewModel.location.longitude) { _ in
                updateStarChart()
            }
            // ★追加★ アニメーション用の強制更新
            .onReceive(NotificationCenter.default.publisher(for: .forceStarChartUpdate)) { _ in
                updateStarChart()
            }
        }
    }
    
    // 地平座標をビュー上の位置に変換（SkyViewModelと同じロジック）
    private func horizontalToPolar(azimuth: Double, altitude: Double, viewRadius: CGFloat) -> CGPoint {
        let radius = CGFloat((90 - altitude) / 90) * viewRadius
        let angle = CGFloat(azimuth * .pi / 180)
        
        let x = viewRadius + radius * sin(angle)
        let y = viewRadius - radius * cos(angle)
        
        return CGPoint(x: x, y: y)
    }
    
    // 星図の更新
    private func updateStarChart() {
        starChartModel.observationDate = skyViewModel.currentDate
        starChartModel.latitude = skyViewModel.location.latitude
        starChartModel.longitude = skyViewModel.location.longitude
        
        // ★追加★ アニメーション中は即座に計算を実行
        starChartModel.forceCalculatePositions()
    }
}

// ★追加★ 通知用の拡張
extension Notification.Name {
    static let forceStarChartUpdate = Notification.Name("forceStarChartUpdate")
}
