import SwiftUI

// MARK: - 円周に沿ったテキスト表示ビュー
struct CircularInfoTextView: View {
    @EnvironmentObject private var timeManager: TimeManager
    @EnvironmentObject private var skyViewModel: SkyViewModel
    let size: CGFloat
    
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                // 節気テキスト（左下）
                CircularText(
                    text: "\(timeManager.currentSolarTerm):\(timeManager.moonPhaseName)",
                    radius: size * 0.65,
                    startAngle: 210, // 左上から開始
                    size: size
                )
                
                
                // 手動調整中/現在時の表示（下部）
                let dateText = timeManager.isManualAdjusting ?
                    getManualAdjustmentDateString() : getCurrentDateTimeString()
                let dateColor = timeManager.isManualAdjusting ?
                    Color.cyan : Color.white.opacity(0.7)
                
                UnderCircularText(
                    text: dateText,
                    radius: size * 0.65, // 少し外側に配置
                    startAngle: 100, // 下部中央から開始
                    size: size,
                    customColor: dateColor,
                    customFontSize: size * (timeManager.isManualAdjusting ? 0.085 : 0.090)
                )
                
                
                .frame(width: size, height: size)
            }
        }
    }
    
    // 手動調整中の日付表示
        private func getManualAdjustmentDateString() -> String {
            let formatter = DateFormatter()
            formatter.dateFormat = "yyyy-MM-dd"
            return formatter.string(from: timeManager.currentDate)
        }
    
    // ★修正★ 手動調整中の色を年度オフセットに応じて変更
    private func getManualAdjustmentColor() -> Color {
        let yearOffset = timeManager.displayedYear - Calendar.current.component(.year, from: Date())
        
        if yearOffset > 0 {
            return Color.green // 未来年度は緑色
        } else if yearOffset < 0 {
            return Color.yellow // 過去年度は黄色
        } else {
            return Color.cyan // 現在年度はシアン色
        }
    }
 
    // 現在日時の表示（通常時）
        private func getCurrentDateTimeString() -> String {
            let formatter = DateFormatter()
            formatter.dateFormat = "yyyy-MM-dd"
            return formatter.string(from: Date()) // 実際の現在時刻を表示
        }
}

    

// MARK: - 円周に沿ったテキストコンポーネント
struct CircularText: View {
    let text: String
    let radius: CGFloat
    let startAngle: Double // 度数法
    let size: CGFloat
    
    var body: some View {
        ZStack {
            ForEach(Array(text.enumerated()), id: \.offset) { index, character in
                // 各文字の角度を計算
                let charAngle = startAngle + (Double(index) * characterSpacing)
                let angleRad = charAngle * .pi / 180
                
                // 文字の位置を計算
                let x = size / 2 + radius * cos(angleRad)
                let y = size / 2 + radius * sin(angleRad)
                
                Text(String(character))
                    .font(.system(size: fontSize, weight: .medium))
                    .foregroundColor(.white.opacity(0.9))
                    .rotationEffect(.degrees(charAngle + 90)) // 円の接線方向に回転
                    .position(x: x, y: y)
            }
        }
    }
    
    
    // 文字間隔（度数）
    private var characterSpacing: Double {
        // テキストの長さに応じて文字間隔を調整
        let baseSpacing = 8.0 // 基本間隔
        let lengthAdjustment = max(1.0, Double(text.count) / 6.0) // 長いテキストは間隔を狭める
        return baseSpacing / lengthAdjustment
    }
    
    // フォントサイズ
    private var fontSize: CGFloat {
        // 時計のサイズに応じてフォントサイズを調整
        return size * 0.060 // 時計サイズの5.5%
    }
}

// MARK: - 円弧に沿ったテキスト表示（代替実装）
struct ArcText: View {
    let text: String
    let radius: CGFloat
    let startAngle: Double
    let endAngle: Double
    let size: CGFloat
    
    var body: some View {
        ZStack {
            let totalAngle = endAngle - startAngle
            let characterCount = Double(text.count)
            
            ForEach(Array(text.enumerated()), id: \.offset) { index, character in
                let progress = Double(index) / max(1, characterCount - 1)
                let charAngle = startAngle + (totalAngle * progress)
                let angleRad = charAngle * .pi / 180
                
                let x = size / 2 + radius * cos(angleRad)
                let y = size / 2 + radius * sin(angleRad)
                
                Text(String(character))
                    .font(.system(size: size * 0.024, weight: .medium))
                    .foregroundColor(.white.opacity(0.9))
                    .rotationEffect(.degrees(charAngle + 90))
                    .position(x: x, y: y)
            }
        }
    }
}

// MARK: - 簡易版円周テキスト（パフォーマンス重視）
struct SimpleCircularText: View {
    let text: String
    let radius: CGFloat
    let centerAngle: Double // 中心角度
    let size: CGFloat
    
    var body: some View {
        let angleRad = centerAngle * .pi / 180
        let x = size / 2 + radius * cos(angleRad)
        let y = size / 2 + radius * sin(angleRad)
        
        Text(text)
            .font(.system(size: size * 0.024, weight: .medium))
            .foregroundColor(.white.opacity(0.9))
            .rotationEffect(.degrees(centerAngle + 90))
            .position(x: x, y: y)
    }
}


// MARK: - 円周に沿ったテキストコンポーネント
struct UnderCircularText: View {
    let text: String
    let radius: CGFloat
    let startAngle: Double // 度数法
    let size: CGFloat
    let customColor: Color?
    let customFontSize: CGFloat?
    
    // イニシャライザ
    init(text: String, radius: CGFloat, startAngle: Double, size: CGFloat, customColor: Color? = nil, customFontSize: CGFloat? = nil) {
        self.text = text
        self.radius = radius
        self.startAngle = startAngle
        self.size = size
        self.customColor = customColor
        self.customFontSize = customFontSize
    }
    
    var body: some View {
        ZStack {
            ForEach(Array(text.enumerated()), id: \.offset) { index, character in
                // 各文字の角度を計算
                let charAngle = startAngle - (Double(index) * characterSpacing)
                let angleRad = charAngle * .pi / 180
                
                // 文字の位置を計算
                let x = size / 2 + radius * cos(angleRad)
                let y = size / 2 + radius * sin(angleRad)
                
                Text(String(character))
                    .font(.system(size: actualFontSize, weight: .medium))
                    .foregroundColor(actualColor)
                    .rotationEffect(.degrees(charAngle - 90)) // 円の接線方向に回転（上が中心向き）
                    .position(x: x, y: y)
            }
        }
    }
    
    // 実際に使用する色
    private var actualColor: Color {
        return customColor ?? .white.opacity(0.9)
    }
    
    // 実際に使用するフォントサイズ
    private var actualFontSize: CGFloat {
        return customFontSize ?? fontSize
    }
    
    // 文字間隔（度数）
    private var characterSpacing: Double {
        // テキストの長さに応じて文字間隔を調整
        let baseSpacing = 8.0 // 基本間隔
        let lengthAdjustment = max(1.0, Double(text.count) / 6.0) // 長いテキストは間隔を狭める
        return baseSpacing / lengthAdjustment
    }
    
    // デフォルトのフォントサイズ
    private var fontSize: CGFloat {
        // 時計のサイズに応じてフォントサイズを調整
        return size * 0.024 // 時計サイズの2.4%
    }
}

