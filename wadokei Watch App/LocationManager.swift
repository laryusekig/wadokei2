import Foundation
import CoreLocation

class LocationManager: NSObject, ObservableObject, CLLocationManagerDelegate {
    private let locationManager = CLLocationManager()
    
    @Published var location: CLLocation?
    @Published var isAuthorized = false
    @Published var isLoading = false
    @Published var lastError: Error?
    
    override init() {
        super.init()
        locationManager.delegate = self
        locationManager.desiredAccuracy = kCLLocationAccuracyBest
        
        // 初期の認証状態を設定
        updateAuthorizationStatus(CLLocationManager.authorizationStatus())
    }
    
    func requestAuthorization() {
        locationManager.requestWhenInUseAuthorization()
    }
    
    func requestLocation() {
        guard isAuthorized else {
            print("LocationManager: 位置情報の使用が許可されていません")
            return
        }
        
        isLoading = true
        lastError = nil
        locationManager.requestLocation()
    }
    
    // MARK: - CLLocationManagerDelegate
    
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else { return }
        
        print("LocationManager: 位置情報を取得 - \(location.coordinate.latitude), \(location.coordinate.longitude)")
        
        self.location = location
        isLoading = false
        lastError = nil
    }
    
    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        print("LocationManager: エラー - \(error.localizedDescription)")
        
        isLoading = false
        lastError = error
        
        // 位置情報の取得に失敗した場合のフォールバック処理
        if let clError = error as? CLError {
            switch clError.code {
            case .denied:
                print("LocationManager: 位置情報が拒否されました")
            case .locationUnknown:
                print("LocationManager: 位置情報を取得できませんでした")
            case .network:
                print("LocationManager: ネットワークエラーです")
            default:
                print("LocationManager: その他のエラー: \(clError.localizedDescription)")
            }
        }
    }
    
    func locationManager(_ manager: CLLocationManager, didChangeAuthorization status: CLAuthorizationStatus) {
        updateAuthorizationStatus(status)
    }
    
    // MARK: - Private Methods
    
    private func updateAuthorizationStatus(_ status: CLAuthorizationStatus) {
        switch status {
        case .notDetermined:
            isAuthorized = false
            print("LocationManager: 位置情報の許可が未確定")
        case .denied, .restricted:
            isAuthorized = false
            print("LocationManager: 位置情報の使用が拒否されました")
        case .authorizedWhenInUse, .authorizedAlways:
            isAuthorized = true
            print("LocationManager: 位置情報の使用が許可されました")
        @unknown default:
            isAuthorized = false
            print("LocationManager: 不明な認証状態")
        }
    }
    
    // MARK: - Public Methods
    
    /// 現在の認証状態を文字列で取得
    var authorizationStatusString: String {
        switch CLLocationManager.authorizationStatus() {
        case .notDetermined:
            return "未確定"
        case .denied:
            return "拒否"
        case .restricted:
            return "制限"
        case .authorizedWhenInUse:
            return "アプリ使用中のみ許可"
        case .authorizedAlways:
            return "常に許可"
        @unknown default:
            return "不明"
        }
    }
    
    /// 位置情報サービスが利用可能かチェック
    var isLocationServiceEnabled: Bool {
        return CLLocationManager.locationServicesEnabled()
    }
}
