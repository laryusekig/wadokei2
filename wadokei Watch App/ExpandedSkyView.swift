// ExpandedSkyView.swift - 拡大スカイビュー専用画面

import SwiftUI

// MARK: - 拡大スカイビュー画面
struct ExpandedSkyView: View {
    @EnvironmentObject private var timeManager: TimeManager
    @EnvironmentObject private var skyViewModel: SkyViewModel
    @StateObject private var locationManager = LocationManager()
    @State private var compassEnabled = false
    @State private var compassRotation: Double = 0.0
    
    @State private var showingSettings = false // 設定シートの表示状態を管理

    var body: some View {
        GeometryReader { geometry in // 親ビューの利用可能なスペースを読み取る
            let viewSize = max(geometry.size.width, geometry.size.height) // ビューの最小辺を基準にサイズを決定

            ZStack { // ビューを重ねて表示
                // 背景
                Color.black // 黒色の背景
                    .edgesIgnoringSafeArea(.all) // 全画面を無視して表示

                // 節気による背景色（薄く）
                timeManager.currentSolarTermBackgroundColor // 現在の節気に応じた背景色
                    .opacity(0.1) // 透明度を0.1に設定
                    .edgesIgnoringSafeArea(.all) // 全画面を無視して表示

                // メインの拡大スカイビュー
                // DetailedSkyView のフレームを親ビューのサイズに合わせる
                DetailedSkyView() // 詳細な星座表示ビュー
                    .environmentObject(skyViewModel) // SkyViewModelを環境オブジェクトとして渡す
                    .frame(width: viewSize * 0.95, height: viewSize * 0.95) //DetailedSkyViewのサイズを設定
                    .padding(.bottom, 30)
                
        

                // ★修正★ 改良版円周テキスト表示
                // ImprovedSkyViewCircularText のサイズを調整して DetailedSkyView の有効半径に合わせる
                ImprovedSkyViewCircularText(size: viewSize ) // 円周テキストビューにサイズを渡す
                    .environmentObject(timeManager) // TimeManagerを環境オブジェクトとして渡す
                    .environmentObject(skyViewModel) // SkyViewModelを環境オブジェクトとして渡す
//                    .frame(width: viewSize * 0.9, height: viewSize * 0.9) // DetailedSkyViewのサイズを設定
                    .padding(.bottom, 30)
                
            }
            
            
            .frame(width: viewSize , height: viewSize ) // ★追加★ ZStack全体のフレーム設定
            .position(x: viewSize / 2, y: viewSize / 2) // ★追加★ 明示的な中央配置


            }

            
        }
    
    // 手動調整中の日付表示
    private func getManualAdjustmentDateString() -> String {
        let formatter = DateFormatter() // 日付フォーマッターを初期化
        formatter.dateFormat = "yyyy-MM-dd HH:mm" // フォーマットを設定
        return formatter.string(from: timeManager.currentDate) // 現在の日付をフォーマットして返す
    }

    // 現在日時の表示
    private func getCurrentDateTimeString() -> String {
        let formatter = DateFormatter() // 日付フォーマッターを初期化
        formatter.dateFormat = "yyyy-MM-dd HH:mm" // フォーマットを設定
        return formatter.string(from: Date()) // 現在の日付をフォーマットして返す
    }

    // 現在地名を取得
    private func getCurrentLocationName() -> String {
        let majorCities: [(name: String, latitude: Double, longitude: Double)] = [ // 主要都市のリスト
            ("東京", 35.6762, 139.6503),
            ("大阪", 34.6937, 135.5023),
            ("名古屋", 35.1815, 136.9066),
            ("札幌", 43.0618, 141.3545),
            ("福岡", 33.5902, 130.4017),
            ("那覇", 26.2124, 127.6809),
            ("ニューヨーク", 40.7128, -74.0060),
            ("ロンドン", 51.5074, -0.1278),
            ("パリ", 48.8566, 2.3522),
            ("北京", 39.9042, 116.4074),
            ("シドニー", -33.8688, 151.2093),
            ("リオデジャネイロ", -22.9068, -43.1729),
            ("ケープタウン", -33.9249, 18.4241),
            ("モスクワ", 55.7558, 37.6173),
            ("デリー", 28.7041, 77.1025),
            ("シンガポール", 1.3521, 103.8198),
            ("カイロ", 30.0444, 31.2357),
            ("イスタンブール", 41.0082, 28.9784)
        ]

        for city in majorCities { // 各都市をループ
            if abs(skyViewModel.location.latitude - city.latitude) < 0.1 && // 緯度の差が0.1度以内
               abs(skyViewModel.location.longitude - city.longitude) < 0.1 { // 経度の差が0.1度以内
                return city.name // 都市名を返す
            }
        }

        return "緯度: \(String(format: "%.1f", skyViewModel.location.latitude))° 経度: \(String(format: "%.1f", skyViewModel.location.longitude))°" // 該当なしの場合、座標を返す
    }
}
