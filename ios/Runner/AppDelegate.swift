import Flutter
import UIKit
import MapKit
import CoreLocation
import ImageIO
import PDFKit
import UserNotifications
import VisionKit

@main
@objc class AppDelegate: FlutterAppDelegate {
  private var skoSecondaryBiometric113: SKOSecondaryBiometric113?
  private var skoQRRegistrationJournalChannel: SKOQRRegistrationJournalChannel?
  private var skoQRScannerKeyChannel: SKOQRScannerKeyChannel?
  private var skoAppleCredentialChannel: SKOAppleCredentialChannel?
  private var skoDevicePlatformChannel: FlutterMethodChannel?
  private var skoMapChannel: FlutterMethodChannel?
  private var skoCaptureChannel: FlutterMethodChannel?
  private var skoNotificationChannel: FlutterMethodChannel?
  private var skoCheckoutReminders: SkoCheckoutReminders?
  private var skoDocumentScan129: SKODocumentScan129?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    GeneratedPluginRegistrant.register(with: self)
    if let registrar = self.registrar(forPlugin: "SkoDocumentScan129") {
      skoDocumentScan129 = SKODocumentScan129(messenger: registrar.messenger())
    }
    if let registrar = self.registrar(forPlugin: "SkoSecondaryBiometric113") {
      skoSecondaryBiometric113 = SKOSecondaryBiometric113(messenger: registrar.messenger())
    }
    let launched = super.application(application, didFinishLaunchingWithOptions: launchOptions)

    if let registrar = self.registrar(forPlugin: "SkoDevicePlatform") {
      let channel = FlutterMethodChannel(name: "sko.device_platform", binaryMessenger: registrar.messenger())
      channel.setMethodCallHandler { call, result in
        guard call.method == "deviceType" else { result(FlutterMethodNotImplemented); return }
        switch UIDevice.current.userInterfaceIdiom {
        case .pad: result("ipad")
        case .phone: result("iphone")
        default: result(FlutterError(code: "unsupported_device", message: "Device type unavailable", details: nil))
        }
      }
      skoDevicePlatformChannel = channel
    }

    if let registrar = self.registrar(forPlugin: "SkoInvoicePdfView") {
      registrar.register(SkoInvoicePdfViewFactory(messenger: registrar.messenger()), withId: "sko.invoice_pdf_view")
    }

    if let registrar = self.registrar(forPlugin: "SkoMultiPinMap") {
      let channel = FlutterMethodChannel(
        name: "sko.multi_pin_map",
        binaryMessenger: registrar.messenger()
      )
      channel.setMethodCallHandler { call, result in
        guard call.method == "show" else {
          result(FlutterMethodNotImplemented)
          return
        }
        guard
          let args = call.arguments as? [String: Any],
          let rawPoints = args["points"] as? [[String: Any]]
        else {
          result(FlutterError(code: "bad_args", message: "地図の地点情報を確認できません", details: nil))
          return
        }
        let title = (args["title"] as? String) ?? "現場マップ"
        let mapController = SkoMultiPinMapViewController(
          titleText: title,
          rawPoints: rawPoints
        )
        mapController.modalPresentationStyle = .fullScreen
        DispatchQueue.main.async {
          guard let presenter = self.skoTopViewController() else {
            result(FlutterError(code: "no_presenter", message: "地図を表示する画面を確認できません", details: nil))
            return
          }
          presenter.present(mapController, animated: true) {
            result(nil)
          }
        }
      }
      skoMapChannel = channel
    }

    if let registrar = self.registrar(forPlugin: "SkoNotificationSettings") {
      let channel = FlutterMethodChannel(name: "sko.notification_settings", binaryMessenger: registrar.messenger())
      channel.setMethodCallHandler { call, result in
        switch call.method {
        case "authorizationStatus":
          UNUserNotificationCenter.current().getNotificationSettings { settings in
            let status: String
            switch settings.authorizationStatus {
            case .authorized: status = "authorized"
            case .denied: status = "denied"
            case .notDetermined: status = "notDetermined"
            case .provisional: status = "provisional"
            case .ephemeral: status = "ephemeral"
            @unknown default: status = "unknown"
            }
            DispatchQueue.main.async { result(status) }
          }
        case "openSettings":
          let openSettings = {
            DispatchQueue.main.async {
              let setting: String
              if #available(iOS 16.0, *) {
                setting = UIApplication.openNotificationSettingsURLString
              } else {
                setting = UIApplication.openSettingsURLString
              }
              guard let url = URL(string: setting) else { result(false); return }
              UIApplication.shared.open(url, options: [:]) { opened in result(opened) }
            }
          }
          let center = UNUserNotificationCenter.current()
          center.getNotificationSettings { settings in
            if settings.authorizationStatus == .notDetermined {
              center.requestAuthorization(options: [.alert, .badge, .sound]) { _, error in
                if let error = error {
                  DispatchQueue.main.async {
                    result(FlutterError(code: "permission_request_failed", message: error.localizedDescription, details: nil))
                  }
                  return
                }
                openSettings()
              }
            } else {
              openSettings()
            }
          }
        default:
          result(FlutterMethodNotImplemented)
        }
      }
      skoNotificationChannel = channel
    }

    if let registrar = self.registrar(forPlugin: "SkoCheckoutReminders") {
      skoCheckoutReminders = SkoCheckoutReminders(messenger: registrar.messenger())
    }

    if let registrar = self.registrar(forPlugin: "SkoCaptureMetadata") {
      let channel = FlutterMethodChannel(name: "sko.capture_metadata", binaryMessenger: registrar.messenger())
      channel.setMethodCallHandler { call, result in
        guard let args = call.arguments as? [String: Any] else {
          result(FlutterError(code: "bad_args", message: "Invalid capture metadata request", details: nil))
          return
        }
        switch call.method {
        case "weatherGeocode":
          guard let address = args["address"] as? String, !address.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, address.count <= 1000 else { result(nil); return }
          let geocoder = CLGeocoder()
          var finished = false
          let finish: ([String: Any]?) -> Void = { value in
            guard !finished else { return }
            finished = true
            result(value)
          }
          DispatchQueue.main.asyncAfter(deadline: .now() + 15) {
            guard !finished else { return }
            geocoder.cancelGeocode()
            finish(nil)
          }
          geocoder.geocodeAddressString(address) { places, error in
            guard error == nil, let places = places, places.count == 1, let place = places.first, let coordinate = place.location?.coordinate, CLLocationCoordinate2DIsValid(coordinate), let zone = place.timeZone?.identifier, let country = place.isoCountryCode, place.locality != nil else { finish(nil); return }
            finish(["latitude": coordinate.latitude, "longitude": coordinate.longitude, "time_zone": zone, "country_code": country, "source": "apple_native"])
          }
        case "photoCapturedAt":
          guard let path = args["path"] as? String, path.hasPrefix("/") else {
            result(nil)
            return
          }
          let url = URL(fileURLWithPath: path).standardizedFileURL.resolvingSymlinksInPath()
          let root = URL(fileURLWithPath: NSHomeDirectory()).standardizedFileURL.resolvingSymlinksInPath().path + "/"
          guard url.path.hasPrefix(root),
            let source = CGImageSourceCreateWithURL(url as CFURL, nil),
            let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [String: Any]
          else { result(nil); return }
          result(SkoCaptureMetadata.capturedAt(properties))
        case "reverseGeocode":
          guard let latitude = args["latitude"] as? Double, let longitude = args["longitude"] as? Double,
            latitude.isFinite, longitude.isFinite, (-90...90).contains(latitude), (-180...180).contains(longitude)
          else { result(nil); return }
          let geocoder = CLGeocoder()
          var finished = false
          let finish: (String?) -> Void = { address in
            guard !finished else { return }
            finished = true
            result(address)
          }
          DispatchQueue.main.asyncAfter(deadline: .now() + 5) {
            guard !finished else { return }
            geocoder.cancelGeocode()
            finish(nil)
          }
          geocoder.reverseGeocodeLocation(CLLocation(latitude: latitude, longitude: longitude)) { places, error in
            guard error == nil, let place = places?.first else { finish(nil); return }
            let parts = [place.administrativeArea, place.locality, place.subLocality, place.thoroughfare, place.subThoroughfare]
              .compactMap { $0 }.filter { !$0.isEmpty }
            finish(parts.isEmpty ? nil : parts.joined(separator: " "))
          }
        default: result(FlutterMethodNotImplemented)
        }
      }
      skoCaptureChannel = channel
    }
    if let registrar = self.registrar(forPlugin: "SkoAppleCredential") {
      skoAppleCredentialChannel = SKOAppleCredentialChannel(messenger: registrar.messenger())
    }
    if let registrar = self.registrar(forPlugin: "SkoQRScannerKey") {
      skoQRScannerKeyChannel = SKOQRScannerKeyChannel(messenger: registrar.messenger())
    }
    if let registrar = self.registrar(forPlugin: "SkoQRRegistrationJournal") {
      skoQRRegistrationJournalChannel = SKOQRRegistrationJournalChannel(messenger: registrar.messenger())
    }
    return launched
  }

  private func skoTopViewController() -> UIViewController? {
    let sceneRoot = UIApplication.shared.connectedScenes
      .compactMap { $0 as? UIWindowScene }
      .flatMap { $0.windows }
      .first(where: { $0.isKeyWindow })?
      .rootViewController

    var top = sceneRoot ?? window?.rootViewController
    while let presented = top?.presentedViewController {
      top = presented
    }
    if let navigation = top as? UINavigationController {
      return navigation.visibleViewController ?? navigation
    }
    if let tab = top as? UITabBarController {
      return tab.selectedViewController ?? tab
    }
    return top
  }
}

private final class SkoMapPointAnnotation: MKPointAnnotation {}

private final class SkoMultiPinMapViewController: UIViewController, MKMapViewDelegate {
  private let mapView = MKMapView(frame: .zero)
  private let titleText: String
  private let rawPoints: [[String: Any]]
  private var pendingGeocodes = 0
  private var hasFit = false

  init(titleText: String, rawPoints: [[String: Any]]) {
    self.titleText = titleText
    self.rawPoints = rawPoints
    super.init(nibName: nil, bundle: nil)
  }

  required init?(coder: NSCoder) {
    fatalError("init(coder:) has not been implemented")
  }

  override func viewDidLoad() {
    super.viewDidLoad()
    view.backgroundColor = .systemBackground
    mapView.delegate = self
    mapView.translatesAutoresizingMaskIntoConstraints = false
    view.addSubview(mapView)

    let header = UIView()
    header.backgroundColor = UIColor.systemBackground.withAlphaComponent(0.94)
    header.translatesAutoresizingMaskIntoConstraints = false
    view.addSubview(header)

    let close = UIButton(type: .system)
    close.setImage(UIImage(systemName: "xmark"), for: .normal)
    close.accessibilityLabel = "閉じる"
    close.addTarget(self, action: #selector(closeMap), for: .touchUpInside)
    close.translatesAutoresizingMaskIntoConstraints = false
    header.addSubview(close)

    let titleLabel = UILabel()
    titleLabel.text = titleText
    titleLabel.font = UIFont.systemFont(ofSize: 18, weight: .bold)
    titleLabel.textAlignment = .center
    titleLabel.translatesAutoresizingMaskIntoConstraints = false
    header.addSubview(titleLabel)

    NSLayoutConstraint.activate([
      header.leadingAnchor.constraint(equalTo: view.leadingAnchor),
      header.trailingAnchor.constraint(equalTo: view.trailingAnchor),
      header.topAnchor.constraint(equalTo: view.topAnchor),
      header.heightAnchor.constraint(equalToConstant: 92),

      close.leadingAnchor.constraint(equalTo: header.leadingAnchor, constant: 16),
      close.bottomAnchor.constraint(equalTo: header.bottomAnchor, constant: -12),
      close.widthAnchor.constraint(equalToConstant: 40),
      close.heightAnchor.constraint(equalToConstant: 40),

      titleLabel.leadingAnchor.constraint(equalTo: close.trailingAnchor, constant: 8),
      titleLabel.trailingAnchor.constraint(equalTo: header.trailingAnchor, constant: -64),
      titleLabel.centerYAnchor.constraint(equalTo: close.centerYAnchor),

      mapView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
      mapView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
      mapView.topAnchor.constraint(equalTo: header.bottomAnchor),
      mapView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
    ])

    loadPoints()
  }

  @objc private func closeMap() {
    dismiss(animated: true)
  }

  private func loadPoints() {
    for raw in rawPoints {
      let name = (raw["name"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines)
      let address = (raw["address"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""

      let fallbackLat = number(raw["latitude"])
      let fallbackLon = number(raw["longitude"])

      if !address.isEmpty {
        pendingGeocodes += 1
        let geocoder = CLGeocoder()
        geocoder.geocodeAddressString(address) { [weak self] placemarks, _ in
          guard let self else { return }
          defer {
            self.pendingGeocodes -= 1
            self.fitAnnotationsIfReady()
          }
          if let coordinate = placemarks?.first?.location?.coordinate {
            self.addAnnotation(
              name: name?.isEmpty == false ? name! : address,
              subtitle: address,
              coordinate: coordinate
            )
            return
          }
          if
            let lat = fallbackLat,
            let lon = fallbackLon,
            (-90...90).contains(lat),
            (-180...180).contains(lon)
          {
            self.addAnnotation(
              name: name?.isEmpty == false ? name! : address,
              subtitle: address,
              coordinate: CLLocationCoordinate2D(latitude: lat, longitude: lon)
            )
          }
        }
        continue
      }

      if
        let lat = fallbackLat,
        let lon = fallbackLon,
        (-90...90).contains(lat),
        (-180...180).contains(lon)
      {
        addAnnotation(
          name: name?.isEmpty == false ? name! : "地点",
          subtitle: "",
          coordinate: CLLocationCoordinate2D(latitude: lat, longitude: lon)
        )
      }
    }
    fitAnnotationsIfReady()
  }

  private func number(_ value: Any?) -> Double? {
    if let value = value as? NSNumber { return value.doubleValue }
    if let value = value as? String { return Double(value) }
    return nil
  }

  private func addAnnotation(
    name: String,
    subtitle: String,
    coordinate: CLLocationCoordinate2D
  ) {
    let annotation = SkoMapPointAnnotation()
    annotation.title = name
    annotation.subtitle = subtitle
    annotation.coordinate = coordinate
    DispatchQueue.main.async { [weak self] in
      self?.mapView.addAnnotation(annotation)
      self?.fitAnnotationsIfReady()
    }
  }

  private func fitAnnotationsIfReady() {
    guard pendingGeocodes == 0 else { return }
    DispatchQueue.main.async { [weak self] in
      guard let self else { return }
      let annotations = self.mapView.annotations
      guard !annotations.isEmpty else { return }
      if annotations.count == 1, let first = annotations.first {
        self.mapView.setRegion(
          MKCoordinateRegion(
            center: first.coordinate,
            latitudinalMeters: 2500,
            longitudinalMeters: 2500
          ),
          animated: true
        )
      } else {
        self.mapView.showAnnotations(annotations, animated: true)
      }
      self.hasFit = true
    }
  }

  func mapView(
    _ mapView: MKMapView,
    viewFor annotation: MKAnnotation
  ) -> MKAnnotationView? {
    let identifier = "sko-pin"
    let view = mapView.dequeueReusableAnnotationView(withIdentifier: identifier)
      as? MKMarkerAnnotationView
      ?? MKMarkerAnnotationView(annotation: annotation, reuseIdentifier: identifier)
    view.annotation = annotation
    view.canShowCallout = true
    view.markerTintColor = .systemRed
    view.glyphImage = UIImage(systemName: "mappin")
    return view
  }
}


private final class SkoInvoicePdfViewFactory: NSObject, FlutterPlatformViewFactory {
  private let messenger: FlutterBinaryMessenger
  init(messenger: FlutterBinaryMessenger) { self.messenger = messenger; super.init() }
  func create(withFrame frame: CGRect, viewIdentifier viewId: Int64, arguments args: Any?) -> FlutterPlatformView {
    return SkoInvoicePdfPlatformView(frame: frame, viewId: viewId, messenger: messenger)
  }
}

private final class SkoInvoicePDFView: PDFView {
  private var fittedWidth: CGFloat = 0
  private var fittedScale: CGFloat = 0
  func resetFit() { fittedWidth = 0; fittedScale = 0; setNeedsLayout() }
  override func layoutSubviews() {
    super.layoutSubviews()
    guard document != nil, bounds.width > 0, abs(bounds.width - fittedWidth) > 0.5 else { return }
    let fit = scaleFactorForSizeToFit
    guard fit.isFinite && fit > 0 else { return }
    let relative = fittedScale > 0 ? min(5, max(1, scaleFactor / fittedScale)) : 1
    fittedWidth = bounds.width
    fittedScale = fit
    autoScales = false
    minScaleFactor = fit
    maxScaleFactor = fit * 5
    scaleFactor = fit * relative
  }
}

private final class SkoInvoicePdfPlatformView: NSObject, FlutterPlatformView {
  private let pdfView: SkoInvoicePDFView
  private let channel: FlutterMethodChannel
  private var scaleObserver: NSObjectProtocol?
  init(frame: CGRect, viewId: Int64, messenger: FlutterBinaryMessenger) {
    pdfView = SkoInvoicePDFView(frame: frame)
    channel = FlutterMethodChannel(name: "sko.invoice_pdf_view/\(viewId)", binaryMessenger: messenger)
    super.init()
    pdfView.displayMode = .singlePageContinuous
    pdfView.displayDirection = .vertical
    pdfView.backgroundColor = .secondarySystemBackground
    pdfView.autoScales = true
    channel.setMethodCallHandler { [weak self] call, result in
      guard let self = self else { result(FlutterError(code: "disposed", message: nil, details: nil)); return }
      switch call.method {
      case "load":
        guard let bytes = call.arguments as? FlutterStandardTypedData,
              let document = PDFDocument(data: bytes.data), document.pageCount > 0,
              !document.isLocked else {
          result(FlutterError(code: "invalid_pdf", message: "Cannot open invoice PDF", details: nil))
          return
        }
        self.pdfView.resetFit()
        self.pdfView.document = document
        self.pdfView.autoScales = true
        self.pdfView.layoutIfNeeded()
        // Continuous mode fits the page width and retains all original pages.
        let fit = self.pdfView.scaleFactorForSizeToFit
        if fit.isFinite && fit > 0 {
          self.pdfView.minScaleFactor = fit
          self.pdfView.maxScaleFactor = fit * 5
          self.pdfView.scaleFactor = fit
        }
        result(document.pageCount)
      case "zoom":
        guard let value = call.arguments as? NSNumber, value.doubleValue.isFinite,
              self.pdfView.document != nil else {
          result(FlutterError(code: "invalid_scale", message: nil, details: nil)); return
        }
        let fit = self.pdfView.scaleFactorForSizeToFit
        guard fit.isFinite && fit > 0 else { result(nil); return }
        self.pdfView.autoScales = false
        self.pdfView.minScaleFactor = fit
        self.pdfView.maxScaleFactor = fit * 5
        self.pdfView.scaleFactor = fit * CGFloat(min(5, max(1, value.doubleValue)))
        result(nil)
      default: result(FlutterMethodNotImplemented)
      }
    }
    scaleObserver = NotificationCenter.default.addObserver(
      forName: Notification.Name.PDFViewScaleChanged, object: pdfView, queue: .main
    ) { [weak self] _ in
      guard let self = self else { return }
      let fit = self.pdfView.scaleFactorForSizeToFit
      guard fit.isFinite && fit > 0 else { return }
      self.channel.invokeMethod("scale", arguments: Double(self.pdfView.scaleFactor / fit))
    }
  }
  func view() -> UIView { pdfView }
  deinit {
    channel.setMethodCallHandler(nil)
    if let observer = scaleObserver { NotificationCenter.default.removeObserver(observer) }
  }
}

// Unknown EXIF timezone is deliberately not interpreted using the device timezone.
private enum SkoCaptureMetadata {
  static func capturedAt(_ properties: [String: Any]) -> String? {
    let formatter = DateFormatter()
    formatter.locale = Locale(identifier: "en_US_POSIX")
    formatter.calendar = Calendar(identifier: .gregorian)
    formatter.isLenient = false
    if let exif = properties[kCGImagePropertyExifDictionary as String] as? [String: Any],
      let original = exif[kCGImagePropertyExifDateTimeOriginal as String] as? String,
      let offset = exif[kCGImagePropertyExifOffsetTimeOriginal as String] as? String,
      original.range(of: #"^\d{4}:\d{2}:\d{2} \d{2}:\d{2}:\d{2}$"#, options: .regularExpression) != nil,
      offset.range(of: #"^[+-]((0[0-9]|1[0-3]):[0-5][0-9]|14:00)$"#, options: .regularExpression) != nil {
      formatter.dateFormat = "yyyy:MM:dd HH:mm:ssXXXXX"
      if let date = formatter.date(from: original + offset) {
        return ISO8601DateFormatter().string(from: date)
      }
    }
    if let gps = properties[kCGImagePropertyGPSDictionary as String] as? [String: Any],
      let day = gps[kCGImagePropertyGPSDateStamp as String] as? String,
      let time = gps[kCGImagePropertyGPSTimeStamp as String] as? String,
      day.range(of: #"^\d{4}:\d{2}:\d{2}$"#, options: .regularExpression) != nil,
      time.range(of: #"^\d{2}:\d{2}:\d{2}(\.\d+)?$"#, options: .regularExpression) != nil {
      formatter.timeZone = TimeZone(secondsFromGMT: 0)
      formatter.dateFormat = time.contains(".") ? "yyyy:MM:dd HH:mm:ss.SSS" : "yyyy:MM:dd HH:mm:ss"
      if let date = formatter.date(from: day + " " + time) {
        return ISO8601DateFormatter().string(from: date)
      }
    }
    return nil
  }
}

import Foundation

struct SKOAppleCredential { let idToken: String; let rawNonce: String }
enum SKOAppleCredentialError: Error { case busy, cancelled, unavailable }

// Correlation and exactly-once delivery only, never an authentication decision.
final class SKOAppleCredentialRequestState {
  private(set) var requestID: String?
  private var started: TimeInterval = 0
  static func validID(_ id: String) -> Bool {
    let bytes = Array(id.utf8)
    return (16...80).contains(bytes.count) && bytes.allSatisfy { (48...57).contains($0) || (65...90).contains($0) || (97...122).contains($0) || $0 == 45 || $0 == 95 }
  }
  private var deadline: TimeInterval = 0
  private var completion: ((Result<SKOAppleCredential, SKOAppleCredentialError>) -> Void)?
  func begin(id: String, enabled: Bool, now: TimeInterval,
    completion: @escaping (Result<SKOAppleCredential, SKOAppleCredentialError>) -> Void) throws {
    guard enabled, now.isFinite, Self.validID(id) else {
      throw SKOAppleCredentialError.unavailable
    }
    guard requestID == nil else { throw SKOAppleCredentialError.busy }
    requestID = id; started = now; deadline = now + 180; self.completion = completion
  }
  @discardableResult func finish(id: String, value: Result<SKOAppleCredential, SKOAppleCredentialError>, now: TimeInterval) -> Bool {
    guard requestID == id else { return false }
    let callback = completion
    let valid = now.isFinite && now >= started && now < deadline
    requestID = nil; started = 0; deadline = 0; completion = nil
    callback?(valid ? value : .failure(.unavailable))
    return true
  }
}
import AuthenticationServices
import CryptoKit
import Security
import UIKit

final class SKOAppleCredentialSource: NSObject,
  ASAuthorizationControllerDelegate, ASAuthorizationControllerPresentationContextProviding {
  private let anchor: UIWindow
  private var controller: ASAuthorizationController?
  private var pending: ((Result<SKOAppleCredential, SKOAppleCredentialError>) -> Void)?
  private var rawNonce: String?
  private var expectedState: String?

  init(anchor: UIWindow) { self.anchor = anchor; super.init() }

  // Retain this object until completion. The caller owns actor/session-history validation.
  func request(completion: @escaping (Result<SKOAppleCredential, SKOAppleCredentialError>) -> Void) {
    dispatchPrecondition(condition: .onQueue(.main))
    guard pending == nil else { completion(.failure(.busy)); return }
    guard let nonce = randomValue(), let state = randomValue() else {
      completion(.failure(.unavailable)); return
    }
    let request = ASAuthorizationAppleIDProvider().createRequest()
    request.requestedScopes = []
    request.nonce = SHA256.hash(data: Data(nonce.utf8)).map { String(format: "%02x", $0) }.joined()
    request.state = state
    rawNonce = nonce; expectedState = state; pending = completion
    let operation = ASAuthorizationController(authorizationRequests: [request])
    controller = operation
    operation.delegate = self
    operation.presentationContextProvider = self
    operation.performRequests()
  }

  func presentationAnchor(for controller: ASAuthorizationController) -> ASPresentationAnchor { anchor }

  func authorizationController(controller: ASAuthorizationController, didCompleteWithAuthorization authorization: ASAuthorization) {
    guard controller === self.controller else { return }
    guard let credential = authorization.credential as? ASAuthorizationAppleIDCredential,
      let nonce = rawNonce, let expected = expectedState, credential.state == expected,
      let bytes = credential.identityToken, bytes.count <= 16384,
      let token = String(data: bytes, encoding: .utf8), !token.isEmpty else {
      finish(.failure(.unavailable)); return
    }
    finish(.success(SKOAppleCredential(idToken: token, rawNonce: nonce)))
  }

  func authorizationController(controller: ASAuthorizationController, didCompleteWithError error: Error) {
    guard controller === self.controller else { return }
    let cancelled = (error as? ASAuthorizationError)?.code == .canceled
    finish(.failure(cancelled ? .cancelled : .unavailable))
  }

  func cancel() {
    dispatchPrecondition(condition: .onQueue(.main))
    let operation = controller
    finish(.failure(.cancelled))
    if #available(iOS 16.0, *) { operation?.cancel() }
  }

  private func finish(_ result: Result<SKOAppleCredential, SKOAppleCredentialError>) {
    let callback = pending
    pending = nil; rawNonce = nil; expectedState = nil
    controller?.delegate = nil; controller?.presentationContextProvider = nil; controller = nil
    callback?(result)
  }

  private func randomValue() -> String? {
    var bytes = [UInt8](repeating: 0, count: 32)
    let status = bytes.withUnsafeMutableBytes { buffer in
      SecRandomCopyBytes(kSecRandomDefault, buffer.count, buffer.baseAddress!)
    }
    guard status == errSecSuccess else { return nil }
    return Data(bytes).base64EncodedString().replacingOccurrences(of: "+", with: "-")
      .replacingOccurrences(of: "/", with: "_").replacingOccurrences(of: "=", with: "")
  }
}

#if canImport(Flutter)
import Flutter

final class SKOAppleCredentialChannel {
  private let channel: FlutterMethodChannel
  private let state = SKOAppleCredentialRequestState()
  private var source: SKOAppleCredentialSource?
  private var backgroundObserver: NSObjectProtocol?
  private var timeout: DispatchWorkItem?
  private let enabled: () -> Bool
  init(messenger: FlutterBinaryMessenger, enabled: @escaping () -> Bool = {
    Bundle.main.object(forInfoDictionaryKey: "SKOAppleCredentialPreparationEnabled") as? Bool == true
  }) {
    self.enabled = enabled
    channel = FlutterMethodChannel(name: "com.skworks.sko/apple_credential", binaryMessenger: messenger)
    channel.setMethodCallHandler { [weak self] call, result in
      guard let self else { result(FlutterError(code: "disposed", message: "Appleの本人確認は準備中です。", details: nil)); return }
      DispatchQueue.main.async { self.handle(call, result) }
    }
    backgroundObserver = NotificationCenter.default.addObserver(forName: UIApplication.didEnterBackgroundNotification, object: nil, queue: .main) { [weak self] _ in
      self?.cancelCurrent()
    }
  }
  private func handle(_ call: FlutterMethodCall, _ result: @escaping FlutterResult) {
    guard call.method == "requestAppleCredential" || call.method == "cancelAppleCredential" else { result(FlutterMethodNotImplemented); return }
    guard let args = call.arguments as? [String: Any], args.count == 1, let id = args["request_id"] as? String,
      SKOAppleCredentialRequestState.validID(id) else {
      result(FlutterError(code: "invalid_request", message: "Appleの本人確認を開始できません。", details: nil)); return
    }
    if call.method == "cancelAppleCredential" {
      guard state.requestID == id else { result(false); return }
      cancelCurrent(); result(true); return
    }
    guard enabled(), UIApplication.shared.applicationState == .active,
      let anchor = UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }).flatMap({ $0.windows }).first(where: { $0.isKeyWindow }) else {
      result(FlutterError(code: "unavailable", message: "Appleによるログインは準備中です。", details: nil)); return
    }
    do {
      try state.begin(id: id, enabled: true, now: ProcessInfo.processInfo.systemUptime) { value in
        switch value {
        case .success(let credential): result(["id_token": credential.idToken, "nonce": credential.rawNonce])
        case .failure(let error):
          let code: String
          switch error { case .busy: code = "busy"; case .cancelled: code = "cancelled"; case .unavailable: code = "unavailable" }
          result(FlutterError(code: code, message: "Appleの本人確認を完了できませんでした。", details: nil))
        }
      }
    } catch {
      result(FlutterError(code: "busy", message: "Appleの本人確認を進めています。", details: nil)); return
    }
    let operation = SKOAppleCredentialSource(anchor: anchor)
    source = operation
    let timer = DispatchWorkItem { [weak self] in self?.cancelCurrent() }
    timeout = timer; DispatchQueue.main.asyncAfter(deadline: .now() + 180, execute: timer)
    operation.request { [weak self, weak operation] value in
      guard let self, self.source === operation else { return }
      self.timeout?.cancel(); self.timeout = nil; self.source = nil
      guard UIApplication.shared.applicationState != .background else {
        self.state.finish(id: id, value: .failure(.cancelled), now: ProcessInfo.processInfo.systemUptime); return
      }
      self.state.finish(id: id, value: value, now: ProcessInfo.processInfo.systemUptime)
    }
  }
  private func cancelCurrent() {
    guard let id = state.requestID else { return }
    timeout?.cancel(); timeout = nil
    state.finish(id: id, value: .failure(.cancelled), now: ProcessInfo.processInfo.systemUptime)
    let current = source; source = nil; current?.cancel()
  }
  deinit {
    timeout?.cancel(); channel.setMethodCallHandler(nil)
    if let observer = backgroundObserver { NotificationCenter.default.removeObserver(observer) }
  }
}
#endif
import Foundation
import CryptoKit
import Security
import LocalAuthentication

// Native-only Ed25519 custody; never Secure Enclave/non-exportability attestation.
// Raw key bytes exist only inside this native implementation and Keychain.
enum SKOQRKeyError: Error { case unavailable }
struct SKOQRKeyScope {
  let actor: String, company: String, device: String
  static func validUUID(_ value: String) -> Bool {
    value.range(of: "^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$", options: .regularExpression) != nil
  }
  init(actor: String, company: String, device: String) throws {
    guard [actor, company, device].allSatisfy(Self.validUUID) else { throw SKOQRKeyError.unavailable }
    self.actor = actor; self.company = company; self.device = device
  }
  var handle: String {
    SHA256.hash(data: Data("sko.qr.scanner.custody.v1\n\(actor)\n\(company)\n\(device)".utf8)).map { String(format: "%02x", $0) }.joined()
  }
}

final class SKOQRScannerKeyCustody {
  static let service = "com.skworks.sko.qr-scanner.ed25519.v1"
  static func accessControl() throws -> SecAccessControl {
    var error: Unmanaged<CFError>?
    guard let access = SecAccessControlCreateWithFlags(nil, kSecAttrAccessibleWhenPasscodeSetThisDeviceOnly, .userPresence, &error) else {
      throw SKOQRKeyError.unavailable
    }
    return access
  }
  static func query(_ scope: SKOQRKeyScope) -> [String: Any] {
    [kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: service,
     kSecAttrAccount as String: scope.handle, kSecAttrSynchronizable as String: false,
     kSecUseDataProtectionKeychain as String: true]
  }
  // The channel requires a fresh deviceOwnerAuthentication before invoking this.
  // Keychain independently enforces userPresence on every retrieval.
  static func prepare(_ scope: SKOQRKeyScope, context: LAContext) throws -> [String: String] {
    var q = query(scope); q[kSecReturnData as String] = true; q[kSecMatchLimit as String] = kSecMatchLimitOne
    q[kSecUseAuthenticationContext as String] = context
    var value: CFTypeRef?
    let status = SecItemCopyMatching(q as CFDictionary, &value)
    let key: Curve25519.Signing.PrivateKey
    if status == errSecSuccess, let data = value as? Data {
      key = try Curve25519.Signing.PrivateKey(rawRepresentation: data)
    } else if status == errSecItemNotFound {
      key = Curve25519.Signing.PrivateKey()
      var add = query(scope); add[kSecAttrAccessControl as String] = try accessControl()
      add[kSecValueData as String] = key.rawRepresentation
      // Do not update/delete/replace on duplicate or an unknown outcome.
      guard SecItemAdd(add as CFDictionary, nil) == errSecSuccess else { throw SKOQRKeyError.unavailable }
    } else { throw SKOQRKeyError.unavailable }
    return ["handle": scope.handle, "publicKeyHex": spki(key.publicKey)]
  }
  static func spki(_ key: Curve25519.Signing.PublicKey) -> String {
    "302a300506032b6570032100" + key.rawRepresentation.map { String(format: "%02x", $0) }.joined()
  }
  static func signingBytes(_ c: [String: Any], scope: SKOQRKeyScope, session: String, publicKey: String) throws -> Data {
    let names = ["id", "company", "actor", "session", "device", "nonce"]
    guard c.count == 10, names.allSatisfy({ (c[$0] as? String).map(SKOQRKeyScope.validUUID) == true }),
      c["actor"] as? String == scope.actor, c["company"] as? String == scope.company,
      c["device"] as? String == scope.device, c["session"] as? String == session,
      c["keyHex"] as? String == publicKey,
      let created = c["createdMs"] as? NSNumber, let expires = c["expiresMs"] as? NSNumber,
      let now = c["databaseNowMs"] as? NSNumber,
      [created, expires, now].allSatisfy({ CFGetTypeID($0) != CFBooleanGetTypeID() && $0.doubleValue.isFinite && $0.doubleValue.rounded() == $0.doubleValue && abs($0.doubleValue) <= 9007199254740991 }),
      expires.int64Value > created.int64Value, expires.int64Value - created.int64Value <= 90000,
      now.int64Value >= created.int64Value, now.int64Value < expires.int64Value else { throw SKOQRKeyError.unavailable }
    return try JSONSerialization.data(withJSONObject: ["sko.qr.scanner.register.key-possession.v1", c["id"]!, scope.company, scope.actor,
      session, scope.device, publicKey, c["nonce"]!, created, expires], options: [.withoutEscapingSlashes])
  }
  static func sign(_ scope: SKOQRKeyScope, session: String, handle: String, challenge: [String: Any], context: LAContext) throws -> [String: String] {
    guard handle == scope.handle, SKOQRKeyScope.validUUID(session) else { throw SKOQRKeyError.unavailable }
    var q = query(scope); q[kSecReturnData as String] = true; q[kSecMatchLimit as String] = kSecMatchLimitOne
    q[kSecUseAuthenticationContext as String] = context
    var value: CFTypeRef?
    guard SecItemCopyMatching(q as CFDictionary, &value) == errSecSuccess, let data = value as? Data else { throw SKOQRKeyError.unavailable }
    let key = try Curve25519.Signing.PrivateKey(rawRepresentation: data)
    let bytes = try signingBytes(challenge, scope: scope, session: session, publicKey: spki(key.publicKey))
    let signature = try key.signature(for: bytes).base64EncodedString().replacingOccurrences(of: "+", with: "-").replacingOccurrences(of: "/", with: "_").replacingOccurrences(of: "=", with: "")
    return ["handle": handle, "signature": signature]
  }
}

#if canImport(Flutter) && canImport(UIKit)
import Flutter
import UIKit

final class SKOQRScannerKeyChannel {
  private let channel: FlutterMethodChannel
  private var context: LAContext?
  private var pendingID: String?
  private var pendingResult: FlutterResult?
  private var observer: NSObjectProtocol?
  private var expiry: DispatchWorkItem?
  init(messenger: FlutterBinaryMessenger) {
    channel = FlutterMethodChannel(name: "com.skworks.sko/qr_scanner_key", binaryMessenger: messenger)
    channel.setMethodCallHandler { [weak self] call, result in
      DispatchQueue.main.async {
        guard let self else { result(FlutterError(code: "unavailable", message: "スキャナー鍵を利用できません。", details: nil)); return }
        self.handle(call, result: result)
      }
    }
    observer = NotificationCenter.default.addObserver(forName: UIApplication.didEnterBackgroundNotification, object: nil, queue: .main) { [weak self] _ in self?.cancel() }
  }
  private func cancel() {
    context?.invalidate(); context = nil; expiry?.cancel(); expiry = nil; pendingID = nil
    let result = pendingResult; pendingResult = nil
    result?(FlutterError(code: "unavailable", message: "スキャナー鍵の確認を完了できません。", details: nil))
  }
  private func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    guard let args = call.arguments as? [String: Any], let id = args["requestId"] as? String, SKOQRKeyScope.validUUID(id) else {
      result(FlutterError(code: "invalid_request", message: "スキャナー鍵を利用できません。", details: nil)); return
    }
    if call.method == "cancel" { if pendingID == id { cancel(); result(true) } else { result(false) }; return }
    guard ["prepare", "sign"].contains(call.method), pendingID == nil,
      Bundle.main.object(forInfoDictionaryKey: "SKOQRScannerKeyPreparationEnabled") as? Bool == true,
      UIApplication.shared.applicationState == .active,
      args.count == (call.method == "prepare" ? 4 : 7),
      let actor = args["actor"] as? String, let company = args["company"] as? String, let device = args["device"] as? String,
      let scope = try? SKOQRKeyScope(actor: actor, company: company, device: device) else {
      result(FlutterError(code: "unavailable", message: "スキャナー登録は準備中です。", details: nil)); return
    }
    let captured = args, operation = call.method, auth = LAContext(), started = ProcessInfo.processInfo.systemUptime
    auth.touchIDAuthenticationAllowableReuseDuration = 0
    context = auth; pendingID = id; pendingResult = result
    let timeout = DispatchWorkItem { [weak self] in if self?.pendingID == id { self?.cancel() } }
    expiry = timeout; DispatchQueue.main.asyncAfter(deadline: .now() + 90, execute: timeout)
    auth.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: "この端末のスキャナー鍵を確認します。") { [weak self] ok, _ in
      DispatchQueue.main.async {
        guard let self, self.pendingID == id else { return }
        guard ok, UIApplication.shared.applicationState == .active, ProcessInfo.processInfo.systemUptime - started < 90 else { self.cancel(); return }
        do {
          let output: [String: String]
          if operation == "prepare" { output = try SKOQRScannerKeyCustody.prepare(scope, context: auth) }
          else {
            guard let session = captured["session"] as? String, let handle = captured["handle"] as? String,
              let challenge = captured["challenge"] as? [String: Any],
              let serverNow = challenge["databaseNowMs"] as? NSNumber, let serverExpiry = challenge["expiresMs"] as? NSNumber,
              (ProcessInfo.processInfo.systemUptime - started) * 1000 < serverExpiry.doubleValue - serverNow.doubleValue else { throw SKOQRKeyError.unavailable }
            output = try SKOQRScannerKeyCustody.sign(scope, session: session, handle: handle, challenge: challenge, context: auth)
          }
          guard self.pendingID == id, UIApplication.shared.applicationState == .active,
            ProcessInfo.processInfo.systemUptime - started < 90 else { self.cancel(); return }
          if operation == "sign" {
            guard let challenge = captured["challenge"] as? [String: Any],
              let now = challenge["databaseNowMs"] as? NSNumber, let end = challenge["expiresMs"] as? NSNumber,
              (ProcessInfo.processInfo.systemUptime - started) * 1000 < end.doubleValue - now.doubleValue else { self.cancel(); return }
          }
          self.expiry?.cancel(); self.expiry = nil; self.context?.invalidate(); self.context = nil
          self.pendingID = nil; let callback = self.pendingResult; self.pendingResult = nil; callback?(output)
        } catch { self.cancel() }
      }
    }
  }
  deinit { context?.invalidate(); expiry?.cancel(); if let observer { NotificationCenter.default.removeObserver(observer) } }
}
#endif
import Foundation
import CryptoKit
import Security
import LocalAuthentication

// Non-secret write-ahead state only. No password, bearer, raw proof, signature,
// private key or caller-selected storage account is accepted by this boundary.
final class SKOQRRegistrationJournal {
  static let service = "com.skworks.sko.qr-scanner.pending.v1"
  static func account(_ actor: String, _ company: String) throws -> String {
    guard SKOQRKeyScope.validUUID(actor), SKOQRKeyScope.validUUID(company) else { throw SKOQRKeyError.unavailable }
    return SHA256.hash(data: Data("sko.qr.scanner.pending.v1\n\(actor)\n\(company)".utf8)).map { String(format: "%02x", $0) }.joined()
  }
  static func query(_ account: String) -> [String: Any] {
    [kSecClass as String:kSecClassGenericPassword,kSecAttrService as String:service,kSecAttrAccount as String:account,
     kSecAttrSynchronizable as String:false,kSecUseDataProtectionKeychain as String:true]
  }
  private static func data(_ account: String) throws -> Data? {
    var q = query(account); q[kSecReturnData as String] = true; q[kSecMatchLimit as String] = kSecMatchLimitOne
    let context = LAContext(); context.interactionNotAllowed = true; q[kSecUseAuthenticationContext as String] = context
    var result: CFTypeRef?; let status = SecItemCopyMatching(q as CFDictionary, &result)
    if status == errSecItemNotFound { return nil }
    guard status == errSecSuccess, let bytes = result as? Data, bytes.count <= 8192 else { throw SKOQRKeyError.unavailable }
    return bytes
  }
  private static func object(_ bytes: Data) throws -> [String: Any] {
    guard let value = try JSONSerialization.jsonObject(with: bytes) as? [String: Any] else { throw SKOQRKeyError.unavailable }; return value
  }
  static func read(actor: String, company: String, session: String) throws -> [String: Any]? {
    let root = try account(actor,company), marker = try data(root + ".marker"), pending = try data(root + ".record")
    if marker == nil && pending == nil { return nil }
    guard let marker, let pending else { throw SKOQRKeyError.unavailable }
    let m = try object(marker), p = try object(pending)
    guard m.count == 5, m["actor"] as? String == actor, m["company"] as? String == company, m["session"] as? String == session,
      p["nonce"] as? String == m["nonce"] as? String, p["device"] as? String == m["device"] as? String else { throw SKOQRKeyError.unavailable }
    try validate(p,actor:actor,company:company,session:session); return p
  }
  private static func add(_ account: String, _ value: [String: Any]) throws {
    var q = query(account); q[kSecAttrAccessible as String] = kSecAttrAccessibleWhenPasscodeSetThisDeviceOnly
    q[kSecValueData as String] = try JSONSerialization.data(withJSONObject:value,options:[.sortedKeys])
    guard SecItemAdd(q as CFDictionary,nil) == errSecSuccess else { throw SKOQRKeyError.unavailable }
  }
  // Explicit NEW logical device setup only, after fresh local user presence.
  // Never called automatically because read() is absent/failed. Any existing or
  // ambiguous custody key blocks initialization rather than replacing it.
  static func create(actor: String, company: String, session: String) throws -> [String: Any] {
    let root = try account(actor,company)
    guard SKOQRKeyScope.validUUID(session), try data(root + ".marker") == nil, try data(root + ".record") == nil else { throw SKOQRKeyError.unavailable }
    var keys: [String: Any] = [kSecClass as String:kSecClassGenericPassword,kSecAttrService as String:SKOQRScannerKeyCustody.service,
      kSecAttrSynchronizable as String:false,kSecUseDataProtectionKeychain as String:true,kSecReturnAttributes as String:true,kSecMatchLimit as String:kSecMatchLimitAll]
    let context = LAContext(); context.interactionNotAllowed = true; keys[kSecUseAuthenticationContext as String] = context
    var existing: CFTypeRef?
    guard SecItemCopyMatching(keys as CFDictionary,&existing) == errSecItemNotFound else { throw SKOQRKeyError.unavailable }
    let device = UUID().uuidString.lowercased(), nonce = UUID().uuidString.lowercased()
    let scope = try SKOQRKeyScope(actor:actor,company:company,device:device)
    let marker: [String: Any] = ["actor":actor,"company":company,"session":session,"device":device,"nonce":nonce]
    let pending: [String: Any] = ["schema":1,"actor":actor,"company":company,"session":session,"device":device,"handle":scope.handle,"nonce":nonce,
      "version":0,"stage":"key_pending","publicKeyHex":NSNull(),"challenge":NSNull(),"challengeRequestId":NSNull(),
      "proofRequestIds":[String](),"completionRequestId":NSNull(),"registrationEventId":NSNull()]
    // Marker first. A crash between these ACKs is a blocked recovery state, not
    // permission to generate another identity. No erase/overwrite API exists.
    try add(root + ".marker",marker); try add(root + ".record",pending)
    guard let result = try read(actor:actor,company:company,session:session), NSDictionary(dictionary:result).isEqual(to:pending) else { throw SKOQRKeyError.unavailable }
    return result
  }
  private static func integer(_ value: Any?) -> Int64? {
    guard let n = value as? NSNumber, CFGetTypeID(n) != CFBooleanGetTypeID(), n.doubleValue.isFinite,
      n.doubleValue.rounded() == n.doubleValue, n.doubleValue >= 0, n.doubleValue <= 9007199254740991 else { return nil }; return n.int64Value
  }
  static func validate(_ p: [String: Any],actor: String,company: String,session: String) throws {
    let fields: Set<String> = ["schema","actor","company","session","device","handle","nonce","version","stage","publicKeyHex","challenge","challengeRequestId","proofRequestIds","completionRequestId","registrationEventId"]
    guard Set(p.keys) == fields, integer(p["schema"]) == 1, p["actor"] as? String == actor,p["company"] as? String == company,
      p["session"] as? String == session, SKOQRKeyScope.validUUID(session), let device = p["device"] as? String,
      let nonce = p["nonce"] as? String, SKOQRKeyScope.validUUID(nonce), integer(p["version"]) != nil,
      let stage = p["stage"] as? String, ["key_pending","key_ready","challenge_sent","challenge_ready","proof_sent","proof_rejected","proof_delivered","proof_lost","completion_sent","confirmed"].contains(stage),
      let attempts = p["proofRequestIds"] as? [String], attempts.count <= 5, Set(attempts).count == attempts.count, attempts.allSatisfy(SKOQRKeyScope.validUUID),
      p["handle"] as? String == (try SKOQRKeyScope(actor:actor,company:company,device:device)).handle else { throw SKOQRKeyError.unavailable }
    for name in ["challengeRequestId","completionRequestId"] {
      guard p[name] is NSNull || (p[name] as? String).map(SKOQRKeyScope.validUUID) == true else { throw SKOQRKeyError.unavailable }
    }
    if stage == "key_pending" { guard p["publicKeyHex"] is NSNull else { throw SKOQRKeyError.unavailable } }
    else { guard let key = p["publicKeyHex"] as? String, key.range(of:"^302a300506032b6570032100[0-9a-f]{64}$",options:.regularExpression) != nil else { throw SKOQRKeyError.unavailable } }
    if let c = p["challenge"] as? [String: Any], let key = p["publicKeyHex"] as? String {
      _ = try SKOQRScannerKeyCustody.signingBytes(c,scope:SKOQRKeyScope(actor:actor,company:company,device:device),session:session,publicKey:key)
    } else if !(p["challenge"] is NSNull) { throw SKOQRKeyError.unavailable }
    let hasChallenge = p["challenge"] is [String: Any], hasRequest = p["challengeRequestId"] is String
    let beforeChallenge = ["key_pending","key_ready"].contains(stage)
    guard hasRequest == !beforeChallenge, hasChallenge == !["key_pending","key_ready","challenge_sent"].contains(stage),
      attempts.isEmpty == ["key_pending","key_ready","challenge_sent","challenge_ready"].contains(stage),
      (p["completionRequestId"] is String) == ["completion_sent","confirmed"].contains(stage),
      (p["registrationEventId"] is String) == (stage == "confirmed") else { throw SKOQRKeyError.unavailable }
    if let event = p["registrationEventId"] as? String { guard let n = UInt64(event), n > 0, n <= UInt64(Int64.max), String(n) == event else { throw SKOQRKeyError.unavailable } }
    else if !(p["registrationEventId"] is NSNull) { throw SKOQRKeyError.unavailable }
  }
  static func transition(_ original: [String: Any],actor: String,company: String,session: String,expectedVersion: Int64,next: String,patch: [String: Any]) throws -> [String: Any] {
    try validate(original,actor:actor,company:company,session:session)
    var current = original
    guard integer(current["version"]) == expectedVersion,let stage = current["stage"] as? String,expectedVersion < 9007199254740991 else { throw SKOQRKeyError.unavailable }
    let rules: [String: [String: Set<String>]] = [
      "key_pending":["key_ready":["publicKeyHex"]],"key_ready":["challenge_sent":["challengeRequestId"]],
      "challenge_sent":["challenge_ready":["challenge"]],"challenge_ready":["proof_sent":["proofRequestId"]],
      "proof_rejected":["proof_sent":["proofRequestId"]],"proof_sent":["proof_rejected":[],"proof_delivered":[],"proof_lost":[]],
      "proof_delivered":["completion_sent":["completionRequestId"],"proof_lost":[]],"completion_sent":["confirmed":["registrationEventId"]]]
    guard let fields = rules[stage]?[next], Set(patch.keys) == fields else { throw SKOQRKeyError.unavailable }
    for (key,value) in patch {
      if key == "proofRequestId" {
        guard let id = value as? String,SKOQRKeyScope.validUUID(id),var attempts = current["proofRequestIds"] as? [String],attempts.count < 5,!attempts.contains(id) else { throw SKOQRKeyError.unavailable }
        attempts.append(id);current["proofRequestIds"] = attempts
      } else { current[key] = value }
    }
    current["stage"] = next;current["version"] = expectedVersion + 1
    try validate(current,actor:actor,company:company,session:session)
    return current
  }
  static func advance(actor: String,company: String,session: String,expectedVersion: Int64,next: String,patch: [String: Any]) throws -> [String: Any] {
    guard let old = try read(actor:actor,company:company,session:session) else { throw SKOQRKeyError.unavailable }
    let current = try transition(old,actor:actor,company:company,session:session,expectedVersion:expectedVersion,next:next,patch:patch)
    let bytes = try JSONSerialization.data(withJSONObject:current,options:[.sortedKeys]);guard bytes.count <= 8192 else { throw SKOQRKeyError.unavailable }
    let root = try account(actor,company)
    // All channel calls are serialized on the app main queue. This read/update
    // is not a cross-process CAS, OS transaction, or physical-device attestation.
    guard SecItemUpdate(query(root + ".record") as CFDictionary,[kSecValueData as String:bytes] as CFDictionary) == errSecSuccess,
      let result = try read(actor:actor,company:company,session:session),NSDictionary(dictionary:result).isEqual(to:current) else { throw SKOQRKeyError.unavailable }
    return result
  }
}

#if canImport(Flutter) && canImport(UIKit)
import Flutter
import UIKit
final class SKOQRRegistrationJournalChannel {
  private let channel: FlutterMethodChannel
  private var context: LAContext?
  private var pendingID: String?
  private var pendingResult: FlutterResult?
  private var timeout: DispatchWorkItem?
  private var observer: NSObjectProtocol?
  init(messenger: FlutterBinaryMessenger) {
    channel = FlutterMethodChannel(name:"com.skworks.sko/qr_scanner_pending",binaryMessenger:messenger)
    channel.setMethodCallHandler { [weak self] call,result in DispatchQueue.main.async {
      guard let self else { result(FlutterError(code:"unavailable",message:"元の登録手続きを確認できません。",details:nil));return }
      self.handle(call,result:result)
    }}
    observer = NotificationCenter.default.addObserver(forName:UIApplication.didEnterBackgroundNotification,object:nil,queue:.main) { [weak self] _ in self?.cancel() }
  }
  private func cancel() {
    context?.invalidate();context=nil;timeout?.cancel();timeout=nil;pendingID=nil
    let result=pendingResult;pendingResult=nil;result?(FlutterError(code:"unavailable",message:"元の登録手続きを確認できません。",details:nil))
  }
  private func handle(_ call: FlutterMethodCall,result: @escaping FlutterResult) {
    guard let args=call.arguments as? [String:Any],let id=args["requestId"] as? String,SKOQRKeyScope.validUUID(id) else {
      result(FlutterError(code:"unavailable",message:"元の登録手続きを確認できません。",details:nil));return
    }
    if call.method == "cancel" { if pendingID == id { cancel();result(true) } else { result(false) };return }
    guard pendingID == nil,Bundle.main.object(forInfoDictionaryKey:"SKOQRScannerKeyPreparationEnabled") as? Bool == true,
      UIApplication.shared.applicationState == .active,let actor=args["actor"] as? String,let company=args["company"] as? String,
      let session=args["session"] as? String,SKOQRKeyScope.validUUID(actor),SKOQRKeyScope.validUUID(company),SKOQRKeyScope.validUUID(session) else {
      result(FlutterError(code:"unavailable",message:"スキャナー登録は準備中です。",details:nil));return
    }
    do {
      if call.method == "read",args.count == 4 {
        if let pending=try SKOQRRegistrationJournal.read(actor:actor,company:company,session:session) { result(["status":"found","pending":pending]) }
        else { result(["status":"absent"]) };return
      }
      if call.method == "advance",args.count == 7,let version=args["expectedVersion"] as? NSNumber,
        CFGetTypeID(version) != CFBooleanGetTypeID(),version.doubleValue.rounded() == version.doubleValue,
        let next=args["nextStage"] as? String,let patch=args["patch"] as? [String:Any] {
        result(try SKOQRRegistrationJournal.advance(actor:actor,company:company,session:session,expectedVersion:version.int64Value,next:next,patch:patch));return
      }
      guard call.method == "createNewLogicalDeviceIntent",args.count == 4 else { throw SKOQRKeyError.unavailable }
      let auth=LAContext(),started=ProcessInfo.processInfo.systemUptime
      auth.touchIDAuthenticationAllowableReuseDuration=0;context=auth;pendingID=id;pendingResult=result
      let expiry=DispatchWorkItem { [weak self] in if self?.pendingID == id { self?.cancel() } };timeout=expiry
      DispatchQueue.main.asyncAfter(deadline:.now()+90,execute:expiry)
      auth.evaluatePolicy(.deviceOwnerAuthentication,localizedReason:"新しい論理スキャナーの登録手続きを開始します。") { [weak self] ok,_ in DispatchQueue.main.async {
        guard let self,self.pendingID == id else { return }
        guard ok,UIApplication.shared.applicationState == .active,ProcessInfo.processInfo.systemUptime-started<90 else { self.cancel();return }
        do {
          let pending=try SKOQRRegistrationJournal.create(actor:actor,company:company,session:session)
          guard self.pendingID == id,UIApplication.shared.applicationState == .active,ProcessInfo.processInfo.systemUptime-started<90 else { self.cancel();return }
          self.context?.invalidate();self.context=nil;self.timeout?.cancel();self.timeout=nil;self.pendingID=nil
          let callback=self.pendingResult;self.pendingResult=nil;callback?(pending)
        } catch { self.cancel() }
      }}
    } catch { result(FlutterError(code:"unavailable",message:"元の登録手続きを確認できません。",details:nil)) }
  }
  deinit { context?.invalidate();timeout?.cancel();if let observer { NotificationCenter.default.removeObserver(observer) } }
}
#endif
// Appended to the generated AppDelegate.swift by prepare_ios.sh.
// Local notifications are reminders only; a payload never authorizes checkout.
final class SkoCheckoutReminders: NSObject, UNUserNotificationCenterDelegate {
  private static let prefix = "sko.checkout.reminder."
  private static let registryKey = "sko.checkout.reminder.identifiers.v1"
  private static let tapKey = "sko.checkout.reminder.pendingTap.v1"
  private let center = UNUserNotificationCenter.current()
  private let channel: FlutterMethodChannel
  private weak var previousDelegate: UNUserNotificationCenterDelegate?
  // All mutations and command callbacks run on the main queue. Invalidate an
  // authorization request when logout/cancellation arrives before its callback.
  private var epoch = 0
  private var revisions: [String: Int] = [:]
  private var identifiers: Set<String>

  init(messenger: FlutterBinaryMessenger) {
    channel = FlutterMethodChannel(name: "com.skworks.skWorks/checkout-reminders", binaryMessenger: messenger)
    identifiers = Set(UserDefaults.standard.stringArray(forKey: Self.registryKey) ?? [])
    super.init()
    previousDelegate = center.delegate
    center.delegate = self
    channel.setMethodCallHandler { [weak self] call, result in
      DispatchQueue.main.async {
        guard let self = self else { result(FlutterError(code: "unavailable", message: "Reminder unavailable", details: nil)); return }
        self.handle(call, result: result)
      }
    }
  }

  private func saveIdentifiers() {
    UserDefaults.standard.set(Array(identifiers).sorted(), forKey: Self.registryKey)
  }

  private static func validSource(_ value: String) -> Bool {
    !value.isEmpty && value.utf8.count <= 160 &&
      value.range(of: "^[A-Za-z0-9:_-]+$", options: .regularExpression) != nil
  }

  private static func status(_ settings: UNNotificationSettings) -> String {
    switch settings.authorizationStatus {
    case .authorized: return "authorized"
    case .provisional: return "provisional"
    case .ephemeral: return "ephemeral"
    case .denied: return "denied"
    case .notDetermined: return "notDetermined"
    @unknown default: return "unknown"
    }
  }

  private func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "status":
      center.getNotificationSettings { settings in
        DispatchQueue.main.async { result(Self.status(settings)) }
      }
    case "requestPermission":
      center.requestAuthorization(options: [.alert, .sound, .badge]) { _, error in
        if let error = error {
          DispatchQueue.main.async { result(FlutterError(code: "permission_request_failed", message: error.localizedDescription, details: nil)) }
          return
        }
        self.center.getNotificationSettings { settings in
          DispatchQueue.main.async { result(Self.status(settings)) }
        }
      }
    case "schedule": schedule(call.arguments, result: result)
    case "cancel":
      guard let args = call.arguments as? [String: Any], let source = args["sourceId"] as? String,
            Self.validSource(source) else {
        result(FlutterError(code: "bad_args", message: "Invalid reminder source", details: nil)); return
      }
      revisions[source, default: 0] += 1
      let matching = identifiers.filter { $0.hasPrefix(Self.prefix + source + ".") }
      identifiers.subtract(matching)
      saveIdentifiers()
      center.removePendingNotificationRequests(withIdentifiers: Array(matching))
      center.removeDeliveredNotifications(withIdentifiers: Array(matching))
      if UserDefaults.standard.string(forKey: Self.tapKey) == source { UserDefaults.standard.removeObject(forKey: Self.tapKey) }
      removeUntrackedRequests(prefix: Self.prefix + source + ".", result: result)
    case "cancelAll":
      epoch += 1
      revisions.removeAll()
      // Cancel only this feature, preserving every other app notification.
      let previous = Array(identifiers)
      identifiers.removeAll()
      saveIdentifiers()
      let preserveTap = (call.arguments as? [String: Any])?["preservePendingTap"] as? Bool == true
      if !preserveTap { UserDefaults.standard.removeObject(forKey: Self.tapKey) }
      center.removePendingNotificationRequests(withIdentifiers: previous)
      center.removeDeliveredNotifications(withIdentifiers: previous)
      removeUntrackedRequests(prefix: Self.prefix, result: result)
    case "consumePendingTap":
      let source = UserDefaults.standard.string(forKey: Self.tapKey)
      // Peek only: a failed server read must not lose a cold-start tap.
      result(source.flatMap { Self.validSource($0) ? $0 : nil })
    case "acknowledgePendingTap":
      guard let args = call.arguments as? [String: Any], let source = args["sourceId"] as? String, Self.validSource(source) else {
        result(FlutterError(code: "bad_args", message: "Invalid reminder source", details: nil)); return
      }
      if UserDefaults.standard.string(forKey: Self.tapKey) == source {
        UserDefaults.standard.removeObject(forKey: Self.tapKey)
        result(true)
      } else { result(false) }
    default: result(FlutterMethodNotImplemented)
    }
  }

  // Reconcile OS-owned requests too, e.g. if process termination interrupted
  // registry persistence. Unique current-attempt IDs protect newer schedules
  // started while these asynchronous enumeration callbacks are pending.
  private func removeUntrackedRequests(prefix: String, result: @escaping FlutterResult) {
    let group = DispatchGroup()
    group.enter()
    center.getPendingNotificationRequests { requests in
      DispatchQueue.main.async {
        let stale = requests.map { $0.identifier }.filter { $0.hasPrefix(prefix) && !self.identifiers.contains($0) }
        self.center.removePendingNotificationRequests(withIdentifiers: stale)
        group.leave()
      }
    }
    group.enter()
    center.getDeliveredNotifications { notifications in
      DispatchQueue.main.async {
        let stale = notifications.map { $0.request.identifier }.filter { $0.hasPrefix(prefix) && !self.identifiers.contains($0) }
        self.center.removeDeliveredNotifications(withIdentifiers: stale)
        group.leave()
      }
    }
    group.notify(queue: .main) { result(true) }
  }

  private func schedule(_ value: Any?, result: @escaping FlutterResult) {
    guard let args = value as? [String: Any], let source = args["sourceId"] as? String,
          Self.validSource(source), let number = args["fireAtEpochMs"] as? NSNumber else {
      result(FlutterError(code: "bad_args", message: "Invalid reminder", details: nil)); return
    }
    let millis = number.doubleValue
    guard millis.isFinite else {
      result(FlutterError(code: "bad_time", message: "Invalid reminder time", details: nil)); return
    }
    let fireAt = Date(timeIntervalSince1970: millis / 1000)
    let delay = fireAt.timeIntervalSinceNow
    guard millis.isFinite, delay > 0, delay <= 8 * 24 * 60 * 60 else {
      result(FlutterError(code: "bad_time", message: "Reminder must be within the next eight days", details: nil)); return
    }
    let capturedEpoch = epoch
    revisions[source, default: 0] += 1
    let revision = revisions[source]!
    center.getNotificationSettings { settings in
      DispatchQueue.main.async {
        guard self.epoch == capturedEpoch, self.revisions[source] == revision else {
          result(FlutterError(code: "cancelled", message: "Reminder cancelled", details: nil)); return
        }
        guard [.authorized, .provisional, .ephemeral].contains(settings.authorizationStatus) else {
          result(FlutterError(code: "permission_denied", message: "Notification permission unavailable", details: nil)); return
        }
        let remaining = fireAt.timeIntervalSinceNow
        guard remaining > 0 else {
          result(FlutterError(code: "bad_time", message: "Reminder time passed", details: nil)); return
        }
        let replaced = self.identifiers.filter { $0.hasPrefix(Self.prefix + source + ".") }
        self.identifiers.subtract(replaced)
        self.center.removePendingNotificationRequests(withIdentifiers: Array(replaced))
        self.center.removeDeliveredNotifications(withIdentifiers: Array(replaced))
        // Unique attempt identifier prevents a late cancelled callback from
        // removing a newer schedule for this same source.
        let identifier = Self.prefix + source + "." + UUID().uuidString
        let content = UNMutableNotificationContent()
        // Generic lock-screen text only. No names, company, wage or credentials.
        content.title = "SKO｜退勤の確認"
        content.body = "退勤予定時刻です。勤務状況を確認してください。"
        content.sound = .default
        content.userInfo = ["skoCheckoutSourceId": source]
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: max(1, remaining), repeats: false)
        let request = UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)
        self.identifiers.insert(identifier)
        self.saveIdentifiers()
        self.center.removePendingNotificationRequests(withIdentifiers: [identifier])
        self.center.add(request) { error in
          DispatchQueue.main.async {
            guard self.epoch == capturedEpoch, self.revisions[source] == revision else {
              self.center.removePendingNotificationRequests(withIdentifiers: [identifier])
              self.center.removeDeliveredNotifications(withIdentifiers: [identifier])
              self.identifiers.remove(identifier)
              self.saveIdentifiers()
              result(FlutterError(code: "cancelled", message: "Reminder cancelled", details: nil)); return
            }
            if let error = error {
              self.identifiers.remove(identifier)
              self.saveIdentifiers()
              result(FlutterError(code: "schedule_failed", message: error.localizedDescription, details: nil))
            } else { result("scheduled") }
          }
        }
      }
    }
  }

  private func ownSource(_ notification: UNNotification) -> String? {
    guard let source = notification.request.content.userInfo["skoCheckoutSourceId"] as? String,
          Self.validSource(source), notification.request.identifier.hasPrefix(Self.prefix + source + "."),
          identifiers.contains(notification.request.identifier) else { return nil }
    return source
  }

  func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification,
                              withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
    if notification.request.identifier.hasPrefix(Self.prefix) {
      DispatchQueue.main.async {
        guard let source = self.ownSource(notification) else { completionHandler([]); return }
        self.channel.invokeMethod("notificationDue", arguments: source)
        completionHandler([.banner, .list, .sound])
      }
    } else if let previous = previousDelegate, previous.responds(to: #selector(UNUserNotificationCenterDelegate.userNotificationCenter(_:willPresent:withCompletionHandler:))) {
      previous.userNotificationCenter?(center, willPresent: notification, withCompletionHandler: completionHandler)
    } else { completionHandler([]) }
  }

  func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse,
                              withCompletionHandler completionHandler: @escaping () -> Void) {
    if response.notification.request.identifier.hasPrefix(Self.prefix) {
      DispatchQueue.main.async {
        guard response.actionIdentifier == UNNotificationDefaultActionIdentifier,
              let source = self.ownSource(response.notification) else { completionHandler(); return }
        UserDefaults.standard.set(source, forKey: Self.tapKey)
        self.channel.invokeMethod("notificationTapped", arguments: source)
        completionHandler()
      }
    } else if let previous = previousDelegate, previous.responds(to: #selector(UNUserNotificationCenterDelegate.userNotificationCenter(_:didReceive:withCompletionHandler:))) {
      previous.userNotificationCenter?(center, didReceive: response, withCompletionHandler: completionHandler)
    } else { completionHandler() }
  }
}

/// Device credential protected by current biometrics, never synced or exported.
/// The server receives a revocable credential, never a local-auth boolean.
private final class SKOSecondaryBiometric113 {
  private let service = "com.skworks.sko.secondary-device.v1"
  private var busy = false
  private var context: LAContext?
  private var observer: NSObjectProtocol?

  init(messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: "sko.secondary_biometric113", binaryMessenger: messenger)
    channel.setMethodCallHandler { [self] call, result in handle(call, result) }
    observer = NotificationCenter.default.addObserver(forName: UIApplication.didEnterBackgroundNotification,
      object: nil, queue: .main) { [weak self] _ in self?.context?.invalidate() }
  }
  deinit { if let observer = observer { NotificationCenter.default.removeObserver(observer) } }
  private func query(_ actor: String) -> [String: Any] {
    [kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: service,
     kSecAttrAccount as String: actor, kSecAttrSynchronizable as String: false,
     kSecUseDataProtectionKeychain as String: true]
  }
  private func device() -> String {
    let key = "sko.secondary-device-id.v1"
    if let id = UserDefaults.standard.string(forKey: key), UUID(uuidString: id) != nil { return id }
    let id = UUID().uuidString.lowercased(); UserDefaults.standard.set(id, forKey: key); return id
  }
  private func handle(_ call: FlutterMethodCall, _ result: @escaping FlutterResult) {
    guard let args = call.arguments as? [String: Any], let actor = args["actor"] as? String,
          UUID(uuidString: actor) != nil else {
      result(FlutterError(code: "invalid_actor", message: "Authentication required", details: nil)); return
    }
    if call.method == "device" { result(device()); return }
    if call.method == "contains" {
      var q = query(actor); q[kSecReturnAttributes as String] = true
      let ctx = LAContext(); ctx.interactionNotAllowed = true
      q[kSecUseAuthenticationContext as String] = ctx
      let status = SecItemCopyMatching(q as CFDictionary, nil)
      result(status == errSecSuccess || status == errSecInteractionNotAllowed); return
    }
    guard call.method == "store" || call.method == "read" else { result(FlutterMethodNotImplemented); return }
    guard !busy else { result(FlutterError(code: "busy", message: "Authentication in progress", details: nil)); return }
    busy = true
    let ctx = LAContext(); ctx.touchIDAuthenticationAllowableReuseDuration = 0
    ctx.localizedFallbackTitle = ""; context = ctx
    let deviceID = device()
    DispatchQueue.global(qos: .userInitiated).async { [self] in
      var output: Any?; var failure: FlutterError?
      if call.method == "store" {
        guard let credential = args["credential"] as? String,
              credential.range(of: "^[0-9a-f]{64}$", options: .regularExpression) != nil else {
          DispatchQueue.main.async { self.busy = false; self.context = nil; result(FlutterError(code: "invalid_credential", message: "Device registration failed", details: nil)) }; return
        }
        var error: Unmanaged<CFError>?
        if let acl = SecAccessControlCreateWithFlags(nil, kSecAttrAccessibleWhenPasscodeSetThisDeviceOnly,
                                                   .biometryCurrentSet, &error) {
          let q = query(actor); SecItemDelete(q as CFDictionary)
          var add = q; add[kSecAttrAccessControl as String] = acl
          add[kSecValueData as String] = credential.data(using: .utf8)!
          let status = SecItemAdd(add as CFDictionary, nil)
          if status != errSecSuccess { failure = FlutterError(code: "storage_failed", message: "Device registration failed", details: nil) }
        } else { failure = FlutterError(code: "unavailable", message: "Biometrics unavailable", details: nil) }
      } else {
        var q = query(actor); q[kSecReturnData as String] = true
        q[kSecUseAuthenticationContext as String] = ctx
        ctx.localizedReason = (args["reason"] as? String) ?? "SKO identity verification"
        var value: CFTypeRef?
        let status = SecItemCopyMatching(q as CFDictionary, &value)
        if status == errSecSuccess, let data = value as? Data,
           let credential = String(data: data, encoding: .utf8) {
          output = ["device": deviceID, "credential": credential]
        } else { failure = FlutterError(code: "authentication_failed", message: "Use the secondary password to register this device again", details: nil) }
      }
      DispatchQueue.main.async {
        self.busy = false; self.context = nil; ctx.invalidate()
        if UIApplication.shared.applicationState == .background {
          result(FlutterError(code: "background", message: "Authentication interrupted", details: nil))
        } else if let failure = failure { result(failure) } else { result(output) }
      }
    }
  }
}


/// On-device document detection, perspective correction and multi-page capture.
private final class SKODocumentScan129: NSObject, VNDocumentCameraViewControllerDelegate {
  private let channel: FlutterMethodChannel
  private var pending: FlutterResult?
  private var maxPages = 8
  init(messenger: FlutterBinaryMessenger) {
    channel = FlutterMethodChannel(name: "sko.document_scan129", binaryMessenger: messenger)
    super.init()
    channel.setMethodCallHandler { [weak self] call, result in
      guard call.method == "scan" else { result(FlutterMethodNotImplemented); return }
      guard let self = self else { result(nil); return }
      guard VNDocumentCameraViewController.isSupported else {
        result(FlutterError(code: "unsupported", message: "Document camera is unavailable", details: nil)); return
      }
      guard self.pending == nil else {
        result(FlutterError(code: "busy", message: "A document scan is already open", details: nil)); return
      }
      DispatchQueue.main.async {
        guard let scene = UIApplication.shared.connectedScenes.first(where: { $0.activationState == .foregroundActive }) as? UIWindowScene,
              var presenter = scene.windows.first(where: { $0.isKeyWindow })?.rootViewController else {
          result(FlutterError(code: "unavailable", message: "Camera presentation unavailable", details: nil)); return
        }
        while let presented = presenter.presentedViewController { presenter = presented }
        let camera = VNDocumentCameraViewController()
        camera.delegate = self
        camera.modalPresentationStyle = .fullScreen
        self.pending = result
        self.maxPages = ((call.arguments as? [String: Any])?["maxPages"] as? Int) == 1 ? 1 : 8
        presenter.present(camera, animated: true)
      }
    }
  }
  func documentCameraViewControllerDidCancel(_ controller: VNDocumentCameraViewController) {
    let result = pending; pending = nil
    controller.dismiss(animated: true) { result?(nil) }
  }
  func documentCameraViewController(_ controller: VNDocumentCameraViewController, didFailWithError error: Error) {
    let result = pending; pending = nil
    controller.dismiss(animated: true) {
      result?(FlutterError(code: "scan_failed", message: "Unable to capture document", details: nil))
    }
  }
  func documentCameraViewController(_ controller: VNDocumentCameraViewController, didFinishWith scan: VNDocumentCameraScan) {
    let result = pending; pending = nil
    guard scan.pageCount > 0 && scan.pageCount <= maxPages else {
      controller.dismiss(animated: true) {
        result?(FlutterError(code: "page_limit", message: "Capture within the page limit", details: nil))
      }; return
    }
    let images = (0..<scan.pageCount).map { scan.imageOfPage(at: $0) }
    controller.dismiss(animated: true) {
      DispatchQueue.global(qos: .userInitiated).async {
        var pages: [FlutterStandardTypedData] = []
        var total = 0
        for image in images {
          let longest = max(image.size.width, image.size.height)
          let factor = min(1, 2200 / max(1, longest))
          let size = CGSize(width: image.size.width * factor, height: image.size.height * factor)
          let format = UIGraphicsImageRendererFormat(); format.scale = 1; format.opaque = true
          let normalized = UIGraphicsImageRenderer(size: size, format: format).image { ctx in
            UIColor.white.setFill(); ctx.fill(CGRect(origin: .zero, size: size))
            image.draw(in: CGRect(origin: .zero, size: size))
          }
          guard let bytes = normalized.jpegData(compressionQuality: 0.88) else {
            DispatchQueue.main.async { result?(FlutterError(code: "scan_failed", message: "Unable to process document", details: nil)) }; return
          }
          total += bytes.count
          guard total <= 18 * 1024 * 1024 else {
            DispatchQueue.main.async { result?(FlutterError(code: "size_limit", message: "Document images are too large", details: nil)) }; return
          }
          pages.append(FlutterStandardTypedData(bytes: bytes))
        }
        DispatchQueue.main.async { result?(pages) }
      }
    }
  }
}
