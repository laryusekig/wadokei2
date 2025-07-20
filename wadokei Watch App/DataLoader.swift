// DataLoader.swift
import Foundation

class DataLoader {
    
    // 恒星データを読み込む
    static func loadStars() -> [Star] {
        var stars: [Star] = []
        
        guard let path = Bundle.main.path(forResource: "starData1263", ofType: "csv") else {
            return createFallbackStars() // フォールバック用のサンプルデータ
        }
        
        do {
            let content = try String(contentsOfFile: path, encoding: .utf8)
            let lines = content.components(separatedBy: .newlines)
                .filter { !$0.isEmpty && !$0.hasPrefix("#") } // 空行とコメント行を除外
            
            
            for (lineIndex, line) in lines.enumerated() {
                let columns = line.components(separatedBy: ",")
                
                // CSV形式に応じて列数をチェック
                if columns.count >= 9 {
                    // 数値変換を安全に行う
                    guard let id = Int(columns[4].trimmingCharacters(in: .whitespaces)),
                          let v1 = Double(columns[1].trimmingCharacters(in: .whitespaces)),
                          let v2 = Double(columns[2].trimmingCharacters(in: .whitespaces)),
                          let ra = Double(columns[6].trimmingCharacters(in: .whitespaces)),
                          let dec = Double(columns[7].trimmingCharacters(in: .whitespaces)),
                          let magnitude = Double(columns[5].trimmingCharacters(in: .whitespaces)),
                          let colorIndex = Double(columns[8].trimmingCharacters(in: .whitespaces)) else {
                        continue
                    }
                    
                    stars.append(Star(
                        id: id,
                        properMotionRA: v1,
                        properMotionDC: v2,
                        ra: ra,
                        dec: dec,
                        magnitude: magnitude,
                        colorIndex: colorIndex
                    ))
                } else {
                }
            }
            
            
        } catch {
            return createFallbackStars()
        }
        
        return stars
    }
    
    // 星座線データを読み込む
    static func loadConstellationLines() -> [ConstellationLine] {
        var lines: [ConstellationLine] = []
        
        guard let path = Bundle.main.path(forResource: "cons_lineData", ofType: "csv") else {
           return createFallbackConstellationLines()
        }
        
        do {
            let content = try String(contentsOfFile: path, encoding: .utf8)
            let csvLines = content.components(separatedBy: .newlines)
                .filter { !$0.isEmpty && !$0.hasPrefix("#") }
            
           
            for (lineIndex, line) in csvLines.enumerated() {
                let columns = line.components(separatedBy: ",")
                
                if columns.count >= 9 {
                    guard let sRA = Double(columns[1].trimmingCharacters(in: .whitespaces)),
                          let sDec = Double(columns[2].trimmingCharacters(in: .whitespaces)),
                          let sV1 = Double(columns[3].trimmingCharacters(in: .whitespaces)),
                          let sV2 = Double(columns[4].trimmingCharacters(in: .whitespaces)),
                          let eRA = Double(columns[5].trimmingCharacters(in: .whitespaces)),
                          let eDec = Double(columns[6].trimmingCharacters(in: .whitespaces)),
                          let eV1 = Double(columns[7].trimmingCharacters(in: .whitespaces)),
                          let eV2 = Double(columns[8].trimmingCharacters(in: .whitespaces)) else {
                        continue
                    }
                    
                    lines.append(ConstellationLine(
                        startRA: sRA,
                        startDec: sDec,
                        startV1: sV1,
                        startV2: sV2,
                        endRA: eRA,
                        endDec: eDec,
                        endV1: eV1,
                        endV2: eV2
                    ))
                } else {

                }
            }
            

            
        } catch {

            return createFallbackConstellationLines()
        }
        
        return lines
    }
    
    // 星座名データを読み込む
    static func loadConstellationNames() -> [ConstellationName] {
        var names: [ConstellationName] = []
        
        guard let path = Bundle.main.path(forResource: "cons_nameData", ofType: "csv") else {

            return createFallbackConstellationNames()
        }
        
        do {
            let content = try String(contentsOfFile: path, encoding: .utf8)
            let csvLines = content.components(separatedBy: .newlines)
                .filter { !$0.isEmpty && !$0.hasPrefix("#") }
            

            
            for (lineIndex, line) in csvLines.enumerated() {
                let columns = line.components(separatedBy: ",")
                
                if columns.count >= 4 {
                    let name = columns[0].trimmingCharacters(in: .whitespaces)
                    
                    guard let raHour = Double(columns[1].trimmingCharacters(in: .whitespaces)),
                          let raMin = Double(columns[2].trimmingCharacters(in: .whitespaces)),
                          let dec = Double(columns[3].trimmingCharacters(in: .whitespaces)) else {

                        continue
                    }
                    
                    // 時分から度に変換: (時 * 15) + (分 * 0.25)
                    let ra = raHour * 15.0 + raMin * 0.25
                    
                    names.append(ConstellationName(
                        name: name,
                        ra: ra,
                        dec: dec
                    ))
                } else {

                }
            }
            

            
        } catch {

            return createFallbackConstellationNames()
        }
        
        return names
    }
    
    // MARK: - フォールバック用サンプルデータ
    
    private static func createFallbackStars() -> [Star] {

        return [
            // 夏の大三角
            Star(id: 1, properMotionRA: 200.94, properMotionDC: 286.23, ra: 279.234, dec: 38.784, magnitude: 0.03, colorIndex: 0.00), // ベガ
            Star(id: 2, properMotionRA: 536.82, properMotionDC: 385.29, ra: 297.696, dec: 8.868, magnitude: 0.77, colorIndex: 0.22), // アルタイル
            Star(id: 3, properMotionRA: 1.56, properMotionDC: 1.55, ra: 310.358, dec: 45.280, magnitude: 1.25, colorIndex: 0.09), // デネブ
            
            // 冬の大三角
            Star(id: 4, properMotionRA: 27.33, properMotionDC: 10.86, ra: 88.793, dec: 7.407, magnitude: 0.50, colorIndex: 1.85), // ベテルギウス
            Star(id: 5, properMotionRA: 1.31, properMotionDC: -0.56, ra: 95.988, dec: -9.406, magnitude: 0.86, colorIndex: -0.03), // シリウス
            Star(id: 6, properMotionRA: 16.77, properMotionDC: -9.91, ra: 114.825, dec: 5.225, magnitude: 0.34, colorIndex: 0.42), // プロキオン
            
            // 北斗七星の一部
            Star(id: 7, properMotionRA: -121.23, properMotionDC: -22.01, ra: 165.932, dec: 61.751, magnitude: 1.79, colorIndex: 1.06), // ドゥベー
            Star(id: 8, properMotionRA: 81.66, properMotionDC: 33.74, ra: 165.460, dec: 56.077, magnitude: 2.37, colorIndex: 0.05), // メラク
            
            // カシオペア座の一部
            Star(id: 9, properMotionRA: 50.36, properMotionDC: -32.13, ra: 10.127, dec: 56.537, magnitude: 2.23, colorIndex: 1.17), // シェダル
            Star(id: 10, properMotionRA: 523.39, properMotionDC: -180.42, ra: 0.945, dec: 59.150, magnitude: 2.27, colorIndex: 0.34), // カフ
        ]
    }
    
    private static func createFallbackConstellationLines() -> [ConstellationLine] {

        return [
            // 夏の大三角の線
            ConstellationLine(startRA: 279.234, startDec: 38.784, startV1: 200.94, startV2: 286.23,
                            endRA: 297.696, endDec: 8.868, endV1: 536.82, endV2: 385.29), // ベガ-アルタイル
            ConstellationLine(startRA: 297.696, startDec: 8.868, startV1: 536.82, startV2: 385.29,
                            endRA: 310.358, endDec: 45.280, endV1: 1.56, endV2: 1.55), // アルタイル-デネブ
            ConstellationLine(startRA: 310.358, startDec: 45.280, startV1: 1.56, startV2: 1.55,
                            endRA: 279.234, endDec: 38.784, endV1: 200.94, endV2: 286.23), // デネブ-ベガ
            
            // 冬の大三角の線
            ConstellationLine(startRA: 88.793, startDec: 7.407, startV1: 27.33, startV2: 10.86,
                            endRA: 95.988, endDec: -9.406, endV1: 1.31, endV2: -0.56), // ベテルギウス-シリウス
            ConstellationLine(startRA: 95.988, startDec: -9.406, startV1: 1.31, startV2: -0.56,
                            endRA: 114.825, endDec: 5.225, endV1: 16.77, endV2: -9.91), // シリウス-プロキオン
            ConstellationLine(startRA: 114.825, startDec: 5.225, startV1: 16.77, startV2: -9.91,
                            endRA: 88.793, endDec: 7.407, endV1: 27.33, endV2: 10.86), // プロキオン-ベテルギウス
        ]
    }
    
    private static func createFallbackConstellationNames() -> [ConstellationName] {

        return [
            ConstellationName(name: "こと座", ra: 284.0, dec: 40.0),
            ConstellationName(name: "わし座", ra: 300.0, dec: 10.0),
            ConstellationName(name: "はくちょう座", ra: 310.0, dec: 45.0),
            ConstellationName(name: "オリオン座", ra: 90.0, dec: 5.0),
            ConstellationName(name: "おおいぬ座", ra: 100.0, dec: -20.0),
            ConstellationName(name: "こいぬ座", ra: 115.0, dec: 5.0),
            ConstellationName(name: "おおぐま座", ra: 170.0, dec: 55.0),
            ConstellationName(name: "カシオペア座", ra: 15.0, dec: 60.0),
        ]
    }
}
