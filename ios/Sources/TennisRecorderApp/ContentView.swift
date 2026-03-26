import SwiftUI

struct PhaseRow: Identifiable {
    let id = UUID()
    let name: String
    let time: Double
    let score: Int
}

struct AnalysisResult {
    let swingType: String
    let otherSwing: String
    let dominantHand: String
    let overallScore: Int
    let phaseRows: [PhaseRow]
    let tips: [String]
}

enum Sport: String, CaseIterable, Identifiable {
    case tennis
    case golf

    var id: String { rawValue }

    var title: String {
        switch self {
        case .tennis: return "Tennis"
        case .golf: return "Golf"
        }
    }

    var endpoint: String {
        switch self {
        case .tennis: return "http://192.168.0.134:9090/analyze"
        case .golf: return "http://192.168.0.134:9091/analyze"
        }
    }
}

struct ContentView: View {
    @State private var stage: Stage = .intro
    @State private var selectedSport: Sport? = nil

    var body: some View {
        switch stage {
        case .intro:
            IntroView {
                stage = .select
            }
        case .select:
            SelectionView { sport in
                selectedSport = sport
                stage = .record
            }
        case .record:
            if let sport = selectedSport {
                RecorderView(sport: sport) {
                    stage = .select
                }
            }
        }
    }

    enum Stage {
        case intro
        case select
        case record
    }
}

struct IntroView: View {
    @State private var animate = false
    let onContinue: () -> Void

    var body: some View {
        VStack(spacing: 24) {
            ZStack {
                Circle()
                    .stroke(lineWidth: 6)
                    .frame(width: 120, height: 120)
                    .foregroundColor(.blue.opacity(0.3))
                Image(systemName: "figure.tennis")
                    .font(.system(size: 46))
                    .rotationEffect(.degrees(animate ? 10 : -10))
                    .scaleEffect(animate ? 1.05 : 0.95)
                    .animation(.easeInOut(duration: 1.2).repeatForever(autoreverses: true), value: animate)
            }

            Text("Motion Analysis")
                .font(.title)
                .bold()
            Text("Record your swing and get instant feedback")
                .font(.subheadline)
                .foregroundColor(.gray)

            Button("Get Started") {
                onContinue()
            }
            .buttonStyle(.borderedProminent)
        }
        .onAppear { animate = true }
        .padding()
    }
}

struct SelectionView: View {
    let onSelect: (Sport) -> Void

    var body: some View {
        VStack(spacing: 20) {
            Text("Choose Sport")
                .font(.title2)
                .bold()

            ForEach(Sport.allCases) { sport in
                Button(sport.title) {
                    onSelect(sport)
                }
                .buttonStyle(.borderedProminent)
                .frame(maxWidth: .infinity)
            }
        }
        .padding()
    }
}

struct RecorderView: View {
    let sport: Sport
    let onBack: () -> Void

    @State private var status: String = "Initializing..."
    @StateObject private var recorder = CameraRecorder()
    @State private var showPicker: Bool = false
    @State private var result: AnalysisResult?

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                HStack {
                    Button("Back") { onBack() }
                        .buttonStyle(.bordered)
                    Spacer()
                    Text("\(sport.title) Motion Analysis")
                        .font(.title3)
                        .bold()
                    Spacer()
                }

                CameraPreviewView(session: recorder.captureSession)
                    .frame(height: 300)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.gray.opacity(0.3)))

                Text(status)
                    .font(.body)
                    .foregroundColor(.gray)

                if let result {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Swing: \(result.swingType.capitalized) • \(result.dominantHand.capitalized)-handed")
                            .font(.headline)
                        Text("Other swing: \(result.otherSwing)")
                            .font(.caption)
                            .foregroundColor(.gray)
                        Text("Overall Score: \(result.overallScore)")
                            .font(.subheadline)

                        VStack(spacing: 4) {
                            HStack {
                                Text("Phase").bold()
                                Spacer()
                                Text("Time (s)").bold()
                                Spacer()
                                Text("Score").bold()
                            }
                            .font(.caption)

                            ForEach(result.phaseRows) { row in
                                HStack {
                                    Text(row.name.replacingOccurrences(of: "_", with: " ").capitalized)
                                    Spacer()
                                    Text(String(format: "%.2f", row.time))
                                    Spacer()
                                    Text("\(row.score)")
                                }
                                .font(.caption)
                            }
                        }
                        .padding(8)
                        .background(Color.gray.opacity(0.1))
                        .cornerRadius(8)

                        if !result.tips.isEmpty {
                            Text("Tips")
                                .font(.headline)
                            ForEach(result.tips, id: \.self) { tip in
                                Text("• \(tip)")
                                    .font(.caption)
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }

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

                Button("Upload from Library") {
                    showPicker = true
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
            .sheet(isPresented: $showPicker) {
                VideoPicker { url in
                    if let url {
                        status = "Uploading..."
                        upload(url: url)
                    } else {
                        status = "Failed to load video"
                    }
                }
            }
        }
    }

    private func upload(url: URL) {
        status = "Uploading..."
        result = nil
        let endpoint = URL(string: sport.endpoint)!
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

        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 180
        config.timeoutIntervalForResource = 300
        let session = URLSession(configuration: config)
        session.uploadTask(with: request, from: body) { data, _, error in
            DispatchQueue.main.async {
                if let error = error {
                    status = "Upload failed: \(error.localizedDescription)"
                    return
                }
                guard let data = data else {
                    status = "No response"
                    return
                }
                if let parsed = parseResult(data: data) {
                    result = parsed
                    status = "Analysis complete"
                } else if let str = String(data: data, encoding: .utf8) {
                    status = "Result: \(str)"
                } else {
                    status = "No response"
                }
            }
        }.resume()
    }

    private func parseResult(data: Data) -> AnalysisResult? {
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return nil }
        let swingType = (json["swing_type"] as? String) ?? "unknown"
        let otherSwing = (json["other_swing"] as? String) ?? "N/A"
        let dominantHand = (json["dominant_hand"] as? String) ?? "unknown"
        let overallScore = (json["overall_score"] as? Int) ?? 0
        let tips = (json["tips"] as? [String]) ?? []

        let phaseTimings = json["phase_timings"] as? [String: Double] ?? [:]
        let phaseScores = json["phase_scores"] as? [String: Int] ?? [:]
        let order = ["ready", "backswing", "forward", "contact", "follow_through"]
        let rows = order.compactMap { name -> PhaseRow? in
            guard let t = phaseTimings[name], let s = phaseScores[name] else { return nil }
            return PhaseRow(name: name, time: t, score: s)
        }

        return AnalysisResult(swingType: swingType, otherSwing: otherSwing, dominantHand: dominantHand, overallScore: overallScore, phaseRows: rows, tips: tips)
    }
}
