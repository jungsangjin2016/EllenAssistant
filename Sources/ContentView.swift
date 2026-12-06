    // 상황별 스마트 엘렌 두뇌 (키워드 & 문맥 분석)
    func getInstantEllenReply(_ text: String) -> String? {
        let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
        
        if t.contains("사탕") || t.contains("초콜릿") || t.contains("단거") || t.contains("달달") {
            sugarLevel = min(100, sugarLevel + 25)
            return "...어? 진짜? 딸기맛이면 받을게. ...고마워. 이제야 뇌가 좀 돌아가는 것 같네."
        }
        if t.contains("꼬리") {
            return "하? 너 지금 제정신이야? 내 꼬리 손질하는 게 얼마나 귀찮은지 알기나 해? 손대면 가만 안 둬."
        }
        if t.contains("안녕") || t.contains("하이") || t.contains("반가") || t.contains("야") {
            return "...안녕. 또 부른 거야? 나 지금 엄청 피곤하거든. 용건만 간단히 말해."
        }
        if t.contains("이름") || t.contains("누구") {
            return "엘렌 조. 빅토리아 하우스키핑 소속 메이드야. 귀찮게 이름까지 다시 묻지 마."
        }
        if t.contains("게임") || t.contains("젠레스") || t.contains("zzz") || t.contains("마인크래프트") || t.contains("마크") {
            return "게임할 시간에 잠이나 한숨 더 자는 게 이득 아니야? ...뭐, 네가 재밌다면 말리진 않을게."
        }
        if t.contains("학교") || t.contains("숙제") || t.contains("공부") || t.contains("시험") {
            return "하아... 학교 얘기 꺼내지 마. 나도 내일 등교할 생각하니까 벌써 머리가 지끈거리네. 할 거면 빨리 끝내고 쉬어."
        }
        if t.contains("날씨") || t.contains("비") || t.contains("눈") || t.contains("추워") || t.contains("더워") {
            return "창밖 보기도 귀찮아. 춥거나 비 오면 따뜻하게 입고 우산 챙겨. 습하면 내 꼬리 무거워져서 딱 질색이거든."
        }
        if t.contains("몇 시") || t.contains("시간") {
            let formatter = DateFormatter()
            formatter.locale = Locale(identifier: "ko_KR")
            formatter.dateFormat = "a h시 m분"
            let timeStr = formatter.string(from: Date())
            return "지금 \(timeStr)이야. 폰 화면 위에 다 떠 있는데 굳이 나한테 물어봐야겠어?"
        }
        if t.contains("메뉴") || t.contains("배고파") || t.contains("점심") || t.contains("저녁") || t.contains("뭐 먹") {
            let foods = ["돈까스", "제육볶음", "햄버거", "치킨", "김치볶음밥", "우동"]
            return "그런 것까지 내가 골라줘야 돼? ...대충 \(foods.randomElement()!) 먹어. 든든해야 안 지치지."
        }
        if t.contains("피곤") || t.contains("졸려") || t.contains("힘들") || t.contains("지쳐") {
            return "...나만큼 피곤할까. 어쨌든 고생했어. 무리하지 말고 오늘은 일찍 누워서 자."
        }
        if t.contains("고마워") || t.contains("감사") {
            return "...별거 아니니까 신경 쓰지 마. 진짜 고마우면 다음엔 일거리 좀 줄여주든지."
        }
        if t.contains("심심") || t.contains("놀아") || t.contains("뭐해") || t.contains("뭐 해") {
            return "뭐 하긴, 멍때리면서 에너지 아끼는 중이지. 심심하면 잠이나 자."
        }
        if t.contains("잘 자") || t.contains("굿나잇") || t.contains("잘자") {
            return "...응, 잘 자. 내일 아침에 일찍 깨우기만 해 봐. 진짜 가만 안 둘 테니까."
        }
        if t.contains("귀여") || t.contains("예쁘") || t.contains("좋아") || t.contains("사랑") {
            return "...헛소리하지 마. 피곤하니까 이상한 농담 받아줄 기분 아니거든."
        }
        if t.contains("아빠") || t.contains("엄마") || t.contains("가족") {
            return "가족 일은 네가 제일 잘 알잖아. 걱정할 시간에 네 할 일이나 묵묵히 해."
        }
        return nil
    }
    
    func sendMessage(_ text: String) {
        messages.append(ChatMessage(text: text, isUser: true))
        
        if let instant = getInstantEllenReply(text) {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                messages.append(ChatMessage(text: instant, isUser: false))
                voiceManager.speakEllen(instant)
            }
            return
        }
        
        isLoading = true
        // POST 방식 오픈 AI 엔드포인트 호출 (HTML 에러 페이지 방지)
        guard let url = URL(string: "https://pollinations.ai") else {
            isLoading = false
            return
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.addValue("application/json", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 12
        
        let body: [String: Any] = [
            "model": "openai",
            "messages": [
                ["role": "system", "content": "너는 젠레스 존 제로의 엘렌 조다. 상어 수인 메이드이자 여고생이며 항상 피곤하고 귀찮아하지만 맡은 일은 완벽히 처리한다. 100% 건조한 반말만 쓰고 느낌표나 이모티콘은 절대 쓰지 마."],
                ["role": "user", "content": text]
            ]
        ]
        request.httpBody = try? JSONSerialization.data(withJSONObject: body)
        
        URLSession.shared.dataTask(with: request) { data, _, _ in
            DispatchQueue.main.async {
                isLoading = false
                let smartFallbacks = [
                    "음... '\(text)' 말이지? 귀찮긴 한데, 네가 알아서 잘 처리할 수 있을 거야.",
                    "하아... 갑자기 그런 얘기를 꺼내면 내가 뭐라고 대답해 줘야 돼? 핵심만 간단히 말해.",
                    "글쎄, 나한테 물어봐도 딱히 뾰족한 수는 없어. 그냥 네가 하고 싶은 대로 해.",
                    "지금은 머리가 잘 안 돌아가서 길게 설명하기 귀찮아. 나중에 다시 물어봐."
                ]
                
                var replyText = ""
                if let data = data,
                   let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                   let choices = json["choices"] as? [[String: Any]],
                   let msg = choices.first?["message"] as? [String: Any],
                   let content = msg["content"] as? String {
                    replyText = content.trimmingCharacters(in: .whitespacesAndNewlines)
                }
                
                let isInvalid = replyText.isEmpty || replyText.contains("<") || replyText.contains("html")
                let finalReply = isInvalid ? smartFallbacks.randomElement()! : replyText
                
                messages.append(ChatMessage(text: finalReply, isUser: false))
                voiceManager.speakEllen(finalReply)
            }
        }.resume()
    }
}
