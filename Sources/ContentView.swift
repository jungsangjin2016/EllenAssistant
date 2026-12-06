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
        utterance.rate = 0.49
        utterance.pitchMultiplier = 0.92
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
            // 상단 헤더
            HStack(spacing: 12) {
                ZStack {
                    Circle()
                        .fill(Color(red: 0.85, green: 0.22, blue: 0.35))
                        .frame(width: 38, height: 38)
                    Text("🦈")
                        .font(.system(size: 20))
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text("엘렌 조 (Ellen Joe)")
                        .font(.headline)
                        .foregroundColor(.white)
                    Text("Victoria Housekeeping · 당분 \(sugarLevel)%")
                        .font(.caption2)
                        .foregroundColor(Color(red: 0.9, green: 0.3, blue: 0.45))
                }
                Spacer()
                Text(isLoading ? "생각 중..." : "피곤함")
                    .font(.caption)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Color(red: 0.18, green: 0.20, blue: 0.25))
                    .foregroundColor(.gray)
                    .cornerRadius(12)
            }
            .padding()
            .background(Color(red: 0.12, green: 0.13, blue: 0.16))
            
            // 채팅 내역
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(spacing: 12) {
                        ForEach(messages) { msg in
                            HStack(alignment: .top, spacing: 8) {
                                if msg.isUser { Spacer() }
                                if !msg.isUser {
                                    Text("🦈")
                                        .font(.system(size: 16))
                                        .padding(6)
                                        .background(Color(red: 0.18, green: 0.20, blue: 0.25))
                                        .clipShape(Circle())
                                }
                                Text(msg.text)
                                    .padding(12)
                                    .background(msg.isUser ? Color(red: 0.85, green: 0.22, blue: 0.35) : Color(red: 0.2, green: 0.22, blue: 0.26))
                                    .foregroundColor(.white)
                                    .cornerRadius(16)
                                    .frame(maxWidth: 250, alignment: msg.isUser ? .trailing : .leading)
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
            
            // 빠른 호출 바
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    quickButton("🍭 사탕 주기", "엘렌, 딸기맛 사탕 줄까?")
                    quickButton("🍱 메뉴 추천", "오늘 점심 메뉴 추천해 줘.")
                    quickButton("💤 피곤해", "나 오늘 너무 피곤해.")
                    quickButton("🦈 꼬리 만지기", "상어 꼬리 만져봐도 돼?")
                }
                .padding(.horizontal)
                .padding(.vertical, 8)
            }
            .background(Color(red: 0.10, green: 0.11, blue: 0.14))
            
            // 하단 입력창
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
    
    func quickButton(_ title: String, _ prompt: String) -> some View {
        Button(action: { sendMessage(prompt) }) {
            Text(title)
                .font(.caption)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(Color(red: 0.18, green: 0.20, blue: 0.26))
                .foregroundColor(.white)
                .cornerRadius(14)
        }
    }
    
    // 오프라인에서도 즉각 반응하는 엘렌 스마트 두뇌
    func getInstantEllenReply(_ text: String) -> String? {
        if text.contains("사탕") {
            sugarLevel = min(100, sugarLevel + 25)
            return "...어? 진짜? 딸기맛이면 받을게. ...고마워. 당 떨어져서 쓰러지기 직전이었는데 좀 살 것 같네."
        }
        if text.contains("꼬리") {
            return "하? 너 지금 제정신이야? 내 꼬리 손질하는 게 얼마나 귀찮은지 알기나 해? 손대면 가만 안 둬."
        }
        if text.contains("안녕") || text.contains("하이") || text.contains("반가") {
            return "...안녕. 또 부른 거야? 나 지금 엄청 피곤하거든. 용건만 간단히 말해."
        }
        if text.contains("메뉴") || text.contains("배고파") || text.contains("점심") || text.contains("저녁") {
            return "그런 것까지 내가 정해줘야 돼? ...뭐, 대충 돈까스나 제육볶음 먹어. 기름진 거 먹어야 오후에 안 지치지."
        }
        if text.contains("피곤") || text.contains("졸려") || text.contains("힘들") {
            return "...나만큼 피곤할까. 매일 학교 가랴 메이드 일 하랴... 어쨌든 고생했어. 오늘은 일찍 자."
        }
        if text.contains("고마워") || text.contains("감사") {
            return "...별거 아니니까 신경 쓰지 마. 진짜 고마우면 다음엔 일거리 좀 줄여주든지."
        }
        if text.contains("심심") || text.contains("놀아") {
            return "심심하면 잠이나 자. 난 지금 당장 눕고 싶어서 미치겠는데 넌 배부른 소리 하네."
        }
        if text.contains("잘 자") || text.contains("굿나잇") {
            return "...응, 잘 자. 내일 아침에 일찍 깨우기만 해 봐. 진짜 가만 안 둘 테니까."
        } 
        return nil
    }
    
    func sendMessage(_ text: String) {
        messages.append(ChatMessage(text: text, isUser: true))
        
        if let instant = getInstantEllenReply(text) {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                messages.append(ChatMessage(text: instant, isUser: false))
                voiceManager.speakEllen(instant)
            }
            return
        }
        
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
                let fallbacks = [
                    "...하아. 그건 네가 알아서 좀 해. 난 지금 당 떨어져서 생각할 힘도 없으니까.",
                    "귀찮게... 그런 사소한 것까지 나한테 물어보지 마. 알아서 잘 하잖아.",
                    "아, 머리 아파. 그냥 네 마음대로 해. 나 이제 눈 좀 붙일 거니까."
                ]
                let raw = (data != nil ? String(data: data!, encoding: .utf8) : nil) ?? ""
                let cleanReply = raw.trimmingCharacters(in: .whitespacesAndNewlines)
                
                // HTML 코드나 에러 페이지가 날아오면 자동으로 차단하고 엘렌 대사로 교체
                let isBrokenHtml = cleanReply.isEmpty || cleanReply.contains("<") || cleanReply.contains("html") || cleanReply.contains("<!DOCTYPE") || cleanReply.count > 300
                let finalReply = isBrokenHtml ? fallbacks.randomElement()! : cleanReply
                
                messages.append(ChatMessage(text: finalReply, isUser: false))
                voiceManager.speakEllen(finalReply)
            }
        }.resume()
    }
}   
