import SwiftUI

// MARK: - Sky View（基本天体表示ビュー）
struct SkyView: View {
    @EnvironmentObject var skyViewModel: SkyViewModel
    @State private var showingSettings = false
    
    var body: some View {
        GeometryReader { geometry in
            let viewRadius = min(geometry.size.width, geometry.size.height) / 2
            
            ZStack {
                // 空の背景
//                Circle()
//                    .fill(
//                        RadialGradient(
//                            gradient: Gradient(colors: [Color.blue.opacity(0.2), Color.black.opacity(0.8)]),
//                            center: .center,
//                            startRadius: 0,
//                            endRadius: viewRadius
//                        )
//                    )
                Circle()
                    .fill(Color.black.opacity(0.9))
                
                
                // 地平線
                Circle()
                    .stroke(Color.gray.opacity(0.6), lineWidth: 0.5)
                
                // 簡易星座データの表示を削除
                // DetailedSkyViewで詳細な星座データを表示するため
                
                // 黄道と白道は削除
                
                // 太陽
                let sun = skyViewModel.horizontalToPolar(
                    azimuth: skyViewModel.sunHorizontal.azimuth,
                    altitude: skyViewModel.sunHorizontal.altitude,
                    viewRadius: 120
                )
                
                // スケーリング
                let scaledSun = CGPoint(
                    x: sun.x * viewRadius / 120,
                    y: sun.y * viewRadius / 120
                )
                
                if skyViewModel.sunHorizontal.altitude > -0.5 {
                    Image("sun") // Assets内のsun.svgを使用
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .frame(width: 18, height: 18) // サイズを調整
                        .position(x: scaledSun.x, y: scaledSun.y)
                }
                
                // 月（三日月型を使用）
                let moon = skyViewModel.horizontalToPolar(
                    azimuth: skyViewModel.moonHorizontal.azimuth,
                    altitude: skyViewModel.moonHorizontal.altitude,
                    viewRadius: 120
                )
                
                // スケーリング
                let scaledMoon = CGPoint(
                    x: moon.x * viewRadius / 120,
                    y: moon.y * viewRadius / 120
                )
                
                if skyViewModel.moonHorizontal.altitude > -0.5 {
                    Image("moon") // Assets内のmoon.svgを使用
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .frame(width: 12, height: 12) // サイズを調整
                        .position(x: scaledMoon.x, y: scaledMoon.y)
                }
            }
            .contentShape(Circle()) // クリック判定を円形全体に
            .onTapGesture {
                showingSettings = true
            }
            .sheet(isPresented: $showingSettings) {
                SettingsView(skyViewModel: skyViewModel)
            }
        }
    }
}

