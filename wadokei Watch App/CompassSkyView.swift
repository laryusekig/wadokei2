// CompassSkyView.swift - コンパス対応拡大スカイビュー

import SwiftUI
import CoreLocation

// MARK: - コンパス対応拡大スカイビュー画面
struct CompassSkyView: View {
    @EnvironmentObject private var timeManager: TimeManager
    @EnvironmentObject private var skyViewModel: SkyViewModel
    @StateObject private var locationManager = LocationManager()
    @State private var showingSettings = false
    @State private var compassEnabled = false
    @State private var compassRotation: Double = 0.0
    
    var body: some View {
        GeometryReader { geometry in
            let viewSize = min(geometry.size.width, geometry.size.height)
            let availableHeight = geometry.size.height - 20
            let skySize = min(viewSize * 0.95, availableHeight * 0.8)
            
            ZStack {
                // 背景
                Color.black
                    .edgesIgnoringSafeArea(.all)
                
                // 節気による背景色（薄く）
                timeManager.currentSolarTermBackgroundColor
                    .opacity(0.1)
                    .edgesIgnoringSafeArea(.all)
                
                VStack(spacing: 4) {
                    // 上部情報とコンパス制御
                    HStack {
                        // 左側：節気と日時
                        VStack(alignment: .leading, spacing: 1) {
                            Text(timeManager.currentSolarTerm)
                                .font(.system(size: 14, weight: .medium))
                                .foregroundColor(.white)
                            
                            Text(getCurrentDateTimeString())
                                .font(.system(size: 11))
                                .foregroundColor(timeManager.isManualAdjusting ? .cyan : .white.opacity(0.7))
                        }
                        
                        Spacer()
                        
                        // 右側：コンパストグルと操作ヒント
                        HStack(spacing: 6) {
                            // コンパストグルボタン
                            Button(action: {
                                toggleCompass()
                            }) {
                                HStack(spacing: 3) {
                                    Image(systemName: compassEnabled ? "location.north.line.fill" : "location.north.line")
                                        .font(.system(size: 10))
                                        .foregroundColor(compassEnabled ? .green : .gray)
                                    
                                    if compassEnabled {
                                        Text("\(String(format: "%.0f", locationManager.trueHeading))°")
                                            .font(.system(size: 8))
                                            .foregroundColor(.green)
                                    }
                                }
                            }
                            
                            Text("|")
                                .font(.system(size: 8))
                                .foregroundColor(.white.opacity(0.3))
                            
                            Image(systemName: "crown.fill")
                                .font(.system(size: 8))
                                .foregroundColor(.orange)
                            Text("10分")
                                .font(.system(size: 9))
                                .foregroundColor(.orange.opacity(0.8))
                            
                            Text("|")
                                .font(.system(size: 8))
                                .foregroundColor(.white.opacity(0.3))
                            
                            Text("設定")
                                .font(.system(size: 9))
                                .foregroundColor(.white.opacity(0.5))
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 6)
                    
                    // メインの拡大スカイビュー（コンパス連動）
                    ZStack {
                        // 詳細な星座表示
                        DetailedSkyView()
                            .environmentObject(skyViewModel)
                            .rotationEffect(.degrees(compassRotation)) // ★コンパス連動回転★
                        

                        
                        // 円周テキスト表示（固定 - 回転しない）
                        ImprovedSkyViewCircularText(size: skySize)
                            .environmentObject(timeManager)
                            .environmentObject(skyViewModel)
                        
                        // ★新規追加★ コンパス精度インジケーター
                        if compassEnabled {
                            CompassAccuracyIndicator(
                                accuracy: locationManager.headingAccuracy,
                                size: skySize
                            )
                        }
                    }
                    .frame(width: skySize, height: skySize)
                    .animation(.easeInOut(duration: 0.2), value: compassRotation) // スムーズな回転アニメーション
                    
                    // 下部情報
                    HStack(spacing: 20) {
                        // 太陽情報（簡略版）
                        HStack(spacing: 8) {
                            Image(systemName: "sun.max.fill")
                                .font(.system(size: 12))
                                .foregroundColor(.yellow)
                            
                            VStack(alignment: .leading, spacing: 1) {
                                Text("太陽 \(String(format: "%.0f", skyViewModel.sunHorizontal.altitude))°")
                                    .font(.system(size: 10))
                                    .foregroundColor(.white.opacity(0.8))
                                
                                Text("\(timeManager.sunriseTimeString)-\(timeManager.sunsetTimeString)")
                                    .font(.system(size: 9))
                                    .foregroundColor(.white.opacity(0.6))
                            }
                        }
                        
                        Spacer()
                        
                        // 月情報（簡略版）
                        HStack(spacing: 8) {
                            Image(systemName: "moon.fill")
                                .font(.system(size: 12))
                                .foregroundColor(.blue.opacity(0.8))
                            
                            VStack(alignment: .trailing, spacing: 1) {
                                Text("月 \(String(format: "%.0f", skyViewModel.moonHorizontal.altitude))°")
                                    .font(.system(size: 10))
                                    .foregroundColor(.white.opacity(0.8))
                                
                                Text(timeManager.moonPhaseName)
                                    .font(.system(size: 9))
                                    .foregroundColor(.white.opacity(0.6))
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 6)
                }
            }
        }
        .onAppear {
            // コンパス利用可能性をチェック
            if locationManager.isCompassAvailable {
                locationManager.requestAuthorization()
            }
        }
        .onDisappear {
            // コンパスを停止
            if compassEnabled {
                locationManager.stopCompass()
            }
        }
        .onChange(of: locationManager.trueHeading) { newHeading in
            // コンパスが有効な場合のみ回転を更新
            if compassEnabled && locationManager.headingAccuracy >= 0 {
                updateCompassRotation(newHeading)
            }
        }
        .onTapGesture {
            // 設定画面を表示
            showingSettings = true
        }
        .sheet(isPresented: $showingSettings) {
            EnhancedSettingsView()
                .environmentObject(timeManager)
                .environmentObject(skyViewModel)
        }
    }
    
    // MARK: - Private Methods
    
    /// コンパスのON/OFF切り替え
    private func toggleCompass() {
        guard locationManager.isCompassAvailable else {
            print("コンパスが利用できません")
            return
        }
        
        compassEnabled.toggle()
        
        if compassEnabled {
            if locationManager.isAuthorized {
                locationManager.startCompass()
                print("コンパス開始")
            } else {
                locationManager.requestAuthorization()
            }
        } else {
            locationManager.stopCompass()
            compassRotation = 0.0 // 回転をリセット
            print("コンパス停止")
        }
    }
    
    /// コンパス回転の更新
    private func updateCompassRotation(_ heading: Double) {
        // 北を上に向けるため、コンパスの逆方向に回転
        let newRotation = -heading
        
        // 360度の境界を考慮したスムーズな回転
        let diff = newRotation - compassRotation
        var adjustedRotation = newRotation
        
        if diff > 180 {
            adjustedRotation -= 360
        } else if diff < -180 {
            adjustedRotation += 360
        }
        
        compassRotation = adjustedRotation
        
        print("コンパス回転更新: \(String(format: "%.1f", heading))° → \(String(format: "%.1f", compassRotation))°")
    }
    
    /// 現在日時の表示
    private func getCurrentDateTimeString() -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = timeManager.isManualAdjusting ? "MM/dd HH:mm" : "HH:mm"
        return formatter.string(from: timeManager.currentDate)
    }
}

// MARK: - コンパス精度インジケーター
struct CompassAccuracyIndicator: View {
    let accuracy: Double
    let size: CGFloat
    
    var body: some View {
        VStack {
            HStack {
                Spacer()
                
                // 精度表示
                HStack(spacing: 3) {
                    Image(systemName: accuracyIcon)
                        .font(.system(size: 8))
                        .foregroundColor(accuracyColor)
                    
                    Text(accuracyText)
                        .font(.system(size: 8))
                        .foregroundColor(accuracyColor)
                }
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(Color.black.opacity(0.5))
                .cornerRadius(8)
                .padding(.trailing, 10)
                .padding(.top, 10)
            }
            
            Spacer()
        }
    }
    
    private var accuracyIcon: String {
        if accuracy < 0 {
            return "exclamationmark.triangle.fill"
        } else if accuracy <= 5 {
            return "location.north.line.fill"
        } else if accuracy <= 15 {
            return "location.north.line"
        } else {
            return "location.slash"
        }
    }
    
    private var accuracyColor: Color {
        if accuracy < 0 {
            return .red
        } else if accuracy <= 5 {
            return .green
        } else if accuracy <= 15 {
            return .yellow
        } else {
            return .red
        }
    }
    
    private var accuracyText: String {
        if accuracy < 0 {
            return "不正確"
        } else if accuracy <= 5 {
            return "高精度"
        } else if accuracy <= 15 {
            return "中精度"
        } else {
            return "低精度"
        }
    }
}
