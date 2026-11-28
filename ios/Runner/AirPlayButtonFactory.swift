import Flutter
import UIKit
import AVKit

/// Registers the AirPlay button platform view factory and method channel.
/// Call from AppDelegate after GeneratedPluginRegistrant.register().
func registerAirPlayButtonFactory(with registrar: FlutterPluginRegistrar) {
    let factory = AirPlayButtonFactory(messenger: registrar.messenger())
    registrar.register(factory, withId: "musly/airplay_button")
    
    let channel = FlutterMethodChannel(name: "musly/airplay", binaryMessenger: registrar.messenger())
    channel.setMethodCallHandler { call, result in
        if call.method == "showPicker" {
            DispatchQueue.main.async {
                let routePicker = AVRoutePickerView(frame: CGRect(x: -100, y: -100, width: 1, height: 1))
                routePicker.prioritizesVideoDevices = false
                routePicker.isHidden = true
                let keyWindow = UIApplication.shared.connectedScenes
                    .compactMap { $0 as? UIWindowScene }
                    .flatMap { $0.windows }
                    .first(where: { $0.isKeyWindow })
                keyWindow?.addSubview(routePicker)
                var triggered = false
                for subview in routePicker.subviews {
                    if let button = subview as? UIButton {
                        button.sendActions(for: .touchUpInside)
                        triggered = true
                        break
                    }
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                    routePicker.removeFromSuperview()
                }
                result(triggered)
            }
        } else {
            result(FlutterMethodNotImplemented)
        }
    }
}

// MARK: - Factory

class AirPlayButtonFactory: NSObject, FlutterPlatformViewFactory {
    private let messenger: FlutterBinaryMessenger

    init(messenger: FlutterBinaryMessenger) {
        self.messenger = messenger
    }

    func create(
        withFrame frame: CGRect,
        viewIdentifier viewId: Int64,
        arguments args: Any?
    ) -> FlutterPlatformView {
        return AirPlayButtonView(frame: frame, args: args as? [String: Any])
    }

    func createArgsCodec() -> FlutterMessageCodec & NSObjectProtocol {
        return FlutterStandardMessageCodec.sharedInstance()
    }
}

// MARK: - Platform view

class AirPlayButtonView: NSObject, FlutterPlatformView {
    private let routePickerView: AVRoutePickerView

    init(frame: CGRect, args: [String: Any]?) {
        routePickerView = AVRoutePickerView(frame: frame)
        routePickerView.prioritizesVideoDevices = false

        // Tint from Flutter args (passed as 0xAARRGGBB int), default white.
        if let colorValue = args?["tintColor"] as? Int {
            let a = CGFloat((colorValue >> 24) & 0xFF) / 255.0
            let r = CGFloat((colorValue >> 16) & 0xFF) / 255.0
            let g = CGFloat((colorValue >>  8) & 0xFF) / 255.0
            let b = CGFloat((colorValue      ) & 0xFF) / 255.0
            routePickerView.tintColor = UIColor(red: r, green: g, blue: b, alpha: a)
            routePickerView.activeTintColor = UIColor(red: r, green: g, blue: b, alpha: a)
        } else {
            routePickerView.tintColor = .white
            routePickerView.activeTintColor = .white
        }

        routePickerView.backgroundColor = .clear
        super.init()
    }

    func view() -> UIView {
        return routePickerView
    }
}
