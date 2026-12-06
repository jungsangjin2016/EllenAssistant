import SwiftUI
import Speech
import AVFoundation

struct ChatMessage: Identifiable {
    let id = UUID()
    let text: String
    let isUser: Bool
}

class VoiceManager: ObservableObject {
    @Published var isRecording = false
    @Published var recognizedText = ""
    
    private let speechRecognizer = SFSpeechRecognizer(locale: Locale(identifier: "ko-KR"))
    private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
    private var recognitionTask: SFSpeechRecognitionTask?
    private let audioEngine = AVAudioEngine()
    private let synthesizer = AVSpeechSynthesizer()
    
    func speakEllen(_ text: String) {
        if synthesizer.isSpeaking {
            synthesizer.stopSpeaking(at: .immediate)
        }
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = AVSpeechSynthesisVoice(language: "ko-KR")
        utterance.rate = 0.48
        utterance.pitchMultiplier = 0.90
        synthesizer.speak(utterance)
    }
    
    func toggleRecording(onFinished: @escaping (String) -> Void) {
        if isRecording {
            audioEngine.stop()
            recognitionRequest?.endAudio()
            isRecording = false
            if !recognizedText.isEmpty {
                let finalStr = recognizedText
                recognizedText = ""
                onFinished(finalStr)
            }
        } else {
            startRecording()
        }
    }
    
    private func startRecording() {
        SFSpeechRecognizer.requestAuthorization { status in
            guard status == .authorized else { return }
            DispatchQueue.main.async {
                self.recognizedText = ""
                let session = AVAudioSession.sharedInstance()
                try? session.setCategory(.playAndRecord, mode: .measurement, options: [.defaultToSpeaker, .duckOthers])
                try? session.setActive(true, options: .notifyOthersOnDeactivation)
                
                self.recognitionRequest = SFSpeechAudioBufferRecognitionRequest()
                let inputNode = self.audioEngine.inputNode
                guard let req = self.recognitionRequest else { return }
                req.shouldReportPartialResults = true
                
                self.recognitionTask = self.speechRecognizer?.recognitionTask(with: req) { result, _ in
                    if let result = result {
                        self.recognizedText = result.bestTranscription.formattedString
                    }
                }
                
                let format = inputNode.outputFormat(forBus: 0)
                inputNode.installTap(onBus: 0, bufferSize: 1024, format: format) { buffer, _ in
                    self.recognitionRequest?.append(buffer)
                }
                
                self.audioEngine.prepare()
                try? self.audioEngine.start()
                self.isRecording = true
            }
        }
    }
}

struct ContentView: View {
    @StateObject private var voiceManager = VoiceManager()
    @State private var messages: [ChatMessage] = [
        ChatMessage(
            text: "...하아. 켰어? 귀찮게... 용건 있으면 말로 하든가 글자로 치든가 빨리 해.",
            isUser: false
        )
    ]
    @State private var inputText = ""
    @State private var isLoading = false
    @State private var sugarLevel = 18
    
    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                Circle()
                    .fill(Color.pink)
                    .frame(width: 38, height: 38)
                    .overlay(Text("🦈").font(.system(size: 18)))
                
                VStack(alignment: .leading, spacing: 2) {
                    Text("엘렌 조 (Ellen Joe)")
                        .font(.headline)
                        .foregroundColor(.white)
                    Text("Victoria Housekeeping · 당분 \(sugarLevel)%")
                        .font(.caption2)
                        .foregroundColor(.pink)
                }
                
                Spacer()
                
                Text(isLoading ? "생각 중..." : "피곤함")
                    .font(.caption)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Color.white.opacity(0.1))
                    .foregroundColor(.gray)
                    .cornerRadius(12)
            }
            .padding()
            .background(Color(red: 0.10, green: 0.11, blue: 0.14))
                        ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(spacing: 14) {
                        ForEach(messages) { msg in
                            HStack(alignment: .top, spacing: 8) {
                                if msg.isUser { Spacer() }
                                
                                if !msg.isUser {
                                    Text("🦈")
                                        .font(.system(size: 15))
                                        .padding(8)
                                        .background(Color.pink.opacity(0.2))
                                        .clipShape(Circle())
                                }
                                
                                Text(msg.text)
                                    .padding(13)
                                    .background(msg.isUser ? Color.pink : Color(red: 0.16, green: 0.18, blue: 0.23))
                                    .foregroundColor(.white)
                                    .cornerRadius(16)
                                    .frame(maxWidth: 255, alignment: msg.isUser ? .trailing : .leading)
                                
                                if !msg.isUser { Spacer() }
                            }
                            .id(msg.id)
                        }
                    }
                    .padding()
                }
                .onChange(of: messages.count) { _ in
                    if let last = messages.last {
                        proxy.scrollTo(last.id, anchor: .bottom)
                    }
                }
            }
            .background(Color(red: 0.07, green: 0.08, blue: 0.10))
            
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    Button("🍭 사탕 주기") { sendMessage("엘렌, 딸기맛 사탕 줄까?") }
                        .buttonStyle(.borderedProminent)
                        .tint(Color.white.opacity(0.12))
                        .font(.caption)
                    Button("🍱 메뉴 추천") { sendMessage("오늘 점심 메뉴 골라줘.") }
                        .buttonStyle(.borderedProminent)
                        .tint(Color.white.opacity(0.12))
                        .font(.caption)
                    Button("💤 피곤해") { sendMessage("나 오늘 너무 피곤해.") }
                        .buttonStyle(.borderedProminent)
                        .tint(Color.white.opacity(0.12))
                        .font(.caption)
                    Button("🦈 꼬리 만지기") { sendMessage("상어 꼬리 만져봐도 돼?") }
                        .buttonStyle(.borderedProminent)
                        .tint(Color.white.opacity(0.12))
                        .font(.caption)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
            }
            .background(Color(red: 0.09, green: 0.10, blue: 0.13))
            
            HStack(spacing: 10) {
                Button(action: {
                    voiceManager.toggleRecording { speech in
                        sendMessage(speech)
                    }
                }) {
                    Image(systemName: voiceManager.isRecording ? "stop.circle.fill" : "mic.circle.fill")
                        .font(.system(size: 32))
                        .foregroundColor(voiceManager.isRecording ? .red : .pink)
                }
                
                TextField(
                    voiceManager.isRecording ? "듣고 있어... 말해" : "엘렌에게 말 걸기...",
                    text: voiceManager.isRecording ? $voiceManager.recognizedText : $inputText
                )
                .padding(11)
                .background(Color(red: 0.16, green: 0.18, blue: 0.22))
                .foregroundColor(.white)
                .cornerRadius(20)
                
                Button(action: {
                    if !inputText.isEmpty {
                        let t = inputText
                        inputText = ""
                        sendMessage(t)
                    }
                }) {
                    Image(systemName: "arrow.up.circle.fill")
                        .font(.system(size: 32))
                        .foregroundColor(.pink)
                }
            }
            .padding()
            .background(Color(red: 0.10, green: 0.11, blue: 0.14))
        }
    }
    
    func sendMessage(_ text: String) {
        messages.append(ChatMessage(text: text, isUser: true))
        isLoading = true
        
        if text.contains("사탕") {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                isLoading = false
                sugarLevel = min(100, sugarLevel + 25)
                let reply = "...어? 진짜? 딸기맛이면 받을게. ...고마워. 당 떨어져서 쓰러지기 직전이었는데 좀 살 것 같네."
                messages.append(ChatMessage(text: reply, isUser: false))
                voiceManager.speakEllen(reply)
            }
            return
        }
        
        if text.contains("꼬리") {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                isLoading = false
                let reply = "하? 너 지금 제정신이야? 내 꼬리 손질하는 게 얼마나 귀찮은지 알기나 해? 손대면 가만 안 둬."
                messages.append(ChatMessage(text: reply, isUser: false))
                voiceManager.speakEllen(reply)
            }
            return
        }
        
        guard let url = URL(string: "https://pollinations.ai") else {
            isLoading = false
            return
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.addValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let systemMsg = "너는 젠레스 존 제로의 엘렌 조다. 상어 수인 메이드이자 여고생이며 항상 피곤하고 귀찮아하지만 맡은 일은 완벽히 처리한다. 100% 건조한 반말만 쓰고 느낌표나 이모티콘은 절대 쓰지 마."
        let body: [String: Any] = [
            "model": "openai",
            "messages": [
                ["role": "system", "content": systemMsg],
                ["role": "user", "content": text]
            ]
        ]
        request.httpBody = try? JSONSerialization.data(withJSONObject: body)
        
        URLSession.shared.dataTask(with: request) { data, _, _ in
            DispatchQueue.main.async {
                isLoading = false
                var finalReply = "...하아. 지금 당 떨어져서 생각할 힘이 없네. 잠깐 뒤에 다시 말해줘."
                
                if let data = data,
                   let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                   let choices = json["choices"] as? [[String: Any]],
                   let message = choices.first?["message"] as? [String: Any],
                   let content = message["content"] as? String {
                    let trimmed = content.trimmingCharacters(in: .whitespacesAndNewlines)
                    if !trimmed.isEmpty && !trimmed.contains("<!DOCTYPE") {
                        finalReply = trimmed
                    }
                }
                
                messages.append(ChatMessage(text: finalReply, isUser: false))
                voiceManager.speakEllen(finalReply)
            }
        }.resume()
    }
}
