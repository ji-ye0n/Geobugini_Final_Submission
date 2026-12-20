//  SeaView.swift
//  바다 탭 (피그마 58~76) — 주간 기록으로 넓어지는 풍경
//  테마 3종(바다 · 밤 · 사막) × 4단계 · 왼쪽 '풍경 모음' · '레벨 현황' · 아래 단계 고르기
//  배경 그림: sea_ocean_1~4 · sea_night_1~4 · sea_desert_1~4 (팀이 보낸 풍경 12장)
//  물 출렁임: sea_○○_○_mask (물 자리를 색으로 자동으로 찾아 만든 마스크) + DesignSystem/SeaWave.metal

import SwiftUI

enum SeaTheme: String, CaseIterable, Identifiable {
    // 풍경 모음 순서 (피그마 74~85: 사막 · 바다 · 밤 · 겨울호수)
    case desert, ocean, night, winter
    var id: String { rawValue }

    var title: String { switch self { case .ocean: "바다"; case .night: "밤"; case .desert: "사막"; case .winter: "겨울호수" } }

    /// 단계 이름 (피그마 58~73)
    var stageNames: [String] {
        switch self {
        case .ocean:  ["가까운 파도", "멀리 보이는 섬", "섬을 비추는 등대", "하늘에 뜬 해"]
        case .night:  ["가까운 파도", "멀리 보이는 섬", "섬을 비추는 등대", "밤하늘의 초승달"]
        case .desert: ["고요한 오아시스", "오아시스의 야자수", "펼쳐진 모래언덕", "사막에 지는 해"]
        case .winter: ["고요한 호수", "눈사람", "눈 속 오두막", "눈 덮인 숲"]
        }
    }

    /// 아래 단계 버튼 (아이콘 · 이름)
    /// [지연 v9.12] 애플 기본 아이콘 → 피그마 icon/파도·섬·등대·해·달·야자수·사막·눈사람·오두막·숲 (26×26 · 에셋 sea_*)
    var stageButtons: [(icon: String, name: String)] {
        switch self {
        case .ocean:  [("sea_wave", "파도"), ("sea_island", "섬"), ("sea_lighthouse", "등대"), ("sea_sun", "해")]
        case .night:  [("sea_wave", "파도"), ("sea_island", "섬"), ("sea_lighthouse", "등대"), ("sea_moon", "달")]
        case .desert: [("sea_wave", "오아시스"), ("sea_palm", "야자수"), ("sea_dune", "사막"), ("sea_sun", "해")]
        case .winter: [("sea_wave", "호수"), ("sea_snowman", "눈사람"), ("sea_cabin", "오두막"), ("sea_forest", "숲")]
        }
    }

    /// 테마 잠금 해제 조건 (피그마 82~85 풍경 모음 가운데 문구)
    var unlockText: String? {
        switch self {
        case .ocean:  nil                                   // 기본
        case .desert: "스트레칭 누적\n20회 이상"
        case .night:  "바른 자세 누적\n5시간 이상"
        case .winter: "연속 출석\n7일 이상"
        }
    }

    func imageName(_ stage: Int) -> String { "sea_\(rawValue)_\(stage)" }

    /// 그림이 아직 없을 때 덮는 색
    var fallbackTint: Color {
        switch self {
        case .ocean:  .clear
        case .night:  Color(hex: 0x14254A, opacity: 0.45)
        case .desert: Color(hex: 0xF2B45A, opacity: 0.30)
        case .winter: Color(hex: 0xE6F0FA, opacity: 0.55)
        }
    }
}

/// 바다 탭 잠금 규칙 (피그마 58~85)
///  · 단계: 오늘 바른 자세(고개 든 시간) 30분 · 1시간 · 2시간이면 2 · 3 · 4단계가 열림 (매일 자정에 1단계로 돌아감)
///  · 테마: 바다 기본 · 사막 스트레칭 20회 · 밤 바른 자세 5시간 · 겨울호수 연속 출석 7일
///  · 관리자 모드(MY → 개발용)면 전부 열림
struct SeaProgress {
    let uprightSeconds: Int          // 지금까지 바른 자세 누적 (테마 해제용)
    let todayUprightSeconds: Int     // 오늘 바른 자세 (단계용 · 자정에 0)
    let stretchCount: Int
    let streakDays: Int
    let admin: Bool

    static let stageSeconds = [0, 30 * 60, 60 * 60, 120 * 60]
    static let stageLabels = ["", "30분", "1시간", "2시간"]

    var openStages: Int { admin ? 4 : Self.stageSeconds.lastIndex { todayUprightSeconds >= $0 }.map { $0 + 1 } ?? 1 }

    func isUnlocked(_ t: SeaTheme) -> Bool {
        if admin { return true }
        switch t {
        case .ocean:  return true
        case .desert: return stretchCount >= 20
        case .night:  return uprightSeconds >= 5 * 3600
        case .winter: return streakDays >= 7   // [지연 v10.2] streakDays = 지금까지 가장 길었던 연속 출석 (한 번 열리면 계속 열림)
        }
    }

    @MainActor static func current(_ model: AppModel) -> SeaProgress {
        let sessions = model.allSessions()
        let upright = sessions.reduce(0) { $0 + max(0, $1.durationSeconds - $1.bentSeconds) }
        let todayUpright = sessions.filter { Calendar.current.isDateInToday($0.start) }
            .reduce(0) { $0 + max(0, $1.durationSeconds - $1.bentSeconds) }
        // [지연 v10.2] 연속 출석: 지금 이어지는 수가 아니라 '지금까지 가장 길었던' 연속 출석 수
        //   전엔 오늘(또는 어제)부터 거꾸로 센 수라서, 7일 채워 겨울호수를 연 뒤 하루 빠지면 다시 잠겼음
        //   (다른 테마는 누적이라 안 줄어듦 → 겨울호수도 한 번 열리면 계속 열려 있게)
        let cal = Calendar.current
        let days = Set(sessions.map { cal.startOfDay(for: $0.start) }).sorted()
        var streak = 0, run = 0
        var prev: Date?
        for d in days {
            if let p = prev, cal.date(byAdding: .day, value: 1, to: p) == d { run += 1 } else { run = 1 }
            streak = max(streak, run)
            prev = d
        }
        return SeaProgress(uprightSeconds: upright, todayUprightSeconds: todayUpright,
                           stretchCount: model.stretchRecords.count,
                           streakDays: streak, admin: UserDefaults.standard.bool(forKey: "adminMode"))
    }
}

struct SeaView: View {
    @Environment(AppModel.self) private var model
    @AppStorage("seaTheme") private var themeRaw = SeaTheme.ocean.rawValue
    /// 관리자 모드 (MY → 개발용): 바다 · 밤 · 사막 4단계 전부 열기
    @AppStorage("adminMode") private var adminMode = false
    /// 지금 보고 있는 단계 (nil = 지금까지 열린 최고 단계)
    @State private var picked: Int?
    @State private var galleryInfo = ShotMode.galleryInfo   // [지연 v9.12] 평소엔 false · [v9.9] 제목 밑 ?로 열었는지 (안내부터 보여줌)
    @State private var dayTick = 0                   // 자정이 지나면 다시 그려서 1단계로
    @State private var showGallery = ShotMode.galleryOpen   // [지연 v9.12] 평소엔 false (캡처용으로만 바뀜)

    private var theme: SeaTheme { SeaTheme(rawValue: themeRaw) ?? .ocean }


    var body: some View {
        let _ = dayTick
        let progress = SeaProgress.current(model)
        let maxStage = progress.openStages
        let stage = min(picked ?? maxStage, maxStage)
        let unlocked = maxStage * 3                                // 그림이 없을 때 조립 풍경 단계

        ZStack(alignment: .topLeading) {
            // 제목: [v9.1] 다른 탭과 똑같은 TopBar를 그대로 씀 (뒤로 버튼·제목 위치·글자 간격까지 같게)
            // [v9.9] 탭 화면이라 뒤로 버튼 없앰
            // [지연 v9.11] 풍경 모음 · ? 버튼: 제목 줄 오른쪽 끝에 나란히 (풍경 모음은 글씨 없이 동그라미만)
            TopBar(title: "더 멀리 보이는 바다") {
                HStack(spacing: 8) {
                    quick("photo", "풍경 모음") { withAnimation(.easeInOut(duration: 0.2)) { galleryInfo = false; showGallery = true } }
                    HelpCircleButton(label: "i") { withAnimation(.easeInOut(duration: 0.2)) { galleryInfo = true; showGallery = true } }   // [지연 v9.12] ? → i
                        .accessibilityLabel("바다 안내")
                }
            }

            // 아래: 단계 이름 + 단계 고르기
            VStack(spacing: 0) {
                Spacer()
                Text("\(stage)단계 · \(theme.stageNames[stage - 1])")
                    .contentTransition(.opacity)
                    .gbFont(14, .bold, tracking: -0.04).foregroundStyle(Color(hex: 0x4B7040))
                    .padding(.horizontal, 16).frame(height: 34.4)
                    .background(.white.opacity(0.85), in: Capsule())
                    .compositingGroup()      // 그림자를 카드 모양에만 (글자에 그림자 번짐 방지)
                    .shadow(color: Color(hex: 0x142828, opacity: 0.08), radius: 4, y: 2)
                    .padding(.bottom, 14)
                HStack(spacing: 0) {
                    ForEach(0..<4, id: \.self) { i in
                        let locked = i + 1 > maxStage
                        let on = i + 1 == stage
                        Button {
                            withAnimation(.easeInOut(duration: 0.4)) { picked = i + 1 }
                        } label: {
                            VStack(spacing: 6) {
                                SeaStageIcon(name: theme.stageButtons[i].icon, locked: locked)   // 잠긴 단계는 자물쇠 · [지연 v9.12] 피그마 아이콘
                                    .foregroundStyle(on ? .white : Color(hex: 0x4C5E50))
                                    .frame(width: 58, height: 58)
                                    .background(on ? Color(hex: 0x6FC36A) : .white, in: Circle())
                                    .overlay { if on { Circle().strokeBorder(Color(hex: 0x6FC36A, opacity: 0.32), lineWidth: 5).padding(-5) } }
                                    .shadow(color: on ? .clear : Color(hex: 0x142828, opacity: 0.14), radius: 6, y: 4)
                                Text(locked ? SeaProgress.stageLabels[i] : theme.stageButtons[i].name)   // 잠긴 단계는 열리는 시간 (피그마 58)
                                    .gbFont(13, .heavy)
                                    .foregroundStyle(on ? Color(hex: 0x16191A) : Color(hex: 0x4C5E50))
                                    .shadow(color: .white.opacity(0.9), radius: 1.5, y: 1)
                                    .lineLimit(1).fixedSize()
                            }
                            .opacity(on ? 1 : 0.45)
                            .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.plain)
                        .disabled(locked)
                        .accessibilityAddTraits(on ? .isSelected : [])
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 24)
            }
            .frame(maxWidth: .infinity)

            if showGallery {
                SeaGallery(current: theme, progress: progress, stage: maxStage,
                           onPick: { t in themeRaw = t.rawValue; picked = nil },
                           onClose: { withAnimation(.easeInOut(duration: 0.2)) { showGallery = false } },
                           startWithInfo: galleryInfo)
                    .transition(.opacity)
            }
        }
        // [v9.1] 바다 그림(942×1670)을 꽉 채우면 화면보다 커져서 이 화면 크기가 같이 커지고, 그만큼 탭바가 아래로 밀렸음
        //        → 그림은 배경으로만 깔아서 화면 크기에 영향을 주지 않게 함 (보이는 모습은 같음: 가운데 기준으로 꽉 채움)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background {
            Color.clear
                .overlay {
                    SeaStageBackground(theme: theme, stage: stage, level: stage == maxStage ? unlocked : stage * 3)
                        .animation(.easeInOut(duration: 0.4), value: stage)
                        .animation(.easeInOut(duration: 0.4), value: themeRaw)
                }
                .clipped()
                .ignoresSafeArea()
        }
        .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged)) { _ in
            picked = nil; dayTick += 1                    // 앱을 켜 둔 채 자정이 지나도 바로 리셋
        }
    }

    private func quick(_ icon: String, _ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            // [v9.9] 48 → 34 (Build 7 때 모양 그대로) · [지연 v9.11] 밑 글씨는 지움 (제목 줄로 옮겨서)
            Image(systemName: icon).font(.system(size: 14, weight: .medium)).foregroundStyle(Color(hex: 0x3F5446))
                .frame(width: 34, height: 34)
                .contentShape(Circle().inset(by: -6))
                .background(.white.opacity(0.92), in: Circle())
                .compositingGroup()      // 그림자를 카드 모양에만 (글자에 그림자 번짐 방지)
                .shadow(color: Color(hex: 0x142828, opacity: 0.14), radius: 6, y: 4)
        }
        .accessibilityLabel(title)
        .buttonStyle(.plain)
    }
}

/// 테마·단계 배경: 받은 풍경 그림 한 장 + 물만 천천히 출렁임 (SeaWave.metal)
/// 그림이 없으면 예전 조립 풍경 + 테마 색으로 대신 보여 줌
private struct SeaStageBackground: View {
    let theme: SeaTheme
    let stage: Int
    let level: Int
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let name = theme.imageName(stage)
        if UIImage(named: name) != nil {
            let maskName = name + "_mask"
            if !reduceMotion, UIImage(named: maskName) != nil {
                TimelineView(.animation) { tl in
                    let t = Float(tl.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 3600))
                    Image(name).resizable().scaledToFill()
                        .visualEffect { content, proxy in
                            content.layerEffect(
                                ShaderLibrary.seaWave(.float(t), .float2(proxy.size), .image(Image(maskName))),
                                maxSampleOffset: CGSize(width: 12, height: 12))
                        }
                }
            } else {
                Image(name).resizable().scaledToFill()          // '동작 줄이기'를 켠 사용자는 움직이지 않음
            }
        } else {
            ZStack {
                BeachScene(level: level)
                theme.fallbackTint.allowsHitTesting(false)
                VStack {
                    Spacer()
                    HStack { Spacer(); TurtleView(pose: .back, width: 130).padding(.trailing, 28) }
                        .padding(.bottom, 200)
                }
            }
        }
    }
}

// MARK: - 풍경 모음 (피그마 74~85: 360×451 · 가운데 120×213 캡슐 · 양옆 86×153 · 잠긴 테마는 흐리게 + 해제 조건)

private struct SeaGallery: View {
    let current: SeaTheme
    let progress: SeaProgress
    let stage: Int
    let onPick: (SeaTheme) -> Void
    let onClose: () -> Void
    var startWithInfo = false                    // [v9.9] 바다 화면 제목 밑 ?로 열면 안내부터

    // [지연 v9.12] 안내로 열 때 큰 창(풍경 모음)으로 먼저 그렸다가 작아지는 움직임이 보였음
    //              → 처음부터 안내 상태로 그리게 init에서 정함 (예전엔 onAppear에서 바꿔서 크기 변화가 애니메이션됐음)
    init(current: SeaTheme, progress: SeaProgress, stage: Int,
         onPick: @escaping (SeaTheme) -> Void, onClose: @escaping () -> Void, startWithInfo: Bool = false) {
        self.current = current; self.progress = progress; self.stage = stage
        self.onPick = onPick; self.onClose = onClose; self.startWithInfo = startWithInfo
        _showInfo = State(initialValue: startWithInfo)
    }

    @State private var index = 0
    @State private var showInfo = false          // 사물·풍경 안내 보는 중

    var body: some View {
        let all = SeaTheme.allCases
        let t = all[index]
        let unlocked = progress.isUnlocked(t)
        ZStack {
            Color.black.opacity(0.35).ignoresSafeArea().onTapGesture(perform: onClose)
            VStack(spacing: 0) {
                // [v9.4] 왼쪽 위 '?': 누르면 사물 단계·풍경 해제 안내 (다시 누르면 닫힘)
                // [v9.9] 창 안의 ?는 없앰 (바다 화면 제목 밑으로 옮김). 안내 중엔 왼쪽 위 '<'로 풍경 모음으로 갈 수 있음
                SheetHeader(title: showInfo ? "바다 안내" : "풍경 모음",
                            onHelp: nil,                       // [지연 v9.12] 바다 안내의 '<'(풍경 모음으로)도 뺌
                            onClose: onClose,
                            helpIcon: "chevron.left")
                    .frame(height: 77)
                    .overlay {   // [지연 v9.12] 바다 안내에서 뺀 '풍경' 설명을 제목 밑에 작게
                        if !showInfo {
                            Text("한 번 열면 계속 쓸 수 있어요").gbFont(11.5, .medium).foregroundStyle(Color(hex: 0x7B857B))
                                .offset(y: 23)
                                .transition(.opacity)
                        }
                    }
                if showInfo {
                    SeaInfoPanel(theme: current, openStages: stage)
                        .frame(width: 360, height: 172)   // [지연 v9.12] 풍경 줄 빼고 동그라미로 바꿔서 350 → 172 (밑 여백 넉넉히)
                        .transition(.opacity)
                } else {
                ZStack(alignment: .top) {
                    // 양옆 작은 캡슐 (86×153 · y 55) + 가운데 큰 캡슐 (120×213 · y 25)
                    // 양옆 캡슐을 누르면 그 풍경으로 넘어감 (화살표보다 누르기 쉽게)
                    Button { index = (index + all.count - 1) % all.count } label: {
                        thumb(all[(index + all.count - 1) % all.count], big: false)
                    }
                    .buttonStyle(.plain)
                    .position(x: 24 + 43, y: 55 + 76.5)
                    Button { index = (index + 1) % all.count } label: {
                        thumb(all[(index + 1) % all.count], big: false)
                    }
                    .buttonStyle(.plain)
                    .position(x: 360 - 24 - 43, y: 55 + 76.5)
                    Button { if unlocked { onPick(t) } } label: { thumb(t, big: true) }
                        .buttonStyle(.plain)
                        .position(x: 180, y: 25 + 106.5)
                    if let cond = t.unlockText, !unlocked {                   // 가운데 해제 조건 (10 Bold #919191)
                        Text(cond).gbFont(10, .bold).foregroundStyle(Color(hex: 0x919191))
                            .multilineTextAlignment(.center)
                            .frame(width: 104, height: 45)
                            .position(x: 180, y: 142 + 22.5)
                    }
                    // 좌우 화살표
                    HStack {
                        arrow("chevron.left") { index = (index + all.count - 1) % all.count }
                        Spacer()
                        arrow("chevron.right") { index = (index + 1) % all.count }
                    }
                    .padding(.horizontal, -9)                       // 넓어진 화살표도 글자는 피그마 자리에
                    .position(x: 180, y: 132 + 9.5)
                    Text("선택한 배경").gbFont(14, .bold).foregroundStyle(Color(hex: 0x7B857B))
                        .position(x: 180, y: 280.5)
                    Text(t.title).gbFont(24, .bold, tracking: -0.01)
                        .foregroundStyle(unlocked ? Color(hex: 0x24372B) : Color(hex: 0x676767))
                        .position(x: 179.5, y: 310.5)
                }
                .frame(width: 360, height: 350)
                }
                Spacer(minLength: 0)
            }
            .frame(width: 360, height: showInfo ? 77 + 172 : 451)   // [지연 v9.12] 바다 안내일 땐 창을 내용만큼 줄임
            .background(Color(hex: 0xFAFBF7))
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            .contentShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            .onTapGesture {}                                    // 팝업 안 빈 곳을 눌러도 닫히지 않음
            .gesture(DragGesture(minimumDistance: 20).onEnded { v in   // 옆으로 밀어서 넘기기
                guard !showInfo else { return }
                if v.translation.width < -40 { index = (index + 1) % all.count }
                else if v.translation.width > 40 { index = (index + all.count - 1) % all.count }
            })
            .compositingGroup()
            .shadow(color: Color(hex: 0x172C35, opacity: 0.25), radius: 40, y: 20)
            .padding(.bottom, 52)
        }
        .onAppear { index = SeaTheme.allCases.firstIndex(of: current) ?? 0 }
        .onChange(of: index) { _, i in
            let t = SeaTheme.allCases[i]
            if progress.isUnlocked(t) { onPick(t) }       // 넘기면 바로 배경이 바뀜 (잠긴 건 안 바뀜)
        }
        .animation(.easeInOut(duration: 0.25), value: index)
    }

    private func thumb(_ t: SeaTheme, big: Bool) -> some View {
        let locked = !progress.isUnlocked(t)
        let name = t.imageName(locked ? 1 : stage)
        let w: CGFloat = big ? 120 : 86, h: CGFloat = big ? 213 : 153
        return ZStack {
            if UIImage(named: name) != nil {
                Image(name).resizable().scaledToFill()
            } else {
                LinearGradient(colors: t == .night ? [Color(hex: 0x2B3F72), Color(hex: 0x6B7FB8)]
                               : t == .desert ? [Color(hex: 0xF6B061), Color(hex: 0xF4DBA0)]
                               : t == .winter ? [Color(hex: 0xC9DDF0), Color(hex: 0xF4F8FC)]
                               : [Color(hex: 0xBFE6F2), Color(hex: 0xF6E8C8)],
                               startPoint: .top, endPoint: .bottom)
            }
        }
        .frame(width: w, height: h)
        .clipShape(RoundedRectangle(cornerRadius: big ? 60 : 43, style: .continuous))
        .opacity(locked ? 0.2 : (big ? 1 : 0.5))
        .overlay {
            if locked {
                Image(systemName: "lock.fill").font(.system(size: big ? 15 : 13)).foregroundStyle(Color(hex: 0x919191))
                    .offset(y: big ? -10 : 0)
            }
        }
    }

    private func arrow(_ icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon).font(.system(size: 15, weight: .bold)).foregroundStyle(Color(hex: 0x7B857B))
                .frame(width: 44, height: 80)
                .contentShape(Rectangle())                      // 누르는 영역을 넓게
        }
        .buttonStyle(.plain)
    }
}

/// [v9.4] 풍경 모음 '?' 안내 — 그림으로 보여 주기
///   위: 오늘의 사물 4단계 (지금 풍경의 단계별 그림 + 필요한 시간) · 매일 자정에 1단계로
private struct SeaInfoPanel: View {
    let theme: SeaTheme
    let openStages: Int          // [지연 v9.12] 오늘 열린 단계 수 (바다 화면 단계 버튼과 같게 잠금 표시)
    private let ink = Color(hex: 0x24372B), sub = Color(hex: 0x7B857B)

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // [지연 v9.12] 제목 옆 초록 글씨는 빼고, 설명을 밑 한 줄로 합침
            heading("오늘의 사물", note: nil)
            Text("오늘 측정한 총 바른 자세 시간으로 열리고, 매일 자정에 리셋돼요").gbFont(12, .medium).foregroundStyle(sub)
                .lineLimit(1).minimumScaleFactor(0.85)
                .padding(.top, 3)
            // [지연 v9.12] 단계 그림 4장 → 바다 화면 아래 단계 동그라미와 똑같이 (열린 단계는 아이콘 · 잠긴 단계는 자물쇠 + 열리는 시간)
            HStack(spacing: 0) {
                ForEach(0..<4, id: \.self) { i in
                    let locked = i + 1 > openStages
                    let on = i + 1 == openStages
                    VStack(spacing: 6) {
                        SeaStageIcon(name: theme.stageButtons[i].icon, locked: locked)   // [지연 v9.12] 피그마 아이콘
                            .foregroundStyle(on ? .white : Color(hex: 0x4C5E50))
                            .frame(width: 58, height: 58)
                            .background(on ? Color(hex: 0x6FC36A) : .white, in: Circle())
                            .overlay { if on { Circle().strokeBorder(Color(hex: 0x6FC36A, opacity: 0.32), lineWidth: 5).padding(-5) } }
                            .shadow(color: on ? .clear : Color(hex: 0x142828, opacity: 0.14), radius: 6, y: 4)
                        Text(locked ? SeaProgress.stageLabels[i] : theme.stageButtons[i].name)
                            .gbFont(13, .heavy)
                            .foregroundStyle(on ? Color(hex: 0x16191A) : Color(hex: 0x4C5E50))
                            .lineLimit(1).fixedSize()
                    }
                    .opacity(on ? 1 : 0.45)
                    .frame(maxWidth: .infinity)
                    .accessibilityElement(children: .combine)
                }
            }
            .padding(.top, 14)

            // [지연 v9.12] 밑 '풍경' 줄은 뺌 (잠긴 풍경의 여는 조건은 풍경 모음 창에서 보여 줌)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 22)
        .padding(.top, 2)
    }

    private func heading(_ title: String, note: String?) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(title).gbFont(15, .bold).foregroundStyle(ink)
            if let note { Text(note).gbFont(11.5, .bold).foregroundStyle(Color(hex: 0x3F7553)) }
        }
    }
}

/// 팝업 위쪽: 도움말(?) · 제목 · 닫기 (피그마 seaInfoDialog heading)
private struct SheetHeader: View {
    let title: String
    let onHelp: (() -> Void)?
    let onClose: () -> Void
    var helpIcon = "questionmark.circle"
    var body: some View {
        ZStack {
            Text(title).gbFont(17, .bold).foregroundStyle(Color(hex: 0x24372B)).offset(y: 1.5)
            HStack {
                if let onHelp {
                    Button(action: onHelp) {
                        Image(systemName: helpIcon).font(.system(size: helpIcon == "chevron.left" ? 18 : 21, weight: helpIcon == "chevron.left" ? .semibold : .regular))
                            .foregroundStyle(Color(hex: 0x677D63))
                            .frame(width: 24, height: 24)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(helpIcon == "chevron.left" ? "풍경 모음으로" : "바다 안내")
                }
                Spacer()
                Button(action: onClose) {
                    Text("×").font(.pretendard(23, .bold)).foregroundStyle(Color(hex: 0x677D63))
                        .frame(width: 30, height: 30).background(Color(hex: 0xEDF2E8), in: Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("닫기")
            }
            .padding(.leading, 19).padding(.trailing, 21)
        }
    }
}


/// [지연 v9.12] 바다 단계 아이콘: 열린 단계는 피그마 아이콘(26×26), 잠긴 단계는 자물쇠
struct SeaStageIcon: View {
    let name: String
    let locked: Bool
    var body: some View {
        if locked {
            Image(systemName: "lock.fill").font(.system(size: 17, weight: .medium))
        } else {
            Image(name).resizable().scaledToFit().frame(width: 26, height: 26)
        }
    }
}
