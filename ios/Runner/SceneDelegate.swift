import Flutter
import UIKit
import AVFoundation

class SceneDelegate: FlutterSceneDelegate {
  override func sceneDidBecomeActive(_ scene: UIScene) {
    super.sceneDidBecomeActive(scene)
    UIApplication.shared.beginReceivingRemoteControlEvents()
    do {
      try AVAudioSession.sharedInstance().setActive(true)
      print("[SceneDelegate] Audio session reactivated on sceneDidBecomeActive")
    } catch {
      print("[SceneDelegate] setActive error on sceneDidBecomeActive: \(error)")
    }
  }

  override func sceneWillResignActive(_ scene: UIScene) {
    super.sceneWillResignActive(scene)
    UIApplication.shared.beginReceivingRemoteControlEvents()
    do {
      try AVAudioSession.sharedInstance().setActive(true)
      print("[SceneDelegate] Audio session maintained on sceneWillResignActive")
    } catch {
      print("[SceneDelegate] setActive error on sceneWillResignActive: \(error)")
    }
  }

  override func sceneDidEnterBackground(_ scene: UIScene) {
    super.sceneDidEnterBackground(scene)
    UIApplication.shared.beginReceivingRemoteControlEvents()
    do {
      try AVAudioSession.sharedInstance().setActive(true)
      print("[SceneDelegate] Audio session maintained on sceneDidEnterBackground")
    } catch {
      print("[SceneDelegate] setActive error on sceneDidEnterBackground: \(error)")
    }
  }
}
