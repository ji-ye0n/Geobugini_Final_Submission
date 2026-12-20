//  Buttons.swift
//  프로토타입 v7의 버튼·선택 컨트롤을 SwiftUI 컴포넌트로 옮김
//  CSS 클래스 이름을 주석에 적어 두었으니 HTML과 비교할 때 참고

import SwiftUI

// MARK: - 큰 버튼 (.btn / .btn.ghost)
//  사용법: Button("측정 시작") { … }.buttonStyle(.gbPrimary)

struct GBButtonStyle: ButtonStyle {
    enum Kind {
        case primary    // 초록 그라데이션 (.btn)
        case ghost      // 흰 바탕
        case dark       // 검정 (측정 종료)
        case floating   // 예전 이름 호환 = primary
    }

    var kind: Kind = .primary
    var height: CGFloat = 58

    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .gbFont(17, .heavy, tracking: -0.025)
            .foregroundStyle(kind == .ghost ? GBColor.ink : .white)
            .frame(maxWidth: .infinity)
            .frame(height: height)
            .background { background }
            .contentShape(Capsule())
            .opacity(isEnabled ? 1 : 0.4)
            .scaleEffect(configuration.isPressed ? 0.975 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }

    @ViewBuilder private var background: some View {
        switch kind {
        case .primary, .floating:
            Capsule().fill(GBColor.buttonGradient)
                .overlay(alignment: .top) {      // 위쪽 얇은 빛 (inset highlight)
                    Capsule().strokeBorder(.white.opacity(0.22), lineWidth: 1).mask(
                        LinearGradient(colors: [.white, .clear], startPoint: .top, endPoint: .center))
                }
                .shadow(color: Color(hex: 0x174E2D, opacity: 0.22), radius: 9, x: 0, y: 6)
        case .ghost:
            Capsule().fill(.white).gbShadow()
        case .dark:
            Capsule().fill(GBColor.ink)
        }
    }
}

extension ButtonStyle where Self == GBButtonStyle {
    static var gbPrimary: GBButtonStyle { .init(kind: .primary) }
    static var gbGhost: GBButtonStyle { .init(kind: .ghost) }
    static var gbDark: GBButtonStyle { .init(kind: .dark, height: 48) }
    static var gbFloating: GBButtonStyle { .init(kind: .primary) }
    static func gb(_ kind: GBButtonStyle.Kind, height: CGFloat) -> GBButtonStyle { .init(kind: kind, height: height) }
}

/// 버튼 아래 작은 글자 버튼 ("이번엔 건너뛰기")
struct TextLinkButton: View {
    let title: String
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            Text(title).gbFont(12).foregroundStyle(Color(hex: 0x85937B))
                .frame(maxWidth: .infinity).padding(.vertical, 8)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - 동그란 버튼 (.top .bk) — 뒤로가기, 프로필

struct CircleButton<Content: View>: View {
    let action: () -> Void
    @ViewBuilder let content: Content

    var body: some View {
        Button(action: action) {
            content
                .frame(width: 38, height: 38)
                .background(.white.opacity(0.9), in: Circle())
        }
        .buttonStyle(.plain)
    }
}

struct BackButton: View {
    let action: () -> Void
    var body: some View {
        CircleButton(action: action) {
            Image(systemName: "chevron.left")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(Color(hex: 0x26392A))
        }
        .accessibilityLabel("뒤로")
    }
}

// MARK: - 상태 알약 (.pill.st-pill) — "AirPods Pro 연결됨", "측정 00:00"

struct StatusPill: View {
    let text: String
    var dot: Color? = nil
    var color: Color = GBColor.deep2

    var body: some View {
        HStack(spacing: 7) {
            if let dot { Circle().fill(dot).frame(width: 7, height: 7) }
            Text(text)
        }
        .gbFont(12, .bold, tracking: -0.02)
        .foregroundStyle(color)
        .padding(.vertical, 7)
        .padding(.horizontal, 13)
        .background(.white.opacity(0.85), in: Capsule())
    }
}

// MARK: - 선택지 한 개 (탭·칩에서 공통 사용)

struct GBOption<Value: Hashable>: Hashable {
    let title: String
    let value: Value
}

// MARK: - 일간/주간 탭 (.seg-tab)

struct SegmentedTabs<Value: Hashable>: View {
    let options: [GBOption<Value>]
    @Binding var selection: Value
    @Namespace private var ns

    var body: some View {
        HStack(spacing: 0) {
            ForEach(options, id: \.value) { option in
                let isOn = option.value == selection
                Button {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) { selection = option.value }
                } label: {
                    HStack(spacing: 6) {
                        ZStack {
                            Circle().strokeBorder(isOn ? GBColor.lime : Color(hex: 0xB9C0B3), lineWidth: 1.5)
                            if isOn { Circle().fill(GBColor.lime).padding(3.5) }
                        }
                        .frame(width: 14, height: 14)
                        Text(option.title).gbFont(14, isOn ? .heavy : .semibold, tracking: -0.02)
                    }
                    .foregroundStyle(isOn ? GBColor.ink : GBColor.gray)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 11)
                    .background {
                        if isOn {
                            Capsule().fill(.white)
                                .shadow(color: Color(hex: 0x141E14, opacity: 0.07), radius: 4, x: 0, y: 2)
                                .matchedGeometryEffect(id: "seg", in: ns)
                        }
                    }
                    .contentShape(Capsule())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(5)
        .background(GBColor.segTrack, in: Capsule())
    }
}

// MARK: - 칩 선택 (.chips) — 하루 목표 1시간 / 1시간 30분 / 2시간

struct ChipPicker<Value: Hashable>: View {
    let options: [GBOption<Value>]
    @Binding var selection: Value

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 7) {
                ForEach(options, id: \.value) { option in
                    let isOn = option.value == selection
                    Button { selection = option.value } label: {
                        Text(option.title)
                            .gbFont(12.5, .bold, tracking: -0.025)
                            .foregroundStyle(isOn ? .white : GBColor.gray)
                            .padding(.vertical, 9)
                            .padding(.horizontal, 15)
                            .background(isOn ? GBColor.deep : .white, in: Capsule())
                            .compositingGroup()      // 그림자를 카드 모양에만 (글자에 그림자 번짐 방지)
                            .shadow(color: isOn ? .clear : Color(hex: 0x161E14, opacity: 0.07), radius: 14, y: 10)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)       // 그림자 잘림 방지
        }
        .padding(.horizontal, -20)
    }
}

// MARK: - 선택 카드 (.opt.sit-opt) — 측정 시작 전 상황 고르기

struct OptionCard: View {
    let icon: String          // SF Symbol 이름
    let title: String
    let subtitle: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 14) {
                Image(systemName: icon)
                    .font(.system(size: 20, weight: .medium))
                    .foregroundStyle(GBColor.deep2)
                    .frame(width: 46, height: 46)
                    .background(GBColor.lemon, in: RoundedRectangle(cornerRadius: 15, style: .continuous))
                VStack(alignment: .leading, spacing: 4) {
                    Text(title).gbFont(15.5, .bold, tracking: -0.03).foregroundStyle(GBColor.ink)
                    Text(subtitle).gbFont(11.5).foregroundStyle(GBColor.gray)
                }
                Spacer(minLength: 0)
            }
            .padding(.vertical, 17)
            .padding(.horizontal, 18)
            .background(isSelected ? GBColor.selectedBg : .white,
                        in: RoundedRectangle(cornerRadius: GBRadius.option, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: GBRadius.option, style: .continuous)
                    .strokeBorder(isSelected ? GBColor.lime : .clear, lineWidth: 2)
            }
            .gbShadow()
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

// MARK: - 스위치 (.sw) — 설정 화면
//  사용법: Toggle("AirPods 음성 안내", isOn: $on).toggleStyle(.gb)

struct GBToggleStyle: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack {
            configuration.label
            Spacer()
            Capsule()
                .fill(configuration.isOn ? Color(hex: 0x2F7A55) : GBColor.switchOff)
                .frame(width: 46, height: 28)
                .overlay(alignment: configuration.isOn ? .trailing : .leading) {
                    Circle().fill(.white)
                        .frame(width: 22, height: 22)
                        .shadow(color: .black.opacity(0.2), radius: 2, y: 1)
                        .padding(3)
                }
                .onTapGesture {
                    withAnimation(.easeOut(duration: 0.18)) { configuration.isOn.toggle() }
                }
        }
    }
}

extension ToggleStyle where Self == GBToggleStyle {
    static var gb: GBToggleStyle { .init() }
}

// MARK: - 말풍선 버튼 (.hm-bubble) — 홈 캐릭터 옆 "오늘 기록 보러 갈까요? ›"

struct SpeechBubbleButton: View {
    let text: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 4) {
                Text(text).foregroundStyle(GBColor.ink)
                Text("›").foregroundStyle(GBColor.gray)
            }
            .gbFont(13.5, .bold, tracking: -0.03)
            .padding(.vertical, 11)
            .padding(.horizontal, 16)
            .background(alignment: .bottomLeading) {
                ZStack(alignment: .bottomLeading) {
                    Capsule().fill(.white)
                    RoundedRectangle(cornerRadius: 2)
                        .fill(.white)
                        .frame(width: 14, height: 14)
                        .rotationEffect(.degrees(45))
                        .offset(x: 46, y: 7)
                }
                .shadow(color: Color(hex: 0x1E4632, opacity: 0.12), radius: 10, y: 8)
            }
        }
        .buttonStyle(.plain)
    }
}
