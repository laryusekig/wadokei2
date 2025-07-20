import SwiftUI

// MARK: - Season Hand View
struct SeasonHandView: View {
    @EnvironmentObject private var timeManager: TimeManager
    let size: CGFloat

    init(size: CGFloat = 160) {
        self.size = size
    }
    
    var body: some View {
        // SVG画像のファイル名を指定します
        // 例: SVGファイル名が "ClockHand.svg" の場合
        Image("ClockHand") // ここにSVGファイルの名前を指定
            .resizable() // 親ビューに合わせてサイズ変更可能にする
            .aspectRatio(contentMode: .fit) // または .fill、適切なアスペクト比を維持
            .frame(width: size * 0.30, height: size * 0.30 * (1.30)) // 必要に応じて調整

        // ここで時計の針の基点となる位置に移動させ、回転させる
            .rotationEffect(.degrees(timeManager.seasonHandDegrees), anchor: UnitPoint(x: 0.500, y: 0.857)) //.bottom 回転の中心を必要に応じて調整
        
    }
    
}
    
