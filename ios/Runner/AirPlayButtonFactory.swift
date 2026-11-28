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
                let triggered = AirPlayRoutePickerPresenter.shared.present()
                result(triggered)
            }
        } else {
            result(FlutterMethodNotImplemented)
        }
    }
}

private final class AirPlayRoutePickerPresenter: NSObject, AVRoutePickerViewDelegate {
    static let shared = AirPlayRoutePickerPresenter()
    private var activePicker: AVRoutePickerView?

    func present() -> Bool {
        cleanup()

        guard let keyWindow = UIApplication.shared.connectedScenes
            .compactMap({ $0 as? UIWindowScene })
            .flatMap({ $0.windows })
            .first(where: { $0.isKeyWindow }) else {
            return false
        }

        let routePicker = AVRoutePickerView(
            frame: CGRect(x: keyWindow.bounds.midX, y: keyWindow.bounds.maxY - 60, width: 1, height: 1)
        )
        routePicker.prioritizesVideoDevices = false
        routePicker.alpha = 0.01
        routePicker.isUserInteractionEnabled = false
        routePicker.delegate = self
        keyWindow.addSubview(routePicker)
        activePicker = routePicker

        for subview in routePicker.subviews {
            if let button = subview as? UIButton {
                button.sendActions(for: .touchUpInside)
                return true
            }
        }

        cleanup()
        return false
    }

    func routePickerViewDidEndPresentingRoutes(_ routePickerView: AVRoutePickerView) {
        DispatchQueue.main.async { [weak self] in
            if self?.activePicker === routePickerView {
                self?.cleanup()
            } else {
                routePickerView.removeFromSuperview()
            }
        }
    }

    private func cleanup() {
        activePicker?.delegate = nil
        activePicker?.removeFromSuperview()
        activePicker = nil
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
