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
    @State private var sugarLevel = 18
    
    var body: some View {
        VStack(spacing: 0) {
            // 상단 ZZZ 엘렌 조 인테리어 헤더
            HStack(spacing: 12) {
                ZStack {
                    Circle()
                        .fill(Color(red: 0.90, green: 0.18, blue: 0.36))
                        .frame(width: 40, height: 40)
                    Text("🦈")
                        .font(.system(size: 20))
                }
                
                VStack(alignment: .leading, spacing: 2) {
                    Text("엘렌 조 (Ellen Joe)")
                        .font(.headline)
                        .foregroundColor(.white)
                    Text("Victoria Housekeeping · 당분 \(sugarLevel)%")
                        .font(.caption2)
                        .foregroundColor(Color(red: 0.90, green: 0.18, blue: 0.36))
                }
                
                Spacer()
                
                Text(isLoading ? "생각 중..." : "피곤함")
                    .font(.caption)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Color(red: 0.2, green: 0.22, blue: 0.28))
                    .foregroundColor(.gray)
                    .cornerRadius(12)
            }
            .padding()
            .background(Color(red: 0.10, green: 0.11, blue: 0.14))
            
            // 채팅 내역 영역
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(spacing: 14) {
                        ForEach(messages) { msg in
                            HStack(alignment: .top, spacing: 8) {
                                if msg.isUser { Spacer() }
                                
                                if !msg.isUser {
                                    Text("🦈")
                                        .font(.system(size: 16))
                                        .padding(8)
                                        .background(Color(red: 0.18, green: 0.12, blue: 0.16))
                                        .clipShape(Circle())
                                }
                                
                                Text(msg.text)
                                    .padding(13)
                                    .background(msg.isUser ? Color(red: 0.85, green: 0.20, blue: 0.35) : Color(red: 0.16, green: 0.18, blue: 0.23))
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
            
            // 빠른 호출 버튼 바
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    quickButton("🍭 사탕 주기", "엘렌, 딸기맛 사탕 줄까?")
                    quickButton("🍱 메뉴 추천", "오늘 점심 메뉴 골라줘.")
                    quickButton("💤 피곤해", "나 오늘 너무 피곤해.")
                    quickButton("🦈 꼬리 만지기", "상어 꼬리 만져봐도 돼?")
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
            }
            .background(Color(red: 0.09, green: 0.10, blue: 0.13))
            
            // 하단 입력창
            HStack(spacing: 10) {
                Button(action: {
                    voiceManager.toggleRecording { speech in
                        sendMessage(speech)
                    }
                }) {
                    Image(systemName: voiceManager.isRecording ? "stop.circle.fill" : "mic.circle.fill")
                        .font(.system(size: 32))
                        .foregroundColor(voiceManager.isRecording ? .red : Color(red: 0.90, green: 0.18, blue: 0.36))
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
                        .foregroundColor(Color(red: 0.90, green: 0.18, blue: 0.36))
                }
            }
            .padding()
            .background(Color(red: 0.10, green: 0.11, blue: 0.14))
        }
    }
    
    func quickButton(_ title: String, _ promptText: String) -> some View {
        Button(action: {
            sendMessage(promptText)
        }) {
            Text(title)
                .font(.caption)
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(Color(red: 0.18, green: 0.20, blue: 0.26))
                .foregroundColor(.white)
                .cornerRadius(14)
        }
    }
    
    func sendMessage(_ text: String) {
        messages.append(ChatMessage(text: text, isUser: true))
        isLoading = true
        
        // 1. 사탕이나 꼬리 등 원작 특화 즉답 (속도 0.3초 + 당분 회복 이벤트)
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
