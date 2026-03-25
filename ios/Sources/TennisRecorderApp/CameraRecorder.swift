import Foundation
import AVFoundation

final class CameraRecorder: NSObject, ObservableObject, AVCaptureFileOutputRecordingDelegate {
    @Published var isRecording: Bool = false
    @Published var lastVideoURL: URL?
    @Published var status: String = ""

    private let session = AVCaptureSession()
    var captureSession: AVCaptureSession { session }
    private let movieOutput = AVCaptureMovieFileOutput()
    private let sessionQueue = DispatchQueue(label: "camera.session.queue")
    private var configured = false

    override init() {
        super.init()
    }

    func requestPermissionsAndConfigure() {
        let group = DispatchGroup()
        var videoGranted = false
        var audioGranted = false

        group.enter()
        AVCaptureDevice.requestAccess(for: .video) { granted in
            videoGranted = granted
            group.leave()
        }

        group.enter()
        AVCaptureDevice.requestAccess(for: .audio) { granted in
            audioGranted = granted
            group.leave()
        }

        group.notify(queue: .main) {
            if !videoGranted {
                self.status = "Camera permission denied"
                return
            }
            if !audioGranted {
                self.status = "Microphone permission denied"
                return
            }
            self.configureSession()
        }
    }

    private func configureSession() {
        if configured { return }
        configured = true
        sessionQueue.async {
            self.session.beginConfiguration()
            self.session.sessionPreset = .high

            // Video input
            guard let videoDevice = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back),
                  let videoInput = try? AVCaptureDeviceInput(device: videoDevice),
                  self.session.canAddInput(videoInput) else {
                self.session.commitConfiguration()
                DispatchQueue.main.async { self.status = "Camera unavailable" }
                return
            }
            self.session.addInput(videoInput)

            // Audio input
            if let audioDevice = AVCaptureDevice.default(for: .audio),
               let audioInput = try? AVCaptureDeviceInput(device: audioDevice),
               self.session.canAddInput(audioInput) {
                self.session.addInput(audioInput)
            }

            if self.session.canAddOutput(self.movieOutput) {
                self.session.addOutput(self.movieOutput)
            }

            self.session.commitConfiguration()
            self.session.startRunning()
            DispatchQueue.main.async { self.status = "Ready" }
        }
    }

    func startRecording() {
        sessionQueue.async {
            guard self.session.isRunning else {
                DispatchQueue.main.async { self.status = "Session not running" }
                return
            }
            let outputURL = FileManager.default.temporaryDirectory.appendingPathComponent("swing_\(UUID().uuidString).mov")
            self.movieOutput.startRecording(to: outputURL, recordingDelegate: self)
            DispatchQueue.main.async { self.isRecording = true }
        }
    }

    func stopRecording() {
        sessionQueue.async {
            if self.movieOutput.isRecording {
                self.movieOutput.stopRecording()
            }
        }
    }

    // MARK: - AVCaptureFileOutputRecordingDelegate
    func fileOutput(_ output: AVCaptureFileOutput, didFinishRecordingTo outputFileURL: URL, from connections: [AVCaptureConnection], error: Error?) {
        DispatchQueue.main.async {
            self.isRecording = false
            if let _ = error {
                return
            }
            self.lastVideoURL = outputFileURL
        }
    }
}
