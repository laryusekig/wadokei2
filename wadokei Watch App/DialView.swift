import SwiftUI

// MARK: - Dial View (Rotating) with PNG Images
struct DialView: View {
    @EnvironmentObject private var timeManager: TimeManager
    
    var body: some View {
        GeometryReader { geometry in
            let size = min(geometry.size.width, geometry.size.height)
            
            ZStack {
                // 十二支の駒（PNG画像を使用）
                ForEach(0..<12) { index in
                    HourMarkView(index: index, size: size)
                        .environmentObject(timeManager)
                }
            }
        }
    }
}

// MARK: - Hour Mark View with PNG Images
struct HourMarkView: View {
    @EnvironmentObject private var timeManager: TimeManager
    let index: Int
    let size: CGFloat
    
    init(index: Int, size: CGFloat = 160) {
        self.index = index
        self.size = size
    }
    
    var body: some View {
        let angle = timeManager.getHourPosition(for: index)
        let radius: CGFloat = size * 0.42 // 文字盤の半径
        let center = size / 2
        
        // 駒の位置を計算
        let position = CGPoint(
            x: radius * cos(angle) + center,
            y: radius * sin(angle) + center
        )
        
        // PNG画像のファイル名を決定（子から始まって1.png, 2.png...）
        let imageNumber = getPNGImageNumber(for: index)
        let imageName = "\(imageNumber)"
        
        // PNG画像のサイズ
        let imageSize = size * 0.1 // 画像サイズを適切に調整
        
        return Image(imageName)
            .resizable()
            .aspectRatio(contentMode: .fit)
            .frame(width: imageSize, height: imageSize)
            .rotationEffect(Angle(radians: angle + .pi/2)) // 外向きに回転
            .position(position)
    }
    
    // indexから対応するPNG画像番号を取得
    private func getPNGImageNumber(for index: Int) -> Int {
        // TimeManager.hourNames の配列は以下の順序：
        // ["六", "七", "八", "午", "八", "七", "六", "五", "四", "子", "四", "五"]
        // indexが9の時が"子"で、これを1.pngにマッピング
        
        // 子（index: 9）を起点として1から12の番号を割り当て
        let childIndex = 9 // "子"のindex
        
        // 子を1として、時計回りに番号を割り当て
        var pngNumber: Int
        if index >= childIndex {
            pngNumber = index - childIndex + 1
        } else {
            pngNumber = index + (12 - childIndex) + 1
        }
        
        return pngNumber
    }
}
