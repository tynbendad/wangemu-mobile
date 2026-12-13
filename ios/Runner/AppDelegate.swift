import AVFoundation
import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private var bellChannel: FlutterMethodChannel?
  private var bellPlayer: AVAudioPlayer?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)

    let channel = FlutterMethodChannel(
      name: "wangemu/bell",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    channel.setMethodCallHandler { [weak self] call, result in
      if call.method == "playBell" {
        self?.playBell()
        result(nil)
      } else {
        result(FlutterMethodNotImplemented)
      }
    }
    bellChannel = channel
  }

  private func ensureBellPlayer() -> AVAudioPlayer? {
    if let player = bellPlayer {
      return player
    }
    do {
      try AVAudioSession.sharedInstance().setCategory(.ambient, options: .mixWithOthers)
      try AVAudioSession.sharedInstance().setActive(true)
      let player = try AVAudioPlayer(data: makeBellWavData())
      player.prepareToPlay()
      bellPlayer = player
      return player
    } catch {
      return nil
    }
  }

  private func playBell() {
    guard let player = ensureBellPlayer() else { return }
    player.currentTime = 0
    player.play()
  }

  private func makeBellWavData() -> Data {
    let sampleRate: UInt32 = 44100
    let numSamples = Int(Double(sampleRate) * 0.10) // 100 ms
    let fadeSamples = Int(Double(sampleRate) * 0.003) // 3 ms fade-in/out
    let freq = 1100.0 // Wang 2200 CRT bell frequency
    let clip = 0.70
    let gain = 0.55

    let dataSize = UInt32(numSamples * 2)
    let chunkSize = UInt32(36) + dataSize
    let byteRate = sampleRate * 2

    var data = Data(capacity: 44 + Int(dataSize))
    func appendLE<T: FixedWidthInteger>(_ value: T) {
      var le = value.littleEndian
      withUnsafeBytes(of: &le) { data.append(contentsOf: $0) }
    }

    data.append(contentsOf: [0x52, 0x49, 0x46, 0x46]) // "RIFF"
    appendLE(chunkSize)
    data.append(contentsOf: [0x57, 0x41, 0x56, 0x45]) // "WAVE"
    data.append(contentsOf: [0x66, 0x6D, 0x74, 0x20]) // "fmt "
    appendLE(UInt32(16))
    appendLE(UInt16(1)) // PCM
    appendLE(UInt16(1)) // Mono
    appendLE(sampleRate)
    appendLE(byteRate)
    appendLE(UInt16(2)) // Block align
    appendLE(UInt16(16)) // Bits per sample
    data.append(contentsOf: [0x64, 0x61, 0x74, 0x61]) // "data"
    appendLE(dataSize)

    for n in 0..<numSamples {
      let raw = sin(2.0 * Double.pi * freq * Double(n) / Double(sampleRate))
      let clipped = max(-clip, min(clip, raw)) / clip
      let env: Double
      if n < fadeSamples {
        env = Double(n) / Double(fadeSamples)
      } else if n >= numSamples - fadeSamples {
        env = Double(numSamples - 1 - n) / Double(fadeSamples)
      } else {
        env = 1.0
      }
      let sample = Int16(clipped * env * gain * Double(Int16.max))
      appendLE(sample)
    }

    return data
  }
}
