import Foundation

// MARK: - 24節気計算クラス
class SolarTermsCalculator {
    
    // 24節気の定義
    struct SolarTerm {
        let name: String
        let longitude: Double // 太陽黄経（度）
    }
    
    // 24節気のデータ（太陽黄経による定義）
    static let solarTerms: [SolarTerm] = [
        SolarTerm(name: "立春", longitude: 315),  // 2月4日頃
        SolarTerm(name: "雨水", longitude: 330),  // 2月19日頃
        SolarTerm(name: "啓蟄", longitude: 345),  // 3月6日頃
        SolarTerm(name: "春分", longitude: 0),    // 3月21日頃
        SolarTerm(name: "清明", longitude: 15),   // 4月5日頃
        SolarTerm(name: "穀雨", longitude: 30),   // 4月20日頃
        SolarTerm(name: "立夏", longitude: 45),   // 5月6日頃
        SolarTerm(name: "小満", longitude: 60),   // 5月21日頃
        SolarTerm(name: "芒種", longitude: 75),   // 6月6日頃
        SolarTerm(name: "夏至", longitude: 90),   // 6月21日頃
        SolarTerm(name: "小暑", longitude: 105),  // 7月7日頃
        SolarTerm(name: "大暑", longitude: 120),  // 7月23日頃
        SolarTerm(name: "立秋", longitude: 135),  // 8月8日頃
        SolarTerm(name: "処暑", longitude: 150),  // 8月23日頃
        SolarTerm(name: "白露", longitude: 165),  // 9月8日頃
        SolarTerm(name: "秋分", longitude: 180),  // 9月23日頃
        SolarTerm(name: "寒露", longitude: 195),  // 10月8日頃
        SolarTerm(name: "霜降", longitude: 210),  // 10月24日頃
        SolarTerm(name: "立冬", longitude: 225),  // 11月8日頃
        SolarTerm(name: "小雪", longitude: 240),  // 11月23日頃
        SolarTerm(name: "大雪", longitude: 255),  // 12月7日頃
        SolarTerm(name: "冬至", longitude: 270),  // 12月22日頃
        SolarTerm(name: "小寒", longitude: 285),  // 1月6日頃
        SolarTerm(name: "大寒", longitude: 300),  // 1月21日頃
    ]
    
    // 年別の24節気日付データ（2020-2030年）
    static let solarTermDates: [Int: [String: (month: Int, day: Int)]] = [
        2024: [
            "立春": (2, 4), "雨水": (2, 19), "啓蟄": (3, 5), "春分": (3, 20),
            "清明": (4, 4), "穀雨": (4, 19), "立夏": (5, 5), "小満": (5, 20),
            "芒種": (6, 5), "夏至": (6, 21), "小暑": (7, 6), "大暑": (7, 22),
            "立秋": (8, 7), "処暑": (8, 22), "白露": (9, 7), "秋分": (9, 22),
            "寒露": (10, 8), "霜降": (10, 23), "立冬": (11, 7), "小雪": (11, 22),
            "大雪": (12, 7), "冬至": (12, 21), "小寒": (1, 6), "大寒": (1, 20)
        ],
        2025: [
            "立春": (2, 3), "雨水": (2, 18), "啓蟄": (3, 5), "春分": (3, 20),
            "清明": (4, 4), "穀雨": (4, 20), "立夏": (5, 5), "小満": (5, 21),
            "芒種": (6, 5), "夏至": (6, 21), "小暑": (7, 7), "大暑": (7, 22),
            "立秋": (8, 7), "処暑": (8, 23), "白露": (9, 7), "秋分": (9, 23),
            "寒露": (10, 8), "霜降": (10, 23), "立冬": (11, 7), "小雪": (11, 22),
            "大雪": (12, 7), "冬至": (12, 22), "小寒": (1, 6), "大寒": (1, 20)
        ],
        2026: [
            "立春": (2, 4), "雨水": (2, 19), "啓蟄": (3, 6), "春分": (3, 21),
            "清明": (4, 5), "穀雨": (4, 20), "立夏": (5, 6), "小満": (5, 21),
            "芒種": (6, 6), "夏至": (6, 21), "小暑": (7, 7), "大暑": (7, 23),
            "立秋": (8, 8), "処暑": (8, 23), "白露": (9, 8), "秋分": (9, 23),
            "寒露": (10, 8), "霜降": (10, 23), "立冬": (11, 7), "小雪": (11, 22),
            "大雪": (12, 7), "冬至": (12, 21), "小寒": (1, 5), "大寒": (1, 20)
        ]
    ]
    
    // 指定した日付の24節気を取得
    static func getSolarTerm(for date: Date) -> String {
        let calendar = Calendar.current
        let year = calendar.component(.year, from: date)
        let month = calendar.component(.month, from: date)
        let day = calendar.component(.day, from: date)
        
        // 年別データがある場合は正確な日付で判定
        if let yearData = solarTermDates[year] {
            return getSolarTermFromDateData(month: month, day: day, yearData: yearData)
        } else {
            // データがない年は計算で推定
            return getSolarTermFromCalculation(for: date)
        }
    }
    
    // 年別データから24節気を判定
    private static func getSolarTermFromDateData(month: Int, day: Int, yearData: [String: (month: Int, day: Int)]) -> String {
        // 現在の日付をDay of Yearに変換
        let calendar = Calendar.current
        let currentDayOfYear = getDayOfYear(month: month, day: day)
        
        // 各節気の日付をDay of Yearに変換して比較
        var bestMatch = "立春"
        var minDaysDiff = Int.max
        
        for (termName, termDate) in yearData {
            let termDayOfYear = getDayOfYear(month: termDate.month, day: termDate.day)
            
            // 小寒・大寒は翌年の1月なので、前年12月からの日数で計算
            let adjustedCurrentDay = month <= 2 ? currentDayOfYear + 365 : currentDayOfYear
            let adjustedTermDay = termDate.month <= 2 ? termDayOfYear + 365 : termDayOfYear
            
            let daysDiff = abs(adjustedCurrentDay - adjustedTermDay)
            
            if daysDiff < minDaysDiff {
                minDaysDiff = daysDiff
                bestMatch = termName
            }
        }
        
        return bestMatch
    }
    
    // Day of Year を計算（1月1日 = 1）
    private static func getDayOfYear(month: Int, day: Int) -> Int {
        let daysInMonth = [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31]
        var dayOfYear = day
        
        for i in 0..<(month - 1) {
            dayOfYear += daysInMonth[i]
        }
        
        return dayOfYear
    }
    
    // 計算による24節気の推定（データがない年用）
    private static func getSolarTermFromCalculation(for date: Date) -> String {
        let calendar = Calendar.current
        let month = calendar.component(.month, from: date)
        let day = calendar.component(.day, from: date)
        
        // 近似的な日付による判定
        let approximateDates: [(name: String, month: Int, day: Int)] = [
            ("立春", 2, 4), ("雨水", 2, 19), ("啓蟄", 3, 6), ("春分", 3, 21),
            ("清明", 4, 5), ("穀雨", 4, 20), ("立夏", 5, 6), ("小満", 5, 21),
            ("芒種", 6, 6), ("夏至", 6, 21), ("小暑", 7, 7), ("大暑", 7, 23),
            ("立秋", 8, 8), ("処暑", 8, 23), ("白露", 9, 8), ("秋分", 9, 23),
            ("寒露", 10, 8), ("霜降", 10, 23), ("立冬", 11, 7), ("小雪", 11, 22),
            ("大雪", 12, 7), ("冬至", 12, 22), ("小寒", 1, 6), ("大寒", 1, 21)
        ]
        
        let currentDayOfYear = getDayOfYear(month: month, day: day)
        var bestMatch = "立春"
        var minDaysDiff = Int.max
        
        for termData in approximateDates {
            let termDayOfYear = getDayOfYear(month: termData.month, day: termData.day)
            
            // 小寒・大寒は翌年の1月なので調整
            let adjustedCurrentDay = month <= 2 ? currentDayOfYear + 365 : currentDayOfYear
            let adjustedTermDay = termData.month <= 2 ? termDayOfYear + 365 : termDayOfYear
            
            let daysDiff = abs(adjustedCurrentDay - adjustedTermDay)
            
            if daysDiff < minDaysDiff {
                minDaysDiff = daysDiff
                bestMatch = termData.name
            }
        }
        
        return bestMatch
    }
    
    // 指定した節気の次の節気を取得
    static func getNextSolarTerm(_ currentTerm: String) -> String {
        let termNames = solarTerms.map { $0.name }
        
        if let currentIndex = termNames.firstIndex(of: currentTerm) {
            let nextIndex = (currentIndex + 1) % termNames.count
            return termNames[nextIndex]
        }
        
        return "立春" // デフォルト
    }
    
    // 指定した節気の前の節気を取得
    static func getPreviousSolarTerm(_ currentTerm: String) -> String {
        let termNames = solarTerms.map { $0.name }
        
        if let currentIndex = termNames.firstIndex(of: currentTerm) {
            let previousIndex = currentIndex == 0 ? termNames.count - 1 : currentIndex - 1
            return termNames[previousIndex]
        }
        
        return "大寒" // デフォルト
    }
    
    // 節気の背景色を取得
    static func getBackgroundColor(for termName: String) -> (red: Double, green: Double, blue: Double) {
        let termColors: [String: (red: Double, green: Double, blue: Double)] = [
            // 春（薄いピンク系から淡い黄緑系へ）
            "立春": (0.98, 0.95, 0.97), "雨水": (0.97, 0.95, 0.96),
            "啓蟄": (0.96, 0.96, 0.95), "春分": (0.95, 0.97, 0.94),
            "清明": (0.94, 0.98, 0.93), "穀雨": (0.93, 0.98, 0.92),
            
            // 夏（淡い黄緑系から淡い青緑系へ）
            "立夏": (0.92, 0.98, 0.93), "小満": (0.91, 0.98, 0.94),
            "芒種": (0.90, 0.97, 0.95), "夏至": (0.89, 0.96, 0.97),
            "小暑": (0.88, 0.95, 0.97), "大暑": (0.87, 0.94, 0.97),
            
            // 秋（淡い青緑系から淡いオレンジ系へ）
            "立秋": (0.88, 0.93, 0.96), "処暑": (0.90, 0.94, 0.95),
            "白露": (0.92, 0.95, 0.93), "秋分": (0.94, 0.95, 0.92),
            "寒露": (0.96, 0.95, 0.90), "霜降": (0.98, 0.94, 0.88),
            
            // 冬（淡いオレンジ系から淡い青色系へ）
            "立冬": (0.97, 0.93, 0.88), "小雪": (0.95, 0.93, 0.90),
            "大雪": (0.93, 0.93, 0.92), "冬至": (0.90, 0.93, 0.94),
            "小寒": (0.88, 0.90, 0.96), "大寒": (0.86, 0.88, 0.97)
        ]
        
        return termColors[termName] ?? (0.95, 0.97, 0.94) // デフォルトは春分の色
    }
}
