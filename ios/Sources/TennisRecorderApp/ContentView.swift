import SwiftUI

struct ContentView: View {
    @State private var status: String = "Initializing..."
    @StateObject private var recorder = CameraRecorder()

    var body: some View {
        VStack(spacing: 16) {
            Text("Tennis Motion Analysis")
                .font(.title2)

            CameraPreviewView(session: recorder.captureSession)
                .frame(height: 300)
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.gray.opacity(0.3)))

            Text(status)
                .font(.body)
                .foregroundColor(.gray)

            Button(recorder.isRecording ? "Stop" : "Record") {
                if recorder.isRecording {
                    recorder.stopRecording()
                    status = "Stopped"
                } else {
                    recorder.startRecording()
                    status = "Recording..."
                }
            }
            .buttonStyle(.borderedProminent)

            Button("Upload & Analyze") {
                guard let url = recorder.lastVideoURL else {
                    status = "No video"
                    return
                }
                upload(url: url)
            }
            .buttonStyle(.bordered)

            PhotosPicker(selection: $pickerItem, matching: .videos, photoLibrary: .shared()) {
                Text("Upload from Library")
            }
            .buttonStyle(.bordered)
        }
        .padding()
        .onAppear {
            recorder.requestPermissionsAndConfigure()
        }
        .onReceive(recorder.$status) { s in
            if !s.isEmpty { status = s }
        }
    }

    func upload(url: URL) {
        status = "Uploading..."
        let endpoint = URL(string: "http://192.168.0.134:9090/analyze")!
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
     }
        }.resume()
    }
}
tent-Type: video/quicktime\r\n\r\n".data(using: .utf8)!)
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
