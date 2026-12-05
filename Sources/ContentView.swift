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
                onFinished(recognizedText)
                recognizedText = ""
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
    
    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("엘렌 조 (전담 비서)")
                    .font(.headline)
                    .foregroundColor(.white)
                Spacer()
                Text(isLoading ? "생각 중..." : "피곤함")
                    .font(.caption)
                    .foregroundColor(.gray)
            }
            .padding()
            .background(Color(red: 0.12, green: 0.13, blue: 0.16))
            
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(spacing: 12) {
                        ForEach(messages) { msg in
                            HStack {
                                if msg.isUser { Spacer() }
                                Text(msg.text)
                                    .padding(12)
                                    .background(msg.isUser ? Color(red: 0.85, green: 0.22, blue: 0.35) : Color(red: 0.2, green: 0.22, blue: 0.26))
                                    .foregroundColor(.white)
                                    .cornerRadius(16)
                                    .frame(maxWidth: 260, alignment: msg.isUser ? .trailing : .leading)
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
            .background(Color(red: 0.08, green: 0.09, blue: 0.11))
            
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
                .padding(10)
                .background(Color(red: 0.18, green: 0.19, blue: 0.22))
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
            .background(Color(red: 0.12, green: 0.13, blue: 0.16))
        }
    }
    
    func sendMessage(_ text: String) {
        messages.append(ChatMessage(text: text, isUser: true))
        isLoading = true
        
        let p1 = "너는 젠레스 존 제로의 엘렌 조다. 상어 수인 메이드이자 여고생이며 항상 피곤하고 귀찮아하지만 맡은 일은 완벽히 처리한다."
        let p2 = "100% 건조한 반말만 쓰고 느낌표나 이모티콘은 절대 쓰지 마. 사용자 말: \(text)"
        let prompt = "\(p1) \(p2)"
        
        guard let encoded = prompt.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed),
              let url = URL(string: "https://pollinations.ai") else {
            isLoading = false
            return
        }
        
        URLSession.shared.dataTask(with: url) { data, _, _ in
            DispatchQueue.main.async {
                isLoading = false
                let raw = (data != nil ? String(data: data!, encoding: .utf8) : nil) ?? "...하아. 네트워크가 이상해서 대답하기 귀찮아졌어."
                let cleanReply = raw.trimmingCharacters(in: .whitespacesAndNewlines)
                messages.append(ChatMessage(text: cleanReply, isUser: false))
                voiceManager.speakEllen(cleanReply)
            }
        }.resume()
    }
}
