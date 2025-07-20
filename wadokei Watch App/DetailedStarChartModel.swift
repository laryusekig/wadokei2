// DetailedStarChartModel.swift
import SwiftUI
import Combine

class DetailedStarChartModel: ObservableObject {
    // MARK: - Input Properties
    @Published var observationDate: Date = Date() {
        didSet {
            if observationDate != oldValue {
                debounceCalculation()
            }
        }
    }
    @Published var latitude: Double = 35.6762 {
        didSet {
            if latitude != oldValue {
                debounceCalculation()
            }
        }
    }
    @Published var longitude: Double = 139.6503 {
        didSet {
            if longitude != oldValue {
                debounceCalculation()
            }
        }
    }
    
    // MARK: - Output Properties for View
    @Published var screenStars: [ScreenStar] = []
    @Published var screenLines: [ScreenLine] = []
    @Published var screenConstellationNames: [ScreenConstellationName] = []
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?
    
    // MARK: - Data Storage
    private var stars: [Star] = []
    private var constellationLines: [ConstellationLine] = []
    private var constellationNames: [ConstellationName] = []
    
    // MARK: - Performance Optimization
    private var cancellables = Set<AnyCancellable>()
    private var calculationWorkItem: DispatchWorkItem?
    private let calculationQueue = DispatchQueue(label: "star.calculation", qos: .userInitiated)
    
    // ★追加★ アニメーション中フラグ
    private var isAnimating = false
    
    // MARK: - Configuration
    private let maxStarMagnitude: Double = 3.0 // 表示する星の最大等級
    private let minStarMagnitude: Double = -1.5 // 表示する星の最小等級
    
    init() {
        loadDataAsync()
    }
    
    // MARK: - Data Loading
    private func loadDataAsync() {
        isLoading = true
        errorMessage = nil
        
        calculationQueue.async { [weak self] in
            let stars = DataLoader.loadStars()
            let lines = DataLoader.loadConstellationLines()
            let names = DataLoader.loadConstellationNames()
            
            DispatchQueue.main.async {
                self?.stars = stars
                self?.constellationLines = lines
                self?.constellationNames = names
                self?.isLoading = false
                
                if stars.isEmpty && lines.isEmpty {
                    self?.errorMessage = "星座データの読み込みに失敗しました"
                } else {
                    self?.errorMessage = nil
                    self?.calculatePositions()
                }
               

                
            }
        }
    }
    
    // MARK: - Debounced Calculation
    private func debounceCalculation() {
        // ★修正★ アニメーション中は即座に計算
        if isAnimating {
            calculatePositions()
            return
        }
        
        calculationWorkItem?.cancel()
        
        calculationWorkItem = DispatchWorkItem { [weak self] in
            self?.calculatePositions()
        }
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1, execute: calculationWorkItem!)
    }
    
    // ★追加★ 強制計算メソッド（アニメーション用）
    func forceCalculatePositions() {
        isAnimating = true
        calculatePositions()
        
        // 少し遅延してアニメーションフラグをリセット
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
            self?.isAnimating = false
        }
    }
    
    // MARK: - Main Calculation Method
    func calculatePositions() {
        guard !isLoading && !stars.isEmpty else { return }
        
        // ★修正★ アニメーション中はメインスレッドで即座に計算
        if isAnimating {
            performCalculation()
        } else {
            calculationQueue.async { [weak self] in
                self?.performCalculation()
            }
        }
        
        
        
    }
    
    // ★追加★ 実際の計算処理を分離
    private func performCalculation() {
        let (jd, century, _) = self.calculateJulianDay(from: self.observationDate)
        let siderealTime = self.calculateSiderealTime(jd: jd, long: self.longitude)
        
        // 恒星の計算
        let calculatedStars = self.calculateStarPositions(
            stars: self.stars,
            century: century,
            siderealTime: siderealTime
        )
        
        // 星座線の計算
        let calculatedLines = self.calculateConstellationLines(
            lines: self.constellationLines,
            century: century,
            siderealTime: siderealTime
        )
        
        // 星座名の計算（表示しないためコメントアウト）
        /*
        let calculatedNames = self.calculateConstellationNames(
            names: self.constellationNames,
            century: century,
            siderealTime: siderealTime
        )
        */
        let calculatedNames: [ScreenConstellationName] = [] // 空の配列
        
        // メインスレッドでUI更新
        if Thread.isMainThread {
            self.screenStars = calculatedStars
            self.screenLines = calculatedLines
            self.screenConstellationNames = calculatedNames
        } else {
            DispatchQueue.main.async {
                self.screenStars = calculatedStars
                self.screenLines = calculatedLines
                self.screenConstellationNames = calculatedNames
            }
        }
        

    }
    
    // MARK: - Star Position Calculation
    private func calculateStarPositions(
        stars: [Star],
        century: Double,
        siderealTime: Double
    ) -> [ScreenStar] {
        var calculatedStars: [ScreenStar] = []
        
        for star in stars {
            // 等級フィルタリング
            guard star.magnitude >= minStarMagnitude && star.magnitude <= maxStarMagnitude else {
                continue
            }
            
            // 固有運動補正
            let (newRA, newDC) = applyProperMotion(
                ra: star.ra,
                dc: star.dec,
                v1: star.properMotionRA,
                v2: star.properMotionDC,
                century: century
            )
            
            // 方向余弦計算
            var directionCosine = calculateDirectionCosine(alpha: newRA, delta: newDC)
            
            // 歳差補正
            directionCosine = applyPrecession(ad: directionCosine, century: century)
            
            // 地平座標変換
            let (altitude, azimuth) = convertToHorizontalCoordinates(
                ad: directionCosine,
                st: siderealTime,
                lat: latitude
            )
            
            // 地平線より上の星のみ表示
            if altitude > 0 {
                calculatedStars.append(
                    ScreenStar(
                        point: CGPoint(x: azimuth, y: altitude),
                        radius: starSize(from: star.magnitude),
                        color: starColor(from: star.colorIndex)
                    )
                )
            }
        }
        
        return calculatedStars
    }
    
    // MARK: - Constellation Line Calculation
    private func calculateConstellationLines(
        lines: [ConstellationLine],
        century: Double,
        siderealTime: Double
    ) -> [ScreenLine] {
        var calculatedLines: [ScreenLine] = []
        
        for line in lines {
            // 線の開始点
            let (startRA, startDec) = applyProperMotion(
                ra: line.startRA,
                dc: line.startDec,
                v1: line.startV1,
                v2: line.startV2,
                century: century
            )
            var startDCos = calculateDirectionCosine(alpha: startRA, delta: startDec)
            startDCos = applyPrecession(ad: startDCos, century: century)
            let (startAlt, startAz) = convertToHorizontalCoordinates(
                ad: startDCos,
                st: siderealTime,
                lat: latitude
            )
            
            // 線の終了点
            let (endRA, endDec) = applyProperMotion(
                ra: line.endRA,
                dc: line.endDec,
                v1: line.endV1,
                v2: line.endV2,
                century: century
            )
            var endDCos = calculateDirectionCosine(alpha: endRA, delta: endDec)
            endDCos = applyPrecession(ad: endDCos, century: century)
            let (endAlt, endAz) = convertToHorizontalCoordinates(
                ad: endDCos,
                st: siderealTime,
                lat: latitude
            )
            
            // 両端が地平線より上にある線のみ表示
            if startAlt > 0 && endAlt > 0 {
                // 方位角の差が大きすぎる場合（画面端をまたぐ）は描画しない
                let azimuthDiff = abs(startAz - endAz)
                let wrappedDiff = min(azimuthDiff, 360.0 - azimuthDiff)
                
                if wrappedDiff < 180.0 {
                    calculatedLines.append(
                        ScreenLine(
                            startPoint: CGPoint(x: startAz, y: startAlt),
                            endPoint: CGPoint(x: endAz, y: endAlt)
                        )
                    )
                }
            }
        }
        
        return calculatedLines
    }
    
    // MARK: - Constellation Name Calculation
    private func calculateConstellationNames(
        names: [ConstellationName],
        century: Double,
        siderealTime: Double
    ) -> [ScreenConstellationName] {
        var calculatedNames: [ScreenConstellationName] = []
        
        for conName in names {
            var dCos = calculateDirectionCosine(alpha: conName.ra, delta: conName.dec)
            dCos = applyPrecession(ad: dCos, century: century)
            let (altitude, azimuth) = convertToHorizontalCoordinates(
                ad: dCos,
                st: siderealTime,
                lat: latitude
            )
            
            // 地平線より上の星座名のみ表示
            if altitude > 10 { // 少し高い位置にある星座名のみ表示
                calculatedNames.append(
                    ScreenConstellationName(
                        point: CGPoint(x: azimuth, y: altitude),
                        name: conName.name
                    )
                )
            }
        }
        
        return calculatedNames
    }
    
    // MARK: - Astronomical Calculations
    
    private func calculateJulianDay(from date: Date) -> (jd: Double, century: Double, year: Int) {
         // UTC時間帯を使用してユリウス日を計算
         let utcCalendar = Calendar(identifier: .gregorian)
         var cal = utcCalendar
         cal.timeZone = TimeZone(identifier: "UTC")!
         
         let y = cal.component(.year, from: date)
         let m = cal.component(.month, from: date)
         let d = cal.component(.day, from: date)
         let h = cal.component(.hour, from: date)
         let min = cal.component(.minute, from: date)
         let sec = cal.component(.second, from: date)

         var year = y
         var month = m
         
         if month <= 2 {
             year -= 1
             month += 12
         }
         
         let A = floor(Double(year) / 100.0)
         let B = 2 - A + floor(A / 4.0)
         
         let dayFraction = Double(d) + (Double(h) + Double(min) / 60.0 + Double(sec) / 3600.0) / 24.0
         
         let jd = floor(365.25 * Double(year + 4716)) +
                  floor(30.6001 * Double(month + 1)) +
                  dayFraction + B - 1524.5
         let century = (jd - 2451545.0) / 36525.0 // J2000.0基準
         
         return (jd, century, y)
     }
    
    private func calculateSiderealTime(jd: Double, long: Double) -> Double {
        let T = ((jd - 2451545.0 ) / 36525.0)
        var st = 280.46061837 + 360.98564736629 * (jd - 2451545.0) +
                 0.000387933 * T * T - T * T * T / 38710000.0
        st += long
        st = st.truncatingRemainder(dividingBy: 360.0)
        if st < 0 { st += 360.0 }
        return st
    }
    
    private func calculateDirectionCosine(alpha: Double, delta: Double) -> (l: Double, m: Double, n: Double) {
        let a = alpha * .pi / 180.0
        let d = delta * .pi / 180.0
        let l = cos(a) * cos(d)
        let m = sin(a) * cos(d)
        let n = sin(d)
        return (l, m, n)
    }
    
    private func convertToHorizontalCoordinates(
        ad: (l: Double, m: Double, n: Double),
        st: Double,
        lat: Double
    ) -> (h: Double, A: Double) {
        let sT = sin(st * .pi / 180.0)
        let cT = cos(st * .pi / 180.0)
        let sL = sin(lat * .pi / 180.0)
        let cL = cos(lat * .pi / 180.0)

        let L = sL * cT * ad.l + sL * sT * ad.m - cL * ad.n
        let M = -sT * ad.l + cT * ad.m
        let N = cL * cT * ad.l + cL * sT * ad.m + sL * ad.n

        let h = asin(max(-1.0, min(1.0, N))) * 180.0 / .pi
        var A = atan2(-M,L) * 180.0 / .pi
        if A < 0 { A += 360.0 }
        
        return (h, A)
    }
    
    private func applyProperMotion(
        ra: Double,
        dc: Double,
        v1: Double,
        v2: Double,
        century: Double
    ) -> (Double, Double) {
        let T = century
        let newRA = ra + (v1 * T / 3600.0) / cos(dc * .pi / 180.0)
        let newDC = dc + (v2 * T / 3600.0)
        return (newRA, newDC)
    }
    
    private func applyPrecession(
        ad: (l: Double, m: Double, n: Double),
        century: Double
    ) -> (l: Double, m: Double, n: Double) {
        let t = century
        let zeta = (2306.2181 * t + 0.30188 * t * t + 0.017998 * t * t * t) / 3600.0
        let z = (2306.2181 * t + 1.09468 * t * t + 0.018203 * t * t * t) / 3600.0
        let theta = (2004.3109 * t - 0.42665 * t * t - 0.041833 * t * t * t) / 3600.0

        let z_rad = z * .pi / 180.0
        let zeta_rad = zeta * .pi / 180.0
        let theta_rad = theta * .pi / 180.0

        let cZ = cos(z_rad); let sZ = sin(z_rad)
        let cZeta = cos(zeta_rad); let sZeta = sin(zeta_rad)
        let cTheta = cos(theta_rad); let sTheta = sin(theta_rad)

        let L = (cZeta*cTheta*cZ - sZeta*sZ)*ad.l +
                (-cZeta*cTheta*sZ - sZeta*cZ)*ad.m +
                (-cZeta*sTheta)*ad.n
        let M = (sZeta*cTheta*cZ + cZeta*sZ)*ad.l +
                (-sZeta*cTheta*sZ + cZeta*cZ)*ad.m +
                (-sZeta*sTheta)*ad.n
        let N = (sTheta*cZ)*ad.l + (-sTheta*sZ)*ad.m + cTheta*ad.n
        
        return (L, M, N)
    }
    
    // MARK: - Star Appearance
    
    private func starColor(from index: Double) -> Color {
        // B-V色指数から色を決定
        if index < -0.16 { return Color(red: 0.63, green: 0.62, blue: 1.0) } // 青白色
        if index < 0.15 { return Color(red: 0.63, green: 0.84, blue: 1.0) }  // 青色
        if index < 0.45 { return Color(red: 0.84, green: 0.91, blue: 1.0) }  // 青白色
        if index < 0.68 { return Color.white }                               // 白色
        if index < 1.15 { return Color(red: 1.0, green: 1.0, blue: 0.86) }  // 黄白色
        if index < 1.6 { return Color(red: 1.0, green: 0.90, blue: 0.67) }  // 黄色
        return Color(red: 1.0, green: 0.84, blue: 0.69)                     // オレンジ色
    }

    private func starSize(from magnitude: Double) -> CGFloat {
        // 等級から星のサイズを決定
        if magnitude < -1.0 { return 3.5 }      // 非常に明るい星
        if magnitude < 0.0 { return 2.25 }       // 1等星より明るい
        if magnitude < 1.0 { return 2.0 }       // 1等星
        if magnitude < 2.0 { return 1.75 }       // 2等星
        if magnitude < 3.0 { return 0.6 }       // 3等星
        if magnitude < 4.0 { return 0.5 }       // 4等星
        if magnitude < 5.0 { return 0.4 }       // 5等星
        return 0.3                              // 6等星以下
    }
    
    // MARK: - Public Interface Methods
    
    func updateLocation(latitude: Double, longitude: Double) {
        self.latitude = latitude
        self.longitude = longitude
    }
    
    func updateDate(_ date: Date) {
        self.observationDate = date
    }
    
    func refreshData() {
        loadDataAsync()
    }
    
    // MARK: - Debug Information
    
    var debugInfo: String {
        return """
        Stars loaded: \(stars.count)
        Constellation lines: \(constellationLines.count)
        Constellation names: \(constellationNames.count)
        Visible stars: \(screenStars.count)
        Visible lines: \(screenLines.count)
        Location: \(String(format: "%.2f", latitude))°, \(String(format: "%.2f", longitude))°
        Date: \(DateFormatter.debugFormatter.string(from: observationDate))
        """
        
        
    }
}

// MARK: - Extensions

extension DateFormatter {
    static let debugFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd HH:mm:ss"
        return formatter
    }()
}
