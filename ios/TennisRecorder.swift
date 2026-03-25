import SwiftUI
import AVFoundation

struct ContentView: View {
    @State private var status: String = "Ready"
    @State private var isRecording = false
    @State private var videoURL: URL?

    var body: some View {
        VStack(spacing: 16) {
            Text("Tennis Motion Analysis")
                .font(.title2)
            Text(status)
                .font(.body)
                .foregroundColor(.gray)

            Button(isRecording ? "Stop" : "Record") {
                // TODO: start/stop recording using AVCaptureMovieFileOutput
                status = isRecording ? "Stopped" : "Recording..."
                isRecording.toggle()
            }
            .buttonStyle(.borderedProminent)

            Button("Upload & Analyze") {
                guard let url = videoURL else {
                    status = "No video"
                    return
                }
                upload(url: url)
            }
            .buttonStyle(.bordered)
        }
        .padding()
    }

    func upload(url: URL) {
        status = "Uploading..."
        let endpoint = URL(string: "http://192.168.0.134:18789/__openclaw__/skills/tennis-motion-analysis/analyze")!
        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"

        let boundary = "Boundary-\(UUID().uuidString)"
        request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")

        var body = Data()
        body.append("--\(boundary)\r\n".data(using: .utf8)!)
        body.append("Content-Disposition: form-data; name=\"file\"; filename=\"swing.mov\"\r\n".data(using: .utf8)!)
        body.append("Content-Type: video/quicktime\r\n\r\n".data(using: .utf8)!)
        body.append(try! Data(contentsOf: url))
        body.append("\r\n--\(boundary)--\r\n".data(using: .utf8)!)

        URLSession.shared.uploadTask(with: request, from: body) { data, _, error in
            DispatchQueue.main.async {
                if let error = error {
                    status = "Upload failed: \(error.localizedDescription)"
                    return
                }
                if let data = data, let str = String(data: data, encoding: .utf8) {
                    status = "Result: \(str)"
                } else {
                    status = "No response"
                }
            }
        }.resume()
    }
}
