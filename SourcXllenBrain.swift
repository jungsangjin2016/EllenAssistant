import Foundation

struct EllenBrain {
    static func getReply(for text: String, sugar: inout Int) -> String? {
        let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
        
        if t.contains("사탕") || t.contains("초콜릿") || t.contains("단거") {
            sugar = min(100, sugar + 25)
            return "...어? 진짜? 딸기맛이면 받을게. ...고마워. 이제야 뇌가 좀 돌아가는 것 같네."
        }
        if t.contains("꼬리") {
            return "하? 너 지금 제정신이야? 내 꼬리 손질하는 게 얼마나 귀찮은지 알기나 해? 손대면 가만 안 둬."
        }
        if t.contains("안녕") || t.contains("하이") || t.contains("반가") {
            return "...안녕. 또 부른 거야? 나 지금 엄청 피곤하거든. 용건만 간단히 말해."
        }
        if t.contains("몇 시") || t.contains("시간") {
            let f = DateFormatter()
            f.locale = Locale(identifier: "ko_KR")
            f.dateFormat = "a h시 m분"
            return "지금 \(f.string(from: Date()))이야. 폰 화면 위에 다 떠 있는데 굳이 나한테 물어봐야겠어?"
        }
        if t.contains("게임") || t.contains("젠레스") || t.contains("마크") {
            return "게임할 시간에 잠이나 한숨 더 자는 게 이득 아니야? ...뭐, 네가 재밌다면 말리진 않을게."
        }
        if t.contains("학교") || t.contains("숙제") || t.contains("공부") {
            return "하아... 학교 얘기 꺼내지 마. 할 거면 빨리 끝내고 쉬어."
        }
        if t.contains("메뉴") || t.contains("배고파") || t.contains("점심") || t.contains("저녁") {
            return "그런 것까지 내가 골라줘야 돼? ...대충 돈까스나 제육볶음 먹어. 든든해야 안 지치지."
        }
        if t.contains("피곤") || t.contains("졸려") || t.contains("힘들") {
            return "...나만큼 피곤할까. 어쨌든 고생했어. 무리하지 말고 오늘은 일찍 자."
        }
        if t.contains("고마워") || t.contains("감사") {
            return "...별거 아니니까 신경 쓰지 마. 진짜 고마우면 다음엔 일거리 좀 줄여주든지."
        }
        if t.contains("잘 자") || t.contains("잘자") {
            return "...응, 잘 자. 내일 아침에 일찍 깨우기만 해 봐. 진짜 가만 안 둘 테니까."
        }
        return nil
    }
    
    static func fallback(_ text: String) -> String {
        let list = [
            "음... '\(text)' 말이지? 귀찮긴 한데 네가 알아서 잘 처리할 수 있을 거야.",
            "하아... 갑자기 그런 얘기를 꺼내면 내가 뭐라고 대답해 줘야 돼? 핵심만 말해.",
            "글쎄, 나한테 물어봐도 딱히 뾰족한 수는 없어. 그냥 네가 하고 싶은 대로 해.",
            "지금은 머리가 잘 안 돌아가서 길게 설명하기 귀찮아. 나중에 다시 물어봐."
        ]
        return list.randomElement()!
    }
}
