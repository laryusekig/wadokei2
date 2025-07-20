import SwiftUI

// MARK: - Time Marker View (Fixed at top)
struct TimeMarkerView: View {
    let size: CGFloat
    
    init(size: CGFloat) {
        self.size = size
    }
    
    var body: some View {
        Image("time_marker") // Assets内のSVGファイル
            .resizable()
            .aspectRatio(contentMode: .fit)
            .frame(width: size * 0.35, height: size * 0.35)
            .position(x: size / 2, y: size * -0.14)
            .foregroundColor(.red)
    }
}
