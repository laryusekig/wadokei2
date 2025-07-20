import SwiftUI

// MARK: - 和時計ビュー更新（DetailedSkyView統合版 + 歩数表示 + 円周テキスト）
struct WadokeiClockView: View {
    @EnvironmentObject private var timeManager: TimeManager
    @EnvironmentObject private var skyViewModel: SkyViewModel
    
    var body: some View {
        GeometryReader { geometry in
            let size = min(geometry.size.width, geometry.size.height)
            
            ZStack {
                
                // 外枠
                Circle()
                    .stroke(Color.brown, lineWidth: size * 0.02)
                
                // 昼夜のドーナツ型背景
                DayNightDonutView()
                    .environmentObject(timeManager)
                
                // 回転する文字盤
                DialView()
                    .environmentObject(timeManager)
                    .rotationEffect(.degrees(-timeManager.dialRotationDegrees))
                
                // 外側の目盛り（刻の10分割）
                TickMarksView(size: size)
                    .environmentObject(timeManager)
                
                // ★新規追加★ 歩数表示リング（文字盤と一緒に回転）
                RotatingStepRingView(size: size)
                    .environmentObject(timeManager)
                
                // 季節針
                SeasonHandView(size: size)
                    .environmentObject(timeManager)
                    .zIndex(2) // 前面に表示
                    .offset(x: 0, y: -size * 0.14)
                
                // 詳細な天体表示ビュー（星座データ統合版）
                DetailedSkyView()
                    .frame(width: size * 0.55, height: size * 0.55)//0.48
                    .environmentObject(skyViewModel)
                
                // 24節気の色の帯（円盤の外側）
                SolarTermsRingView()
                    .frame(width: size * 0.725, height: size * 0.725)
                
                // 固定の時刻指示針（上部）
                TimeMarkerView(size: size)
                
                // 中央の小さな赤丸表示（装飾用）
                CenterRedDotView(size: size)
                    .zIndex(2) // 前面に表示
                
                // 節気ドーナツ上を移動する月の満ち欠け表示
                SeasonalMoonPhaseView(size: size)
                    .environmentObject(timeManager)
                    .zIndex(3) // 前面に表示
                
                // ★新規追加★ 円周に沿った情報テキスト（下部）
                CircularInfoTextView(size: size)
                    .environmentObject(timeManager)
                    .environmentObject(skyViewModel)
                    .zIndex(4) // 最前面に表示
                

                
            }
            .frame(width: size, height: size)
            .position(x: geometry.size.width/2, y: geometry.size.height/2)
//            .onTapGesture {
//                // タップで1日の動きを10秒で再現
//                timeManager.startDayAnimation()
//            }
        }
    }
}


