// StarModels.swift
import Foundation
import SwiftUI

// 恒星データ (starData1263.csvに対応)
struct Star: Identifiable {
    let id: Int
    let properMotionRA: Double // V1
    let properMotionDC: Double // V2
    var ra: Double             // 赤経 (Right Ascension)
    var dec: Double            // 赤緯 (Declination)
    let magnitude: Double
    let colorIndex: Double
}

// 星座線データ (cons_lineData.csvに対応)
struct ConstellationLine {
    var startRA: Double
    var startDec: Double
    let startV1: Double
    let startV2: Double
    var endRA: Double
    var endDec: Double
    let endV1: Double
    let endV2: Double
}

// 星座名データ (cons_nameData.csvに対応)
struct ConstellationName {
    let name: String
    let ra: Double
    let dec: Double
}

// 画面に描画するための座標情報
struct ScreenStar {
    let point: CGPoint
    let radius: CGFloat
    let color: Color
}

struct ScreenLine {
    let startPoint: CGPoint
    let endPoint: CGPoint
}

struct ScreenConstellationName {
    let point: CGPoint
    let name: String
}
