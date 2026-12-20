//  Components.swift
//  여러 화면에서 같이 쓰는 조각들: 시간 표시, 원형 링, 상단 바, 숫자 타일, 각도 구간 막대, 하단 탭

import SwiftUI

// MARK: - 시간 표시 (프로토타입 hm / mmss 함수와 같은 규칙)

nonisolated enum Fmt {
    /// 4080초 → "1시간 08분", 1080초 → "18분", 7200초 → "2시간"
    static func hm(_ seconds: Int) -> String {
        let m = Int((Double(seconds) / 60).rounded())
        let h = m / 60, mm = m % 60
        if h > 0 { return mm > 0 ? "\(h)시간 \(String(format: "%02d", mm))분" : "\(h)시간" }
        return "\(mm)분"
    }
    /// 640초 → "10:40"
    static func mmss(_ seconds: Int) -> String {
        String(format: "%02d:%02d", max(0, seconds) / 60, max(0, seconds) % 60)
    }
    /// 7080초 → "1:58" (주간 추이 그래프 점)
    static func hColon(_ seconds: Int) -> String {
        let m = seconds / 60
        return "\(m / 60):\(String(format: "%02d", m % 60))"
    }
    /// 300 → "5분", 15 → "15초" (모드별 주의·경고 시간 안내)
    static func short(_ seconds: Int) -> String {
        seconds >= 60 ? "\(seconds / 60)분" : "\(seconds)초"
    }
    /// 300 → "5분이", 15 → "15초가" (조사까지)
    static func shortSubject(_ seconds: Int) -> String {
        short(seconds) + (seconds >= 60 ? "이" : "가")
    }
    /// 600 → "10분을", 30 → "30초를" (목적격 조사까지)
    static func shortObject(_ seconds: Int) -> String {
        short(seconds) + (seconds >= 60 ? "을" : "를")
    }
    /// 15시 → "오후 3시"
    static func hourText(_ date: Date?) -> String {
        guard let date else { return "" }
        let h = Calendar.current.component(.hour, from: date)
        return h < 12 ? "오전 \(h == 0 ? 12 : h)시" : "오후 \(h == 12 ? 12 : h - 12)시"
    }
}

// MARK: - 숫자 + 작은 단위 글자 (예: 18분, 4시간 20분)

extension Text {
    static func num(_ s: String, _ size: CGFloat = 26) -> Text {
        Text(s).font(.pretendard(size, .heavy)).tracking(-0.04 * size).foregroundStyle(GBColor.value)
    }
    static func unit(_ s: String, _ size: CGFloat = 13) -> Text {
        Text(s).font(.pretendard(size, .bold)).foregroundStyle(Color(hex: 0x75836D))
    }
    /// 4080초 → "1" 시간 "08" 분 (단위만 작게)
    static func duration(_ seconds: Int, _ size: CGFloat = 24) -> Text {
        let m = Int((Double(seconds) / 60).rounded())
        let h = m / 60, mm = m % 60
        if h > 0 {
            return num("\(h)", size) + unit("시간 ") + num(mm > 0 ? "\(mm)" : "", size) + unit(mm > 0 ? "분" : "")
        }
        return num("\(mm)", size) + unit("분")
    }
}

// MARK: - 원형 링 (.ring) — 기준 자세, 측정, 스트레칭

struct RingView<Center: View>: View {
    var progress: Double
    var color: Color
    var track: Color = GBColor.ringTrack
    var innerDisc = false                 // 측정 화면: 안쪽 흰 원
    @ViewBuilder var center: Center

    var body: some View {
        ZStack {
            if innerDisc {
                Circle().fill(.white)
                    .padding(22)
                    .shadow(color: Color(hex: 0x285A3C, opacity: 0.08), radius: 10, y: 8)
            }
            Circle().stroke(track, lineWidth: 13).padding(13)
            Circle()
                .trim(from: 0, to: max(0, min(1, progress)))
                .stroke(color, style: StrokeStyle(lineWidth: 13, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .padding(13)
                .animation(.easeInOut(duration: 0.3), value: color)
            center
        }
        .frame(width: 228, height: 228)
    }
}

// MARK: - 상단 바 (.top)

struct TopBar<Trailing: View>: View {
    var title: String
    var onBack: (() -> Void)?
    @ViewBuilder var trailing: Trailing

    var body: some View {
        HStack(spacing: 12) {
            if let onBack { BackButton(action: onBack) }
            Text(title).gbFont(24, .heavy, tracking: -0.038).foregroundStyle(GBColor.title)   // 피그마: 24 ExtraBold
                .lineLimit(1).minimumScaleFactor(0.7)
            Spacer(minLength: 0)
            trailing
        }
        .frame(height: 40)
        .padding(.horizontal, 20)
        .padding(.top, 0)          // 피그마: 제목 가운데 y 79 (상태바 59 + 20)
        .padding(.bottom, 17)      // 피그마: 아래 내용 y 116부터
    }
}

extension TopBar where Trailing == EmptyView {
    init(title: String, onBack: (() -> Void)? = nil) {
        self.init(title: title, onBack: onBack) { EmptyView() }
    }
}

// MARK: - 큰 제목·설명 (h2.t / p.d)

struct ScreenTitle: View {
    let text: String
    var alignment: TextAlignment = .leading
    var body: some View {
        Text(text)
            .gbFont(25, .heavy, tracking: -0.04)
            .lineSpacing(5)
            .multilineTextAlignment(alignment)
            .foregroundStyle(GBColor.heading)
    }
}

struct ScreenDescription: View {
    let text: String
    var alignment: TextAlignment = .leading
    var body: some View {
        Text(Self.sentenceBreaks(text))
            .gbFont(13)
            .lineSpacing(7)
            .multilineTextAlignment(alignment)
            .foregroundStyle(GBColor.body)
    }

    /// [12/3] 문장이 끝나면 줄을 바꿈 → 한 단어만 다음 줄로 넘어가는 것("…점점 / 좁게 느껴졌어요.")을 막음
    /// 예: "A했어요. B예요." → "A했어요.\nB예요."  (숫자 속 점 "8.1°"처럼 뒤에 띄어쓰기가 없으면 그대로)
    static func sentenceBreaks(_ s: String) -> String {
        s.replacingOccurrences(of: #"([.?!])[ ]+(?=\S)"#, with: "$1\n", options: .regularExpression)
    }
}

/// 작은 회색 안내문 (.note)
struct NoteText: View {
    let text: String
    var body: some View {
        Text(text).gbFont(11.5).lineSpacing(4).foregroundStyle(GBColor.mute)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.top, 12)
    }
}

// MARK: - 숫자 타일 (.card.tile)

struct StatTile: View {
    let label: String
    let value: Text
    var caption: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(label).gbFont(12, .semibold, tracking: -0.02).foregroundStyle(GBColor.gray)
            value.padding(.top, 10)
            if let caption {
                Text(caption).gbFont(11, .semibold).foregroundStyle(GBColor.sage).padding(.top, 6)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .gbCard(padding: 16)
    }
}

/// 섹션 제목 (.sec) — "각도 구간별 시간 · 기준 자세 대비"
struct SectionHeader: View {
    let title: String
    var detail: String? = nil
    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title).gbFont(19, .heavy, tracking: -0.035).foregroundStyle(GBColor.ink)
            Spacer()
            if let detail { Text(detail).gbFont(12, .semibold).foregroundStyle(GBColor.gray) }
        }
        .padding(.horizontal, 4)
        .padding(.top, 24)
        .padding(.bottom, 10)
    }
}

// MARK: - 목표 진행 막대 (.bar)

struct ProgressBar: View {
    let fraction: Double
    var height: CGFloat = 10

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(GBColor.track)
                Capsule()
                    .fill(fraction > 1
                          ? LinearGradient(colors: [Color(hex: 0xE8B13A), GBColor.amber], startPoint: .leading, endPoint: .trailing)
                          : LinearGradient(colors: [GBColor.lime, GBColor.limeDark], startPoint: .leading, endPoint: .trailing))
                    .frame(width: geo.size.width * min(1, max(0, fraction)))
            }
        }
        .frame(height: height)
    }
}

/// "▼ 어제보다 12분 줄었어요" 칩 (.chg)
struct ChangeChip: View {
    let text: String
    let isUp: Bool
    var body: some View {
        Text((isUp ? "▲ " : "▼ ") + text)
            .gbFont(12, .bold)
            .foregroundStyle(isUp ? GBColor.amberText : GBColor.ok)
            .padding(.vertical, 6)
            .padding(.horizontal, 11)
            .background(isUp ? GBColor.upBg : GBColor.downBg, in: Capsule())
    }
}

// MARK: - 각도 구간 막대 + 범례 (.seg / .lg)

struct AngleBandsView: View {
    let bands: AngleBandSeconds
    var valueText: (Int) -> String = Fmt.hm
    /// 내 상태 확인 화면은 프로토타입에서 연한 4색을 씀
    var colors: [Color] = GBColor.bands
    static let softColors: [Color] = [Color(hex: 0xCFE3B0), Color(hex: 0x9CC95A), Color(hex: 0xE8B13A), Color(hex: 0xD7452F)]

    private let labels = ["0~15°", "15~25°", "25~35°", "35° 이상"]

    var body: some View {
        VStack(spacing: 14) {
            GeometryReader { geo in
                HStack(spacing: 0) {
                    let total = max(1, bands.total)
                    ForEach(0..<4, id: \.self) { i in
                        colors[i].frame(width: geo.size.width * CGFloat(bands.values[i]) / CGFloat(total))
                    }
                }
                .clipShape(Capsule())
            }
            .frame(height: 16)
            .background(GBColor.track, in: Capsule())

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 14), GridItem(.flexible())], spacing: 9) {
                ForEach(0..<4, id: \.self) { i in
                    HStack(spacing: 8) {
                        RoundedRectangle(cornerRadius: 3).fill(colors[i]).frame(width: 10, height: 10)
                        Text(labels[i]).gbFont(12, .semibold).foregroundStyle(Color(hex: 0x68765F))
                        Spacer(minLength: 0)
                        Text(valueText(bands.values[i])).gbFont(12.5, .heavy).foregroundStyle(Color(hex: 0x26392A))
                    }
                }
            }
        }
        .gbCard()
    }
}

// MARK: - 목록 한 줄 (.hm-row) — 아이콘 + 작은 제목 + 굵은 문장

struct ListRow: View {
    let icon: String
    let iconBg: Color
    let caption: String
    let title: String
    var action: (() -> Void)? = nil

    var body: some View {
        let row = HStack(spacing: 13) {
            Image(systemName: icon)
                .font(.system(size: 18, weight: .medium))
                .foregroundStyle(GBColor.deep2)
                .frame(width: 42, height: 42)
                .background(iconBg, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            VStack(alignment: .leading, spacing: 3) {
                Text(caption).gbFont(11.5, .medium).foregroundStyle(GBColor.gray)
                Text(title).gbFont(14, .bold, tracking: -0.03).foregroundStyle(GBColor.ink)
            }
            Spacer(minLength: 0)
        }
        .padding(.vertical, 13)
        .contentShape(Rectangle())

        if let action {
            Button(action: action) { row }.buttonStyle(.plain)
        } else {
            row
        }
    }
}

/// 여러 ListRow를 담는 카드. 줄 사이에는 RowDivider()를 넣어 주세요.
struct ListCard<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View {
        VStack(spacing: 0) { content }
            .padding(.vertical, 6)
            .padding(.horizontal, 17)
            .background(.white, in: RoundedRectangle(cornerRadius: GBRadius.card, style: .continuous))
            .gbShadow()
    }
}

struct RowDivider: View {
    var body: some View { GBColor.line.frame(height: 1) }
}

// MARK: - 하단 고정 영역 (.foot)

struct Foot<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View {
        HStack(spacing: 10) { content }
            .padding(.horizontal, 20)
            .padding(.top, 14)
            .padding(.bottom, 8)
            .background(GBColor.bg)
    }
}

// MARK: - 하단 탭 (.tabs) — 홈 · 일지 · 스트레칭 · 바다 · MY

struct GBTabBar: View {
    @Binding var selection: AppModel.Tab

    // [v9.1] 새 탭바 시안 (2026-12-06 지연이 보낸 피그마 캡처를 393pt 폭으로 환산)
    //        고른 탭: 동그라미 62 #E8F2E6 · 아이콘·글자 #5F6957 / 나머지 #676767
    //        탭 가운데 간격 73 (양 끝 50) · 아이콘 가운데 = 탭바 위에서 33 · 글자 12 Bold 가운데 = 56 · 위 모서리 24 · 배경 #FEFFFB
    //        아이콘은 SF Symbols가 아니라 캡처 모양 그대로 그림 (TabIcon)
    private let items: [(AppModel.Tab, TabIcon.Kind, String)] = [
        (.home, .home, "홈"),
        (.journal, .journal, "일지"),
        (.stretch, .stretch, "스트레칭"),
        (.sea, .sea, "바다"),
        (.my, .my, "MY"),
    ]

    var body: some View {
        HStack(spacing: 0) {
            ForEach(items.indices, id: \.self) { i in
                let item = items[i]
                let isOn = selection == item.0
                let tint = isOn ? Color(hex: 0x5F6957) : Color(hex: 0x676767)
                Button { selection = item.0 } label: {
                    VStack(spacing: 5) {
                        TabIcon(kind: item.1, color: tint)
                            .frame(width: 21.7, height: 21.7)
                        Text(item.2).gbFont(12, .bold, tracking: -0.02)
                            .foregroundStyle(tint)
                            .frame(height: 15)
                    }
                    .padding(.top, 9.6)
                    .frame(width: 62, height: 62, alignment: .top)
                    .background {
                        if isOn { Circle().fill(Color(hex: 0xE8F2E6)) }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.top, 12.7)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(item.2)
                .accessibilityAddTraits(isOn ? .isSelected : [])
            }
        }
        .padding(.horizontal, 13.5)
        .padding(.bottom, 2)
        .background {
            UnevenRoundedRectangle(topLeadingRadius: 24, topTrailingRadius: 24).fill(Color(hex: 0xFEFFFB))
                .shadow(color: Color(hex: 0x182016, opacity: 0.06), radius: 14, y: -6)
                .ignoresSafeArea(edges: .bottom)
        }
    }
}

/// 탭바 아이콘 5개 (피그마 캡처 모양을 36×36 칸 좌표로 옮겨 그림 · 화면에서는 21.7pt)
struct TabIcon: View {
    enum Kind { case home, journal, stretch, sea, my }
    let kind: Kind
    let color: Color

    var body: some View {
        Canvas { ctx, size in
            ctx.scaleBy(x: size.width / 36, y: size.height / 36)
            let line = { (w: CGFloat) in StrokeStyle(lineWidth: w, lineCap: .round, lineJoin: .round) }
            switch kind {
            case .home:      // 꽉 찬 집 + 아래 가운데 문
                ctx.fill(Self.roundedPolygon(
                    [CGPoint(x: 18, y: 5.5), CGPoint(x: 31, y: 16), CGPoint(x: 31, y: 33.5),
                     CGPoint(x: 21.5, y: 33.5), CGPoint(x: 21.5, y: 24.5), CGPoint(x: 14.5, y: 24.5),
                     CGPoint(x: 14.5, y: 33.5), CGPoint(x: 5, y: 33.5), CGPoint(x: 5, y: 16)],
                    radii: [3, 2, 3, 0, 1.8, 1.8, 0, 3, 2]), with: .color(color))
            case .journal:   // 둥근 네모 + 가운데 줄 두 개
                ctx.stroke(Path(roundedRect: CGRect(x: 7.5, y: 4.5, width: 21.5, height: 27.5), cornerRadius: 3.5),
                           with: .color(color), style: line(2.6))
                var bars = Path()
                bars.move(to: CGPoint(x: 13.5, y: 13.5)); bars.addLine(to: CGPoint(x: 23, y: 13.5))
                bars.move(to: CGPoint(x: 13.5, y: 19)); bars.addLine(to: CGPoint(x: 23, y: 19))
                ctx.stroke(bars, with: .color(color), style: line(2.3))
            case .stretch:   // 동그라미 머리 + 팔 벌린 사람
                ctx.stroke(Path(ellipseIn: CGRect(x: 18.5 - 3.2, y: 6 - 3.2, width: 6.4, height: 6.4)),
                           with: .color(color), style: line(2.4))
                var figure = Path()
                figure.move(to: CGPoint(x: 5.5, y: 13))
                figure.addQuadCurve(to: CGPoint(x: 31, y: 13), control: CGPoint(x: 18.25, y: 16.5))
                figure.move(to: CGPoint(x: 18.5, y: 15.5)); figure.addLine(to: CGPoint(x: 18.5, y: 25))
                figure.move(to: CGPoint(x: 12.5, y: 33.5)); figure.addLine(to: CGPoint(x: 18.5, y: 25))
                figure.addLine(to: CGPoint(x: 24.5, y: 33.5))
                ctx.stroke(figure, with: .color(color), style: line(2.6))
            case .sea:       // 물결 세 줄
                var waves = Path()
                for yc in [12.0, 18.5, 25.5] as [CGFloat] {
                    for i in 0...50 {
                        let x = 6 + 25.5 * CGFloat(i) / 50
                        let y = yc - 1.2 * cos(2 * .pi * (x - 10) / 11.5)
                        if i == 0 { waves.move(to: CGPoint(x: x, y: y)) } else { waves.addLine(to: CGPoint(x: x, y: y)) }
                    }
                }
                ctx.stroke(waves, with: .color(color), style: line(2.3))
            case .my:        // 동그라미 머리 + 몸 (위는 둥근 어깨, 아래는 납작) [v9.1 다시 그림]
                ctx.stroke(Path(ellipseIn: CGRect(x: 18.5 - 6.9, y: 12.4 - 6.9, width: 13.8, height: 13.8)),
                           with: .color(color), style: line(2.2))
                var torso = Path()
                for i in 0...120 {
                    let t = 2 * CGFloat.pi * CGFloat(i) / 120
                    let c = cos(t), s = sin(t)
                    let n: CGFloat = s < 0 ? 2.1 : 3.0            // s < 0 = 위쪽
                    let sx: CGFloat = c < 0 ? -1 : 1, sy: CGFloat = s < 0 ? -1 : 1
                    let x: CGFloat = 18.75 + 11.1 * sx * pow(abs(c), 2 / n)
                    let y: CGFloat = 28.3 + 5.05 * sy * pow(abs(s), 2 / n)
                    if i == 0 { torso.move(to: CGPoint(x: x, y: y)) } else { torso.addLine(to: CGPoint(x: x, y: y)) }
                }
                torso.closeSubpath()
                ctx.stroke(torso, with: .color(color), style: line(2.3))
            }
        }
        .accessibilityHidden(true)
    }

    /// 꼭짓점마다 둥글기를 따로 주는 다각형
    static func roundedPolygon(_ pts: [CGPoint], radii: [CGFloat]) -> Path {
        var p = Path()
        let n = pts.count
        p.move(to: CGPoint(x: (pts[n - 1].x + pts[0].x) / 2, y: (pts[n - 1].y + pts[0].y) / 2))
        for i in 0..<n {
            p.addArc(tangent1End: pts[i], tangent2End: pts[(i + 1) % n], radius: radii[i])
        }
        p.closeSubpath()
        return p
    }
}

// MARK: - 상황별 아이콘·문구 (화면 표시용)

extension UsageContext {
    var shortTitle: String {
        switch self {
        case .study:   return "공부"
        case .phone:   return "스마트폰"
        case .laptop:  return "노트북"
        case .unknown: return "기타"
        }
    }
    /// "스마트폰 볼 때 가장 깊이 숙여요"
    var whenText: String {
        switch self {
        case .study:   return "공부할 때"
        case .phone:   return "스마트폰 볼 때"
        case .laptop:  return "노트북 쓸 때"
        case .unknown: return "기타 상황에서"
        }
    }
    var subtitle: String {
        switch self {
        case .study:   return "책·노트를 보며 숙이는 자세"
        case .phone:   return "영상·SNS·메신저"
        case .laptop:  return "과제·작업"
        case .unknown: return "나중에 바꿀 수 있어요"
        }
    }
    var icon: String {
        switch self {
        case .study:   return "book"
        case .phone:   return "iphone"
        case .laptop:  return "laptopcomputer"
        case .unknown: return "ellipsis"
        }
    }
    var iconBg: Color {
        switch self {
        case .study:   return GBColor.lemon
        case .phone:   return GBColor.peach
        case .laptop:  return GBColor.mint
        case .unknown: return GBColor.metricBg
        }
    }
}


// [v9.6] 시각을 24시간 "14:47"로 (아이폰이 12시간제면 오전·오후 없이 02:47로 나와서 헷갈림)
extension Date {
    var hhmm24: String {
        let c = Calendar.current.dateComponents([.hour, .minute], from: self)
        return String(format: "%02d:%02d", c.hour ?? 0, c.minute ?? 0)
    }
}


/// [v9.9] 작은 ? 버튼 (홈 '오늘 누적 기록' 밑 · 바다 제목 밑)
struct HelpCircleButton: View {
    var label = "?"              // [지연 v9.12] 바다 안내는 "i"
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            // [v9.9] 바다 탭 '풍경 모음' 버튼과 같은 크기·모양 (흰 동그라미 34 · 그림자)
            Text(label).gbFont(15, .heavy).foregroundStyle(Color(hex: 0x3F5446))
                .frame(width: 34, height: 34)
                .contentShape(Circle().inset(by: -6))
                .background(.white.opacity(0.92), in: Circle())
                .compositingGroup()
                .shadow(color: Color(hex: 0x142828, opacity: 0.14), radius: 6, y: 4)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - [지연 v9.15] 전시 모드 표시 (팀원 확인용 작은 글자 · 피그마에는 없음)

struct ExhibitionBadge: View {
    var body: some View {
        Text("전시").gbFont(9.5, .bold).foregroundStyle(Color(hex: 0x9A6A10))
            .padding(.horizontal, 7).frame(height: 17)
            .background(Color(hex: 0xFFF3D6), in: Capsule())
            .accessibilityLabel("전시 모드")
    }
}
