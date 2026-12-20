//
//  HomeGuideView.swift
//  [v9.9] 홈 안내 창 (3쪽 · 옆으로 넘기거나 '다음')
//   1쪽 기준 각도 · 2쪽 숙임 시간과 10분 경고 · 3쪽 목 빠짐 소리(삑 / 삐빅)
//  앱을 처음 깔고 홈에 오면 한 번 뜨고, 그 뒤엔 홈 왼쪽 위 ? 버튼으로 다시 볼 수 있음
//  (탭바까지 덮으려고 MainView에서 띄움 · 열고 닫기는 AppModel.showHomeGuide)
//

import SwiftUI

struct HomeGuideView: View {
    @Environment(AppModel.self) private var model
    /// false = 처음 보여줄 때: X 없음 · 바깥 눌러도 안 닫힘 → 3쪽 끝까지 보고 '알겠어요'로만 닫힘
    /// true  = 홈 ? 버튼으로 볼 때: 오른쪽 위 X · 바깥 눌러도 닫힘
    var closable = true
    let onClose: () -> Void
    @State private var page = ShotMode.guidePage   // [지연 v9.12] 평소엔 0 (캡처용으로만 바뀜)
    private let footnotes = ["뒤로 젖힐 때도 같은 기준이에요",
                             "1분 넘게 고개를 들면 0분부터 다시 세요",   // [지연 v9.12] 30초 → 1분
                             "경고음 음량은 MY › 알림에서 바꿀 수 있어요"]

    private let ink = Color(hex: 0x1F3B2A)
    private let sub = Color(hex: 0x6E7A68)
    private let mid = Color(hex: 0x435D3D)
    private let box = Color(hex: 0xEEF3E8)
    private let green = Color(hex: 0x34815C)

    var body: some View {
        ZStack {
            Color.black.opacity(0.35).ignoresSafeArea().onTapGesture { if closable { onClose() } }
            VStack(spacing: 0) {
                TabView(selection: $page) {
                    anglePage.tag(0)
                    timePage.tag(1)
                    neckPage.tag(2)
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                .frame(height: 280)   // [v9.10] 창 전체를 줄임 (350 → 280 · 밑 한 줄은 아래 고정 칸으로 뺌)

                // [v9.10] 쪽마다 밑 한 줄 (작은 회색 · 가운데) — 세 쪽 모두 같은 자리에 오게 넘기는 칸 밖에 고정
                Text(footnotes[page])
                    .gbFont(10.5, .medium).foregroundStyle(sub)
                    .lineLimit(1).minimumScaleFactor(0.85)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.horizontal, 22)
                    .frame(height: 16)
                    .animation(nil, value: page)

                HStack(spacing: 6) {
                    ForEach(0..<3, id: \.self) { i in
                        Capsule().fill(i == page ? green : Color(hex: 0xCFD8C6))
                            .frame(width: i == page ? 16 : 6, height: 6)
                    }
                }
                .animation(.easeInOut(duration: 0.2), value: page)
                .padding(.top, 12)   // [v9.10] 점 3개를 조금 아래로 (버튼 쪽에 붙게)

                Button {
                    if page < 2 { withAnimation { page += 1 } } else { onClose() }
                } label: {
                    Text(page < 2 ? "다음" : "알겠어요").gbFont(15, .bold).foregroundStyle(.white)
                        .frame(maxWidth: .infinity).frame(height: 48)
                        .background(green, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
                .buttonStyle(.plain)
                .padding(.horizontal, 22)
                .padding(.top, 14)
                .padding(.bottom, 16)
            }
            .frame(width: 320)                         // [v9.10] 330 → 320
            .background(Color(hex: 0xFAFBF7), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay(alignment: .topTrailing) {
                if closable {
                    Button(action: onClose) {
                        Image(systemName: "xmark").font(.system(size: 13, weight: .bold))
                            .foregroundStyle(Color(hex: 0x6E7A68))
                            .frame(width: 30, height: 30)
                            .background(Color(hex: 0xEEF3E8), in: Circle())
                    }
                    .buttonStyle(.plain)
                    .padding(.top, 14).padding(.trailing, 14)
                    .accessibilityLabel("닫기")
                }
            }
        }
        .transition(.opacity)
    }

    // MARK: 1쪽 · 기준 각도

    private var anglePage: some View {
        pageLayout(title: "고개를 얼마나 숙였는지 봐요", subtitle: "바른 자세에서 숙인 각도로 색이 바뀌어요") {   // [지연 v9.10] 가운데 배치 → 위 정렬 (세 쪽 같은 규칙)
            VStack(spacing: 8) {   // [v9.10] 밑 한 줄을 색 칸에 더 붙게
                HStack(spacing: 6) {
                    // [v9.9] 그림이 칸을 뚫고 나갈 것 같아서 줄임 (62·56 → 46·42)
                    stageCard("turtle_upright", .relaxed, "편안", "0~15°", height: 46)
                    stageCard("turtle_neutral", .slight, "조금 숙임", "15~25°", height: 46)
                    stageCard("turtle_neck_short", .bent, "숙임", "25~35°", height: 42)
                    stageCard("turtle_neck_long", .much, "많이 숙임", "35° 이상", height: 42)
                }
                // [v9.10] 거북이 빼고 작은 회색 부가 설명으로 (색 칸에 조금 더 붙게 위로)
            }
            .padding(.bottom, 10)   // [지연 v9.11] 색 칸을 조금 위로 (길이는 그대로)
            .frame(maxHeight: .infinity, alignment: .bottom)   // [지연 v9.10] 색 칸은 원래 길이로 · 아래 선(2·3쪽과 같은 선)에 붙임
        }
    }

    private func stageCard(_ image: String, _ stage: AngleStage, _ name: String, _ range: String, height: CGFloat) -> some View {
        VStack(spacing: 0) {
            Image(image).resizable().scaledToFit().frame(height: height)
                .padding(.horizontal, 6)
                .frame(height: 62, alignment: .bottom)   // [v9.10] 칸을 살짝 키움 (52 → 62)
            // [v9.9] 글자가 칸 아래로 빠질 것 같아서 위로 올림 (간격 줄이고 아래 여백 늘림)
            Capsule().fill(stage.color).frame(height: 6).padding(.horizontal, 8).padding(.top, 16)   // [지연 v9.10] 선·글자를 조금 아래로 (8 → 16)
            Text(name).gbFont(11.5, .bold).foregroundStyle(ink).lineLimit(1).minimumScaleFactor(0.8).padding(.top, 7)
            Text(range).gbFont(10.5, .medium).foregroundStyle(sub).lineLimit(1).minimumScaleFactor(0.8).padding(.top, 2)
        }
        .padding(.top, 6).padding(.bottom, 26)   // [지연 v9.10] 칸을 살짝 길게 + 거북이는 위로 (10·22 → 6·26 · 칸 높이는 그대로)
        .frame(maxWidth: .infinity)   // [지연 v9.10] 늘리지 않음 (너무 길어서)
        .background(stage.color.opacity(0.2), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    // MARK: 2쪽 · 숙임 시간 · 10분 경고

    private var timePage: some View {
        let warn = Fmt.short(model.sensor.mode.warningSeconds)
        return pageLayout(title: "25° 넘게 숙이면 시간이 쌓여요", subtitle: "\(warn)이 차면 에어팟에서 소리가 나요") {
            VStack(spacing: 10) {
                HStack(alignment: .bottom, spacing: 8) {
                    Image("turtle_neck_short").resizable().scaledToFit().frame(height: 56)
                    VStack(alignment: .leading, spacing: 6) {
                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                Capsule().fill(Color(hex: 0xE3E8DC))
                                Capsule().fill(AngleStage.bent.color).frame(width: geo.size.width * 0.72)
                            }
                        }
                        .frame(height: 10)
                        HStack {
                            Text("0분").gbFont(11, .medium).foregroundStyle(sub)
                            Spacer()
                            Text(warn).gbFont(11, .bold).foregroundStyle(AngleStage.much.color)
                        }
                    }
                    .padding(.bottom, 8)
                    Image(systemName: "speaker.wave.2.fill")
                        .font(.system(size: 14, weight: .bold)).foregroundStyle(.white)
                        .frame(width: 32, height: 32)
                        .background(AngleStage.much.color, in: Circle())
                        .padding(.bottom, 10)
                }
                .padding(.top, 30)
                .overlay(alignment: .topTrailing) { bubble("거북이니!", AngleStage.much.color).offset(x: -10) }

                weightBlock

                // [v9.10] 거북이·연두 바탕 빼고 작은 부가 설명 한 줄로 (연두 네모에 조금 더 붙게 위로)
            }
        }
    }

    /// [v9.9] 각도 가중치: 많이 숙일수록 목 부담이 커서 시간이 빨리 참 (Hansraj 2014 목 하중 비율 · [v9.10] 젖힘도 같음)
    private var weightBlock: some View {
        let cfg = PostureConfig.standard
        let total = Double(model.sensor.mode.warningSeconds)
        let rows: [(String, Double, Color)] = [("25°", 25, AngleStage.bent.color), ("45°", 45, AngleStage.much.color), ("60°↑", 60, Color(hex: 0xC8402A))]
        return VStack(alignment: .center, spacing: 10) {   // [v9.10] 칸 세 개를 조금 내림 (8 → 10) · [지연 v9.10] 제목·칸 가운데 정렬
            // [v9.10] 제목 한 문장으로 ('많이 숙일수록…' · '젖힐 때도 같아요' 합침) · 네모 안에서 조금 아래로
            Text("자세가 안 좋을수록 더 빨리 알림이 울려요").gbFont(12.5, .bold).foregroundStyle(mid)
                .lineLimit(1).minimumScaleFactor(0.8)
                .frame(maxWidth: .infinity, alignment: .center)
                .padding(.top, 4)
            // [지연 v9.10] 칸 폭을 똑같이 나누면 글자 길이 차이로 오른쪽에 쏠려 보여서 → 세 개를 한 묶음으로 가운데
            HStack(spacing: 14) {
                ForEach(rows, id: \.0) { label, deg, color in
                    let minutes = Int((total / cfg.loadWeight(at: deg) / 60).rounded())
                    // [v9.9] 글자가 칸 밖으로 안 나가게: 양옆 여백 고정 · 좁으면 글자만 줄어듦
                    HStack(spacing: 4) {
                        Text(label).gbFont(10.5, .bold).foregroundStyle(.white)
                            .lineLimit(1).fixedSize()
                            .padding(.horizontal, 5).frame(height: 19)
                            .background(color, in: Capsule())
                        Text(deg == 25 ? "\(minutes)분" : "약 \(minutes)분").gbFont(11, .bold).foregroundStyle(ink)
                            .lineLimit(1).minimumScaleFactor(0.7)
                    }
                    .frame(height: 30)
                    // [v9.10] 칸마다 있던 작은 네모는 뺌
                }
            }
            .frame(maxWidth: .infinity, alignment: .center)
        }
        .padding(12)
        .frame(maxWidth: .infinity, maxHeight: .infinity)   // [지연 v9.10] 1·3쪽과 아래 선 맞춤 (남으면 늘어남 · 내용은 가운데)
        .background(box, in: RoundedRectangle(cornerRadius: 16, style: .continuous))   // [v9.10] 제목+칸을 감싸는 연두 네모 다시
    }

    // MARK: 3쪽 · 목 빠짐 소리

    private var neckPage: some View {
        pageLayout(title: "목만 쭉 빼도 알려 줘요", subtitle: "고개는 그대로인데 목만 나가도 소리가 나요") {   // [지연 v9.10] 가운데 배치 → 위 정렬 (세 쪽 같은 규칙)
            VStack(alignment: .leading, spacing: 8) {   // [v9.10] 밑 한 줄을 카드에 더 붙게
                HStack(spacing: 10) {
                    // [v9.9] 말풍선을 머리 위에 맞춤: 목 뺀 거북이는 머리가 왼쪽이라 왼쪽으로 · 둘 다 머리와 간격 띄움
                    neckCard("turtle_forward_neck", sound: "삑", color: AngleStage.bent.color,
                             caption: "목이 앞으로 나가면", detail: "높게 한 번", bubbleX: -26)
                    neckCard("turtle_upright", sound: "삐빅", color: green,
                             caption: "제자리로 돌아오면", detail: "낮게 두 번", bubbleX: 0)
                }
            }
        }
    }

    private func neckCard(_ image: String, sound: String, color: Color, caption: String, detail: String, bubbleX: CGFloat) -> some View {
        VStack(spacing: 0) {
            bubble(sound, color).offset(x: bubbleX)
            Image(image).resizable().scaledToFit().frame(height: 60).padding(.top, 12)   // [v9.10] 창이 작아져서 72 → 60
            Text(caption).gbFont(12.5, .bold).foregroundStyle(mid).lineLimit(1).minimumScaleFactor(0.8)
                .padding(.horizontal, 8).padding(.top, 12)
            Text(detail).gbFont(11, .medium).foregroundStyle(sub).padding(.top, 4)
        }
        .padding(.vertical, 14)
        .frame(maxWidth: .infinity, maxHeight: .infinity)   // [지연 v9.10] 아래 한 줄까지 카드를 늘림 · 내용은 가운데
        .background(box, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    // MARK: 공통

    /// centered: 제목 밑 남는 공간 가운데에 내용을 둠 (1·3쪽 — 내용이 위로 몰려 보여서)
    private func pageLayout<C: View>(title: String, subtitle: String, centered: Bool = false, @ViewBuilder _ content: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(title).gbFont(19, .heavy, tracking: -0.02).foregroundStyle(ink)
                .lineLimit(1).minimumScaleFactor(0.8)
                .padding(.trailing, closable ? 30 : 0)   // X 버튼과 안 겹치게
            Text(subtitle).gbFont(12.5, .medium).foregroundStyle(sub).padding(.top, 6)
            if centered {
                // [v9.10] 밑 한 줄(고정 자리)과 너무 떨어지지 않게: 위쪽 빈 곳만 늘고, 아래는 8pt만 띄움
                Spacer(minLength: 10)
                content()
                    .padding(.bottom, 8)
            } else {
                // [지연 v9.10] 세 쪽 모두 같은 규칙: 위는 20 띄우고, 마지막 네모가 아래로 늘어나서 밑 한 줄 위 10까지 채움
                //              → 네모+밑 한 줄을 한 묶음으로 보고, 부제목~네모 간격 = 밑 한 줄~점 간격, 세 쪽 네모 위·아래 선이 같음
                content().padding(.top, 20)
                    .frame(maxHeight: .infinity, alignment: .top)
                    .padding(.bottom, 10)
            }
        }
        .padding(.horizontal, 22)
        .padding(.top, 22)
    }

    /// 말풍선 (흰 바탕 · 색 테두리 · 아래 꼬리)
    private func bubble(_ text: String, _ color: Color) -> some View {
        Text(text).gbFont(16, .heavy).foregroundStyle(color)
            .padding(.horizontal, 14).frame(height: 34)
            .background(.white, in: Capsule())
            .overlay(Capsule().strokeBorder(color, lineWidth: 2))
            .overlay(alignment: .bottom) {
                // [v9.9] 꼬리가 말풍선 흰 부분으로 파고들던 것 → 테두리 바로 아래에서 시작
                Triangle().fill(color).frame(width: 12, height: 8).offset(y: 8)
            }
    }
}

private struct Triangle: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.minX, y: r.minY))
        p.addLine(to: CGPoint(x: r.maxX, y: r.minY))
        p.addLine(to: CGPoint(x: r.midX, y: r.maxY))
        p.closeSubpath()
        return p
    }
}
