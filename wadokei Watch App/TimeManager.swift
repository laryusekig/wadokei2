import SwiftUI



// MARK: - Time Manager
class TimeManager: ObservableObject {
    // 刻限の名前
    static let hourNames = ["六", "七", "八","午", "八", "七", "六", "五", "四", "子", "四", "五",]
    
    
    // 二十四節気
    static let solarTerms = [
        "立春", "雨水", "啓蟄", "春分","清明", "穀雨",
        "立夏", "小満", "芒種", "夏至","小暑", "大暑",
        "立秋", "処暑", "白露", "秋分","寒露", "霜降",
        "立冬", "小雪", "大雪", "冬至","小寒", "大寒"
    ]
    
    // SkyViewModelの参照
    weak var skyViewModel: SkyViewModel?
    
    // ★追加★ DigitalCrownEventManagerの参照
    weak var crownManager: DigitalCrownEventManager?
    
    // 手動調整中かどうかを示すフラグ
    @Published private(set) var isManualAdjusting = false
    
    // デジタルクラウンの回転値（従来の方式は削除）
    @Published var crownRotation: Double = 0
    
    // ★新規追加0716★ 手動調整開始時の基準日付と角度
    private var manualAdjustmentStartDate: Date = Date()
    private var manualAdjustmentStartRotation: Double = 0
    
    // ★新規追加0715★ 前回の季節針角度を記録（年度越え判定用）
    private var previousSeasonHandDegrees: Double = 0
    
    // ★新規追加0715★ 現在の基準年度を記録
    private var baseYear: Int = 0
    
    // ★新規追加0715★ 年度オフセット（±1年単位）
    private var yearOffset: Int = 0
    
    // クラウン操作の非アクティブタイマー
    private var crownInactivityTimer: Timer?
    private let crownInactivityTimeout: TimeInterval = 5.0 // 5秒
    
    // 現在の日時
    @Published var currentDate = Date()
    
    // 文字盤の回転角度
    @Published var dialRotationDegrees: Double = 0
    
    // 季節針の角度
    @Published var seasonHandDegrees: Double = 0
    
    // 常に実際の現在時刻を返すプロパティ
    private var actualCurrentDate: Date {
        return Date()
    }
    
    // 月齢計算で使用する日付を返すプロパティ
    private var dateForMoonCalculation: Date {
        return isManualAdjusting ? currentDate : actualCurrentDate
    }
    
    // その他の既存プロパティ...
    private let dateFormatter: DateFormatter
    private let tokyoLatitude: Double = 35.6762
    private let tokyoLongitude: Double = 139.6503
    private var sunrise: (hour: Int, minute: Int) = (6, 0)
    private var sunset: (hour: Int, minute: Int) = (18, 0)
    
    // アニメーションのタイマー
    private var dayAnimationTimer: Timer?
    private var yearAnimationTimer: Timer?
    
    
    // クラウン操作タイマーをリセット
    private func resetCrownInactivityTimer() {
        // 既存のタイマーを無効化
        crownInactivityTimer?.invalidate()
        
        // 新しいタイマーを設定
        crownInactivityTimer = Timer.scheduledTimer(withTimeInterval: crownInactivityTimeout, repeats: false) { [weak self] _ in
            self?.resetToCurrentTime()
        }
    }
    
    // 現在時刻に戻る
    private func resetToCurrentTime() {
        
        // 手動調整フラグをリセット
        setManualAdjusting(false)
        
        // 現在の実際の時間に更新
        currentDate = actualCurrentDate
        
        // 文字盤と季節針の回転を更新
        calculateDialRotation()
        calculateSeasonHandRotation()
        
        // クラウン回転値を季節針と同sync
        crownRotation = seasonHandDegrees
        
        // CrownManagerの回転値を季節針の現在位置にリセット
        crownManager?.resetToSeasonHand(seasonHandDegrees)
        
        // 日の出/日の入り時刻を更新
        calculateSunriseSunset()
        
        // ★強化★ SkyViewModelの強制同期更新
        updateSkyViewModelSync()
        
        // UIの更新を通知
        objectWillChange.send()
    }
    
    
    // ★修正★ クラウン回転に基づいて季節を更新（年度越え対応版）
    private func updateSeasonBasedOnRotation() {
        // 手動調整中でない場合は何もしない
        guard isManualAdjusting else {

            return
        }
        

        
        let calendar = Calendar.current
        
        // ★修正★ 基準年度にオフセットを加えた年度を使用
        let targetYear = baseYear + yearOffset
        
        // 年間日数を取得（対象年度の日数）
        let yearComponents = DateComponents(year: targetYear)
        guard let yearDate = calendar.date(from: yearComponents) else { return }
        let daysInYear = calendar.range(of: .day, in: .year, for: yearDate)?.count ?? 365
        
        // 季節針の角度を正規化（0-360度の範囲に収める）
        let normalizedAngle = seasonHandDegrees.truncatingRemainder(dividingBy: 360.0)
        let finalAngle = normalizedAngle < 0 ? normalizedAngle + 360.0 : normalizedAngle
        
        // 回転角度を日数に変換（0-360度 -> 1-365/366日）
        let dayOfYear = Int((finalAngle / 360.0) * Double(daysInYear)) + 1 // 調整値
        
        // 年始からの日数で日付を計算
        if let yearStart = calendar.date(from: DateComponents(year: targetYear, month: 1, day: 1)) {
            // dayOfYear-1日後の日付を計算（1日目 = 0日後）
            if let simulatedDate = calendar.date(byAdding: .day, value: dayOfYear - 1, to: yearStart) {
                
                // 現在の時刻部分を保持して日付のみ変更
                let timeComponents = calendar.dateComponents([.hour, .minute, .second], from: actualCurrentDate)
                let dateComponents = calendar.dateComponents([.year, .month, .day], from: simulatedDate)
                
                if let newDate = calendar.date(from: DateComponents(
                    year: dateComponents.year,
                    month: dateComponents.month,
                    day: dateComponents.day,
                    hour: timeComponents.hour,
                    minute: timeComponents.minute,
                    second: timeComponents.second
                )) {
                    currentDate = newDate

                }
            }
            
            // 日の出・日の入りの時刻を更新
            calculateSunriseSunset()
        }
    }
    
    
    // ★修正★ 季節針の初期角度を現在の日付から計算
    func calculateSeasonHandRotation() {
        // 手動調整中は計算をスキップ（seasonHandDegreesは既に設定済み）
        guard !isManualAdjusting else { return }
        
        calculateSeasonHandRotationFromDate()
    }
    
    
    // TimeManager.swift に追加する位置更新対応部分
    
    // MARK: - Location Update Support
    
    // 位置変更通知を受信するためのセットアップ
    public func setupLocationNotifications() {
        NotificationCenter.default.addObserver(
            forName: .locationChanged,
            object: nil,
            queue: .main
        ) { [weak self] notification in
            self?.handleLocationChange(notification)
        }
    }
    
    // 位置変更の処理
    private func handleLocationChange(_ notification: Notification) {
        guard let userInfo = notification.userInfo,
              let latitude = userInfo["latitude"] as? Double,
              let longitude = userInfo["longitude"] as? Double else {
            return
        }
        
        print("TimeManager: 位置変更を受信 - \(String(format: "%.4f", latitude))°N, \(String(format: "%.4f", longitude))°E")
        
        // 日の出・日の入り時刻を再計算
        calculateSunriseSunset()
        
        // 文字盤の回転角度を更新
        calculateDialRotation()
        
        // ★強化★ SkyViewModelの強制同期更新
        updateSkyViewModelSync()
        
        // UIの更新を通知
        objectWillChange.send()
    }
    
    
    
    // 初期化
    init() {
        dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "yyyy-MM-dd HH:mm"
        
        // 初期値を設定
        updateTime()
        
        // クラウンの初期位置を季節針の角度に合わせる
        crownRotation = seasonHandDegrees
        
        // 1分ごとに時間を更新するタイマーを設定
        Timer.scheduledTimer(withTimeInterval: 60.0, repeats: true) { [weak self] _ in
            if self?.isManualAdjusting == false {
                self?.updateTime()
            }
        }
    }
    
    // MARK: - Crown Sequencer Integration
    
    // 手動調整開始
    func startManualAdjustment() {
        print("Starting manual adjustment")
        
        // 手動調整開始時の基準値を記録
        manualAdjustmentStartDate = currentDate
        manualAdjustmentStartRotation = crownRotation
        
        setManualAdjusting(true)
        
        // 既存のタイマーを無効化
        crownInactivityTimer?.invalidate()
    }
    
    // ★追加★ 現在表示中の年度を取得するプロパティ
    var displayedYear: Int {
        return baseYear + yearOffset
    }
    
    // ★追加★ 年度オフセットの状態を取得するプロパティ
    var yearOffsetStatus: String {
        if yearOffset > 0 {
            return "+\(yearOffset)年"
        } else if yearOffset < 0 {
            return "\(yearOffset)年"
        } else {
            return "現在"
        }
    }
    
    // ★修正★ 季節針の角度を更新（直接日付制御版）
    func updateSeasonRotation(_ rotationValue: Double) {

        
        // 手動調整中でない場合は調整開始
        if !isManualAdjusting {
            startManualAdjustment()
        }
        
        // 回転値の変化を計算
        let rotationDelta = rotationValue - manualAdjustmentStartRotation
        
        // 回転変化を日数に変換（360度 = 365.25日）
        let daysPerDegree = 365.25 / 360.0
        let daysDelta = rotationDelta * daysPerDegree
        
        // 基準日付から日数分移動した新しい日付を計算
        let newDate = Calendar.current.date(byAdding: .day, value: Int(daysDelta), to: manualAdjustmentStartDate) ?? manualAdjustmentStartDate
        
        // 時間部分を現在の実際の時間に合わせる
        let calendar = Calendar.current
        let timeComponents = calendar.dateComponents([.hour, .minute, .second], from: actualCurrentDate)
        let dateComponents = calendar.dateComponents([.year, .month, .day], from: newDate)
        
        if let finalDate = calendar.date(from: DateComponents(
            year: dateComponents.year,
            month: dateComponents.month,
            day: dateComponents.day,
            hour: timeComponents.hour,
            minute: timeComponents.minute,
            second: timeComponents.second
        )) {
            currentDate = finalDate
        }
        
        // 季節針の角度を新しい日付から計算
        calculateSeasonHandRotationFromDate()
        // クラウン回転値を更新
        crownRotation = rotationValue
        // 日の出・日の入り時刻を更新
        calculateSunriseSunset()
        // 文字盤の回転を更新
        calculateDialRotation()
        // ★強化★ SkyViewModelの強制同期更新
        updateSkyViewModelSync()
        // UIの更新を通知
        objectWillChange.send()
        

    }
    
    // ★新規追加★ 日付から季節針の角度を計算
    private func calculateSeasonHandRotationFromDate() {
        let calendar = Calendar.current
        let dayOfYear = calendar.ordinality(of: .day, in: .year, for: currentDate) ?? 1
        let daysInYear = calendar.range(of: .day, in: .year, for: currentDate)?.count ?? 365
        
        // 一年の進行度（0〜1）
        let yearProgress = Double(dayOfYear - 28) / Double(daysInYear) // 調整値28を適用
        
        // 角度に変換（0度 = 調整後の1月1日）
        seasonHandDegrees = yearProgress * 360.0
        
        // 角度を0-360度の範囲に正規化
        while seasonHandDegrees < 0 {
            seasonHandDegrees += 360.0
        }
        while seasonHandDegrees >= 360.0 {
            seasonHandDegrees -= 360.0
        }
        

    }
    
    

    
    // クラウンがアイドル状態になったときの処理
    func crownDidBecomeIdle() {

        
        // 5秒後にリセットするタイマーを開始
        crownInactivityTimer = Timer.scheduledTimer(withTimeInterval: crownInactivityTimeout, repeats: false) { [weak self] _ in
            self?.resetToCurrentTime()
        }
    }
    
    // 手動調整状態を設定
    private func setManualAdjusting(_ adjusting: Bool) {
        if isManualAdjusting != adjusting {
            isManualAdjusting = adjusting

        }
    }
    
    
    // ★修正★ デバッグ用の情報表示
    private func debugRotationInfo() {
        let calendar = Calendar.current
        let dayOfYear = calendar.ordinality(of: .day, in: .year, for: currentDate) ?? 1
        let daysInYear = calendar.range(of: .day, in: .year, for: currentDate)?.count ?? 365
        

    }
    
    // アニメーションの停止
     private func stopAnimations() {
         dayAnimationTimer?.invalidate()
         dayAnimationTimer = nil
         
         yearAnimationTimer?.invalidate()
         yearAnimationTimer = nil
         
         // クラウン非アクティブタイマーも停止（アニメーションの場合は即時に戻らないように）
         crownInactivityTimer?.invalidate()
         crownInactivityTimer = nil
     }
    
    // デストラクタ
    deinit {
        crownInactivityTimer?.invalidate()
        NotificationCenter.default.removeObserver(self)
    }
    
    // 現在時刻の更新
    func updateTime() {
        // 手動調整中でない場合のみ実際の時刻で更新
        if !isManualAdjusting {
            currentDate = actualCurrentDate
            calculateSunriseSunset()
            calculateDialRotation()
            calculateSeasonHandRotation()
            
            // ★強化★ SkyViewModelの強制同期更新
            updateSkyViewModelSync()
            
            objectWillChange.send()
        }
    }
    
    // ★新規追加★ SkyViewModelの強制同期更新
    private func updateSkyViewModelSync() {
        guard let skyViewModel = self.skyViewModel else {
            print("SkyViewModel not available")
            return
        }
        
        print("Forcing SkyViewModel update with date: \(currentDate)")
        
        // 日付を更新
        skyViewModel.currentDate = currentDate
        
        // 強制的に太陽と月の位置を更新
        skyViewModel.update()
        
        // 追加の通知を送信してビューの強制更新を促す
        DispatchQueue.main.async {
            skyViewModel.objectWillChange.send()
        }
        

    }

    
    
    // SunCalcライブラリから取得した日の出・日の入り時刻を Date 型で保持する変数
    private var sunriseDate: Date?
    private var sunsetDate: Date?

    // 日の出・日の入り時刻を計算
       private func calculateSunriseSunset() {
           // SkyViewModelから緯度経度を取得
           if let skyViewModel = self.skyViewModel {
               // SunCalcライブラリを使って計算
               let sunriseSunset = SunCalcWrapper.shared.getSunTimes(
                   date: currentDate,
                   latitude: skyViewModel.location.latitude,
                   longitude: skyViewModel.location.longitude
               )
               
               // 時間と分を取得
               self.sunrise = sunriseSunset.sunrise
               self.sunset = sunriseSunset.sunset
               
               // Date型の日の出・日の入り時刻を取得
               self.sunriseDate = sunriseSunset.sunriseDate
               self.sunsetDate = sunriseSunset.sunsetDate
           } else {
               // SkyViewModelが取得できない場合は季節ベースのフォールバック
               fallbackSunriseSunset()
           }
       }

    // SkyViewModelを取得する（環境オブジェクトから）
        private func getSkyViewModel() -> SkyViewModel? {
            // 実際の環境からSkyViewModelを取得するロジック
            // ここではnilを返していますが、実際の実装では環境オブジェクトまたは参照を通じて取得します
            return nil
        }
        
    // 季節ベースの日の出・日の入り時刻（フォールバック用）
       private func fallbackSunriseSunset() {
           let calendar = Calendar.current
           let month = calendar.component(.month, from: currentDate)
           
           // 季節による日の出・日の入り時刻の変化
           let sunriseHours: [(hour: Int, minute: Int)] = [
               (6, 50), (6, 30), (5, 50), (5, 10), (4, 40), (4, 30),
               (4, 40), (5, 00), (5, 30), (5, 50), (6, 20), (6, 50)
           ]
           
           let sunsetHours: [(hour: Int, minute: Int)] = [
               (16, 50), (17, 20), (17, 50), (18, 20), (18, 40), (19, 00),
               (19, 00), (18, 30), (17, 50), (17, 10), (16, 40), (16, 30)
           ]
           
           self.sunrise = sunriseHours[month - 1]
           self.sunset = sunsetHours[month - 1]
           
           // Date型の日の出・日の入り時刻を作成
           let currentYear = calendar.component(.year, from: currentDate)
           let currentDay = calendar.component(.day, from: currentDate)
           
           let sunriseComponents = DateComponents(
               year: currentYear, month: month, day: currentDay,
               hour: sunrise.hour, minute: sunrise.minute
           )
           let sunsetComponents = DateComponents(
               year: currentYear, month: month, day: currentDay,
               hour: sunset.hour, minute: sunset.minute
           )
           
           self.sunriseDate = calendar.date(from: sunriseComponents)
           self.sunsetDate = calendar.date(from: sunsetComponents)
       }
    
    
    // TimeManager.swift のアニメーション部分の修正

    // 1日の動きをアニメーション（10秒）- 修正版
     func startDayAnimation() {
         // 既存のアニメーションをキャンセル
         stopAnimations()
         
         let startAngle = dialRotationDegrees
         let endAngle = startAngle + 360
         let duration = 10.0 // 10秒
         let startTime = Date().timeIntervalSince1970
         let startDate = currentDate // アニメーション開始時の日付を保存
         
         dayAnimationTimer = Timer.scheduledTimer(withTimeInterval: 0.03, repeats: true) { [weak self] timer in
             guard let self = self else { return }
             
             let elapsed = Date().timeIntervalSince1970 - startTime
             let progress = min(elapsed / duration, 1.0)
             
             if progress >= 1.0 {
                 timer.invalidate()
                 self.dayAnimationTimer = nil
                 self.updateTime()
                 
                 // ★追加★ アニメーション終了時に星座データを強制更新
                 NotificationCenter.default.post(name: .forceStarChartUpdate, object: nil)
             } else {
                 // 回転角度の更新
                 self.dialRotationDegrees = startAngle + (endAngle - startAngle) * progress
                 
                 // 対応する時刻を計算（1日=24時間=86400秒）
                 let secondsInDay: TimeInterval = 24 * 60 * 60
                 let timeOffset = progress * secondsInDay
                 
                 // 日付を更新（同じ日の中で時刻のみ進める）
                 self.currentDate = startDate.addingTimeInterval(timeOffset)
                 
                 // ★強化★ SkyViewModelを即座に同期更新
                 self.updateSkyViewModelSync()
                 
                 // ★追加★ 星座データの強制更新通知
                 NotificationCenter.default.post(name: .forceStarChartUpdate, object: nil)
                 
                 // UIの更新を通知
                 self.objectWillChange.send()
             }
         }
     }
    
    
    // 1年の動きをアニメーション（10秒）- 修正版
     func startYearAnimation() {
         // 既存のアニメーションをキャンセル
         stopAnimations()
         
         let startAngle = seasonHandDegrees
         let endAngle = startAngle + 360
         let duration = 10.0 // 10秒
         let startTime = Date().timeIntervalSince1970
         
         // 開始日の情報を取得
         let calendar = Calendar.current
         let startComponents = calendar.dateComponents([.year, .hour, .minute, .second], from: currentDate)
         let startYear = startComponents.year ?? calendar.component(.year, from: Date())
         let startTimeOfDay = calendar.dateComponents([.hour, .minute, .second], from: currentDate)
         
         yearAnimationTimer = Timer.scheduledTimer(withTimeInterval: 0.03, repeats: true) { [weak self] timer in
             guard let self = self else { return }
             
             let elapsed = Date().timeIntervalSince1970 - startTime
             let progress = min(elapsed / duration, 1.0)
             
             if progress >= 1.0 {
                 timer.invalidate()
                 self.yearAnimationTimer = nil
                 self.updateTime()
                 
                 // ★追加★ アニメーション終了時に星座データを強制更新
                 NotificationCenter.default.post(name: .forceStarChartUpdate, object: nil)
             } else {
                 // 季節針の角度更新
                 self.seasonHandDegrees = startAngle + (endAngle - startAngle) * progress
                 
                 // 1年間の日数（約365日）
                 let daysInYear = calendar.range(of: .day, in: .year, for: Date())?.count ?? 365
                 let dayOfYear = Int(Double(daysInYear) * progress)
                 
                 // 新しい日付を計算（年の最初の日から指定日数経過した日付）
                 if let yearStart = calendar.date(from: DateComponents(year: startYear, month: 1, day: 1)),
                    let newDate = calendar.date(byAdding: .day, value: dayOfYear, to: yearStart),
                    // 時刻部分を元の時刻に合わせる
                    let finalDate = calendar.date(bySettingHour: startTimeOfDay.hour ?? 12,
                                                  minute: startTimeOfDay.minute ?? 0,
                                                  second: startTimeOfDay.second ?? 0,
                                                  of: newDate) {
                     
                     // 実際に現在日付を更新
                     self.currentDate = finalDate
                     
                     // 日の出・日の入り時刻を更新
                     self.calculateSunriseSunset()
                     
                     // 文字盤の回転角度を更新（時刻に基づく）
                     self.calculateDialRotation()
                     
                     // ★強化★ SkyViewModelを即座に同期更新
                     self.updateSkyViewModelSync()
                 }
                 
                 // ★追加★ 星座データの強制更新通知
                 NotificationCenter.default.post(name: .forceStarChartUpdate, object: nil)
                 
                 // 背景色の変化を通知するために明示的に更新を送信
                 self.objectWillChange.send()
             }
         }
     }
    
    // 文字盤の回転角度を計算（UTC時間に基づく）
        private func calculateDialRotation() {
            let utcCalendar = Calendar(identifier: .gregorian)
            var cal = utcCalendar
            cal.timeZone = TimeZone(identifier: "UTC")!
            
            let hour = cal.component(.hour, from: currentDate)
            let minute = cal.component(.minute, from: currentDate)
            
            let dayProgress = (Double(hour * 60 + minute) / (24.0 * 60.0))
            dialRotationDegrees = dayProgress * 360.0
        }
    

    // 日の出・日の入り時刻を分単位に変換（既存のメソッド）
    private var sunriseMinutes: Double {
        return Double(sunrise.hour * 60 + sunrise.minute)
    }

    private var sunsetMinutes: Double {
        return Double(sunset.hour * 60 + sunset.minute)
    }

    // timeIntervalSinceを使用した昼間の比率計算
    private var daytimeHiritu: Double {
        // 日の出・日の入り時刻がDate型で取得できている場合
        if let sunriseDate = self.sunriseDate, let sunsetDate = self.sunsetDate {
            // 日の出から日の入りまでの時間（秒）
            let daytimeSeconds = sunsetDate.timeIntervalSince(sunriseDate)
            
            // 1日の秒数（86400秒）に対する比率
            return daytimeSeconds / (24 * 60 * 60)
        } else {

            // Date型が取得できない場合は従来の計算方法を使用
            return (sunsetMinutes - sunriseMinutes) / 1440
        }
    }
    
    
    
    private var nighttimeHiritu: Double {
        return Double((1 - daytimeHiritu))
    }
    
    // 季節に応じた時刻駒の位置角度を取得
    func getHourPosition(for index: Int) -> Double {
        
        // 昼と夜で６等分する
        if index >= 0 && index <= 6 { // 昼の駒（明け六つから暮れ六つの左まで）
            // 昼間の文字駒を配置
            let baseAngle = (sunriseAngleDegrees * Double.pi / 180) - Double.pi/2

            return baseAngle + Double(index) * (Double.pi * daytimeHiritu * 1/3)
            
        } else { // 夜の駒（暮れ六つから明六つの前まで）
            let baseAngle = (sunsetAngleDegrees * Double.pi / 180) - Double.pi/2

            return baseAngle + Double(index - 6) * (Double.pi * nighttimeHiritu * 1/3)
        }
    }
    
    // フォーマットされた日付文字列
    var currentDateString: String {
        return dateFormatter.string(from: currentDate)
    }
    
    // 現在の和時間
    var currentTraditionalHour: String {
        // 上部の指示器の位置に最も近い駒を計算
        let positions = (0..<12).map { index -> (Int, Double) in
            let angle = getHourPosition(for: index)
            // 上部マーカー（90度 = π/2）との角度差を計算
            var diff = abs(angle - .pi/2)
            if diff > .pi {
                diff = 2 * .pi - diff
            }
            return (index, diff)
        }
        
        // 角度差が最小の駒を選択
        let closestHour = positions.min { $0.1 < $1.1 }?.0 ?? 0
        return Self.hourNames[closestHour]
    }
    

    
    // 明け六つ（日の出）の時刻を文字列で返す
    var sunriseTimeString: String {
        return String(format: "%02d:%02d", sunrise.hour, sunrise.minute)
    }
    
    // 暮れ六つ（日の入り）の時刻を文字列で返す
    var sunsetTimeString: String {
        return String(format: "%02d:%02d", sunset.hour, sunset.minute)
    }
    
    
        
    var sunriseAngleDegrees: Double {
        // SunCalcライブラリから取得した日の出時刻（Date型）
        guard let sunriseDate = self.sunriseDate else {
            // 日の出時刻が取得できない場合はデフォルト値を返す
            return 90.0 // 東側、90度をデフォルトとする
        }
        
        // UTC時間帯を使用
        let utcCalendar = Calendar(identifier: .gregorian)
        var cal = utcCalendar
        cal.timeZone = TimeZone(identifier: "UTC")!
        
        // UTC時間での時と分を取得
        let hour = cal.component(.hour, from: sunriseDate)
        let minute = cal.component(.minute, from: sunriseDate)
        
        // 一日の進行度を計算（0〜1の範囲）
        let minutesSinceMidnight = Double(hour * 60 + minute)
        let totalMinutesInDay = 24.0 * 60.0
        let dayProgress = minutesSinceMidnight / totalMinutesInDay
        
        // 進行度を角度に変換（0度は右側から時計回りに増加）
        // 日の出は東側なので、おおよそ90度付近になるはず
        return dayProgress * 360.0
    }
    
    // 暮れ六つの円上の角度（度数法） - SunCalcから取得した日の入り時刻をUTCで変換
    var sunsetAngleDegrees: Double {
        // SunCalcライブラリから取得した日の入り時刻（Date型）
        guard let sunsetDate = self.sunsetDate else {
            // 日の入り時刻が取得できない場合はデフォルト値を返す
            return 270.0 // 西側、270度をデフォルトとする
        }
        
        // UTC時間帯を使用
        let utcCalendar = Calendar(identifier: .gregorian)
        var cal = utcCalendar
        cal.timeZone = TimeZone(identifier: "UTC")!
        
        // UTC時間での時と分を取得
        let hour = cal.component(.hour, from: sunsetDate)
        let minute = cal.component(.minute, from: sunsetDate)
        
        // 一日の進行度を計算（0〜1の範囲）
        let minutesSinceMidnight = Double(hour * 60 + minute)
        let totalMinutesInDay = 24.0 * 60.0
        let dayProgress = minutesSinceMidnight / totalMinutesInDay
        
        // 進行度を角度に変換（0度は右側から時計回りに増加）
        // 日の入りは西側なので、おおよそ270度付近になるはず
        return dayProgress * 360.0
    }
    
    // 日の出時刻を円のトリミング位置（0〜1）に変換 - 固定値
    var sunriseTrimPosition: CGFloat {
        // 日の出時刻は季節によって変わるが、文字盤上の相対的な位置は固定
        // 明け六つの位置（文字盤の位置に対応）
        let hour = sunrise.hour
        let minute = sunrise.minute
        
        // 一日の進行度（0〜1）
        return CGFloat(hour * 60 + minute) / (24.0 * 60.0)
    }
    
    // 日の入り時刻を円のトリミング位置（0〜1）に変換 - 固定値
    var sunsetTrimPosition: CGFloat {
        // 日の入り時刻は季節によって変わるが、文字盤上の相対的な位置は固定
        // 暮れ六つの位置（文字盤の位置に対応）
        let hour = sunset.hour
        let minute = sunset.minute
        
        // 一日の進行度（0〜1）
        return CGFloat(hour * 60 + minute) / (24.0 * 60.0)
    }
    
    // 明け六つの円上の角度（ラジアン）
 //   var sunriseAngleDegrees: Double {
 //       return (180 * daytimeHiritu )
 //   }
    
    // 暮れ六つの円上の角度（ラジアン）
//    var sunsetAngleDegrees: Double {
//        return (180 * daytimeHiritu) + (360 * nighttimeHiritu)
//    }
}

// MARK: - TimeManagerの月齢計算拡張
extension TimeManager {
    // 月齢計算メソッド
    func calculateMoonAge() -> Double {
        let dateToUse = dateForMoonCalculation
        return SunCalcWrapper.shared.calculateMoonAge(date: dateToUse)
    }

    // 月相の進行度を取得 - TimeManager拡張内
    func getMoonPhaseProgress() -> CGFloat {
        // SunCalcから月の情報を取得
        let moonInfo = SunCalcWrapper.shared.getMoonIllumination(date: currentDate)
        
        // フラクション（0～1）を-1から1の範囲にマッピング
        let progress: CGFloat
        
        if moonInfo.isWaxing {
            // 新月から満月（-1から1）
            progress = -1 + 4 * CGFloat(moonInfo.phase)
        } else {
            // 満月から新月（1から-1）
            progress = 3 - 4 * CGFloat(moonInfo.phase)
        }
        
        return progress
    }
    
    
    // 月相の名前 - TimeManager拡張内
    var moonPhaseName: String {
        let age = calculateMoonAge()
        
        // 月齢に応じた日本の月の呼び名
        switch age {
        case 0..<1.5: return "新月"
        case 1.5..<3: return "二日月"
        case 3..<5: return "三日月"
        case 5..<9: return "上弦の月"
        case 9..<12: return "十三夜月"
        case 12..<14: return "小望月"
        case 14..<15.5: return "十五夜の月"
        case 15.5..<17: return "十六夜月"
        case 17..<18: return "立待月"
        case 18..<19: return "居待月"
        case 19..<23: return "下弦の月"
        case 23..<29.53: return "有明の月"
        default: return "新月"
        }
    }
    
    
    // 月が満ちているか欠けているかの判定 - TimeManager拡張内
    // 月齢ベースで満ちているか欠けているかを判定
    var isWaxingMoonByAge: Bool {
        let moonAge = calculateMoonAge()
        
        // 月齢0〜14.765日: 満ちていく月（新月→満月）
        // 月齢14.765〜29.53日: 欠けていく月（満月→新月）
        return moonAge < 14.765
    }
    
    // 月齢の文字列表示
    var moonAgeString: String {
        return String(format: "月齢: %.1f", calculateMoonAge())
    }
}



    // MARK: - TimeManagerのSunCalc太陽光時間情報拡張
    extension TimeManager {
        // 現在の太陽光時間帯
        var currentSunlightPeriod: String {
            guard let skyViewModel = self.skyViewModel else {
                return "day" // デフォルト値
            }
            
            return SunCalcWrapper.shared.getCurrentSunlightPeriod(
                date: currentDate,
                latitude: skyViewModel.location.latitude,
                longitude: skyViewModel.location.longitude
            )
        }
    }
    
 
// MARK: - TimeManagerの24節気計算拡張（日付ベース）
extension TimeManager {
    
    // 現在の二十四節気（日付ベース）
    var currentSolarTerm: String {
        return SolarTermsCalculator.getSolarTerm(for: currentDate)
    }
    
    // 節気に応じた背景色（日付ベース）
    var currentSolarTermBackgroundColor: Color {
        let termName = currentSolarTerm
        let colorComponents = SolarTermsCalculator.getBackgroundColor(for: termName)
        
        return Color(
            red: colorComponents.red,
            green: colorComponents.green,
            blue: colorComponents.blue
        )
    }
    
    // 次の節気を取得
    var nextSolarTerm: String {
        return SolarTermsCalculator.getNextSolarTerm(currentSolarTerm)
    }
    
    // 前の節気を取得
    var previousSolarTerm: String {
        return SolarTermsCalculator.getPreviousSolarTerm(currentSolarTerm)
    }
    

}// TimeManager.swiftの修正部分
