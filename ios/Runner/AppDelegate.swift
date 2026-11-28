import Flutter
import UIKit
import AVFoundation

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // Enable receiving remote control events (AirPods, Control Center, Lock Screen)
    application.beginReceivingRemoteControlEvents()
    
    // Configure audio session for background playback
    do {
      let audioSession = AVAudioSession.sharedInstance()
      try audioSession.setCategory(.playback, mode: .default, options: [])
      try audioSession.setActive(true)
      print("[AppDelegate] Audio session configured for background playback")
    } catch {
      print("[AppDelegate] Failed to configure audio session: \(error)")
    }
    
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    
    // Register custom iOS plugins
    let systemPluginRegistrar = engineBridge.pluginRegistry.registrar(forPlugin: "iOSSystemPlugin")
    if systemPluginRegistrar != nil {
      iOSSystemPlugin.register(with: systemPluginRegistrar!)
    }
    
    let bluetoothPluginRegistrar = engineBridge.pluginRegistry.registrar(forPlugin: "iOSBluetoothPlugin")
    if bluetoothPluginRegistrar != nil {
      iOSBluetoothPlugin.register(with: bluetoothPluginRegistrar!)
    }

    let airPlayRegistrar = engineBridge.pluginRegistry.registrar(forPlugin: "AirPlayButtonFactory")
    if airPlayRegistrar != nil {
      registerAirPlayButtonFactory(with: airPlayRegistrar!)
    }

    if let volumeRegistrar = engineBridge.pluginRegistry.registrar(forPlugin: "IOSVolumeObserver") {
      let volumeChannel = FlutterEventChannel(
        name: "musly/ios_volume",
        binaryMessenger: volumeRegistrar.messenger()
      )
      let handler = IOSVolumeStreamHandler()
      self.volumeStreamHandler = handler
      volumeChannel.setStreamHandler(handler)
    }
  }

  private var volumeStreamHandler: IOSVolumeStreamHandler?
  
  override func applicationWillResignActive(_ application: UIApplication) {
    // Keep audio session active when app goes to background
    do {
      try AVAudioSession.sharedInstance().setActive(true)
    } catch {
      print("[AppDelegate] Failed to reactivate audio session: \(error)")
    }
    super.applicationWillResignActive(application)
  }
  
  override func applicationDidEnterBackground(_ application: UIApplication) {
    // Maintain audio playback in background
    do {
      try AVAudioSession.sharedInstance().setActive(true)
    } catch {
      print("[AppDelegate] Failed to maintain audio session in background: \(error)")
    }
    super.applicationDidEnterBackground(application)
  }
  
  override func applicationWillTerminate(_ application: UIApplication) {
    super.applicationWillTerminate(application)
  }
}

private class IOSVolumeStreamHandler: NSObject, FlutterStreamHandler {
  private var eventSink: FlutterEventSink?
  private var isObserving = false
  private let audioSession = AVAudioSession.sharedInstance()

  func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
    self.eventSink = events
    if !isObserving {
      audioSession.addObserver(self, forKeyPath: "outputVolume", options: [.new], context: nil)
      isObserving = true
    }
    events(Double(audioSession.outputVolume))
    return nil
  }

  func onCancel(withArguments arguments: Any?) -> FlutterError? {
    if isObserving {
      audioSession.removeObserver(self, forKeyPath: "outputVolume")
      isObserving = false
    }
    eventSink = nil
    return nil
  }

  override func observeValue(
    forKeyPath keyPath: String?,
    of object: Any?,
    change: [NSKeyValueChangeKey: Any]?,
    context: UnsafeMutableRawPointer?
  ) {
    guard keyPath == "outputVolume" else { return }
    let vol = Double(audioSession.outputVolume)
    DispatchQueue.main.async { [weak self] in
      self?.eventSink?(vol)
    }
  }

  deinit {
    if isObserving {
      audioSession.removeObserver(self, forKeyPath: "outputVolume")
      isObserving = false
    }
  }
}
