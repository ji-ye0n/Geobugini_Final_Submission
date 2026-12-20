//  Theme.swift
//  거북이니 디자인 토큰 — 프로토타입 v15(해변 세계관) 기준
//  실제 브라우저에서 계산된 스타일 값을 그대로 옮김

import SwiftUI
import UIKit

// MARK: - 색

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        self.init(.sRGB,
                  red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255,
                  opacity: opacity)
    }
}

enum GBColor {
    // 바탕
    static let bg        = Color(hex: 0xF2F3EE)   // 화면 배경
    static let card      = Color.white
    static let sheet     = Color(hex: 0xEDF3E5)   // 온보딩 아래 시트
    static let artBg     = Color(hex: 0xF5E9DC)   // 온보딩 그림 영역
    static let tint      = Color(hex: 0xEDF3E4)   // 연한 초록 카드 (요약, 작은 칸)
    static let tintBlue  = Color(hex: 0xE5EFEC)

    // 글자
    static let ink       = Color(hex: 0x16191A)   // 본문 진한 글자
    static let title     = Color(hex: 0x284830)   // 화면 제목
    static let heading   = Color(hex: 0x173626)   // 큰 문장 제목
    static let body      = Color(hex: 0x65745D)   // 설명 글
    static let gray      = Color(hex: 0x8B9089)   // 보조 글자
    static let mute      = Color(hex: 0x9AA592)   // 흐린 글자
    static let sage      = Color(hex: 0x7B8C71)   // 탭·작은 라벨
    static let deep2     = Color(hex: 0x2E714E)   // 포인트 초록 글자·아이콘
    static let deep      = Color(hex: 0x16191A)   // 선택된 칩·탭 원
    static let value     = Color(hex: 0x365B3D)   // 큰 숫자 초록

    // 기능 색
    static let green     = Color(hex: 0x347B55)   // 메인 버튼 가운데 색
    static let lime      = Color(hex: 0x6FC36A)   // 선택 테두리·고개 든 시간
    static let limeDark  = Color(hex: 0x34815C)
    static let ok        = Color(hex: 0x4E9A3F)
    static let amber     = Color(hex: 0xD79B1E)
    static let red       = Color(hex: 0xD7452F)
    static let orange    = Color(hex: 0xF4A443)   // 숙인 시간

    // 선·바탕
    static let line      = Color(hex: 0xE6EAE2)
    static let track     = Color(hex: 0xEDEFE8)
    static let segTrack  = Color(hex: 0xE6EAE2)
    static let switchOff = Color(hex: 0xD8DCD3)
    static let selectedBg = Color(hex: 0xE9F2DE)
    static let selectedBorder = Color(hex: 0x8FB77F)

    // 예전 화면 호환용 (2단계에서 정리)
    static let lemon     = Color(hex: 0xDDF1CF)
    static let mint      = Color(hex: 0xCFEAF4)
    static let peach     = Color(hex: 0xFDE1D3)
    static let metricBg  = Color(hex: 0xF4F6F0)
    static let heroText  = Color(hex: 0x6F8563)
    static let bendRing  = Color(hex: 0xD79B1E)
    static let amberText = Color(hex: 0xB5621F)
    static let upBg      = Color(hex: 0xFBEAD9)
    static let downBg    = Color(hex: 0xEAF3DC)
    static let tagGoldBg = Color(hex: 0xFFF3D6)
    static let tagGold   = Color(hex: 0x9A6A10)
    static let ringTrack = Color(hex: 0xE2E5DC)

    /// 각도 구간 4색: 0–15° / 15–25° / 25–35° / 35° 이상 (초록 → 연두 → 주황 → 빨강)
    static let bands: [Color] = [Color(hex: 0x6FC36A), Color(hex: 0xC9CF3A),
                                 Color(hex: 0xF4A443), Color(hex: 0xEE6E57)]

    /// 메인 버튼 (위 → 아래 그라데이션)
    static let buttonGradient = LinearGradient(
        stops: [.init(color: Color(hex: 0x438966), location: 0),
                .init(color: Color(hex: 0x347B55), location: 0.48),
                .init(color: Color(hex: 0x2D6B49), location: 1)],
        startPoint: .top, endPoint: .bottom)

    static let heroGradient = LinearGradient(colors: [Color(hex: 0xE3EFCF), Color(hex: 0xD6E8BC), Color(hex: 0xC9DFA9)],
                                             startPoint: .top, endPoint: .bottom)
    static let limeGradient = buttonGradient
}

/// 숙임 비율(%) → 색과 한 단어 (낮을수록 초록)
enum GBTone {
    static func of(_ percent: Double) -> (color: Color, word: String) {
        switch percent {
        case ..<20: return (Color(hex: 0x6FC36A), "편안")
        case ..<35: return (Color(hex: 0xC9CF3A), "조금 숙임")
        case ..<50: return (Color(hex: 0xF4A443), "숙임 많음")
        default:    return (Color(hex: 0xEE6E57), "많이 숙임")
        }
    }
}

/// 피그마 '측정 · 내 상태 확인' 3단계 기준 (각도·숙임 비율 공통): 25 미만 편안 · 25~60 조금 숙임 · 60 이상 숙임 많음
enum GBZone: Int, CaseIterable {
    case good, some, much

    static func of(_ value: Double) -> GBZone { value < 25 ? .good : (value < 60 ? .some : .much) }

    var color: Color {
        switch self {
        case .good: return Color(hex: 0x3FAF6E)
        case .some: return Color(hex: 0xC3CE3A)
        case .much: return Color(hex: 0xF0A13A)
        }
    }
    /// 요약 카드 그라데이션 바탕
    var light: Color {
        switch self {
        case .good: return Color(hex: 0xCDEAC2)
        case .some: return Color(hex: 0xE9EDB3)
        case .much: return Color(hex: 0xF8D6AA)
        }
    }
    var word: String {
        switch self {
        case .good: return "편안"
        case .some: return "조금 숙임"
        case .much: return "숙임 많음"
        }
    }
    var pose: TurtlePose {
        switch self {
        case .good: return .up
        case .some: return .neckShort
        case .much: return .neckLong
        }
    }
    var summaryMessage: String {
        switch self {
        case .good: return "고개를 잘 들고 있었어요."
        case .some: return "중간중간 숙인 시간이 있었어요."
        case .much: return "숙인 시간이 길었어요. 잠깐 풀어 줄까요?"   // 피그마 48
        }
    }
    var bandLabel: String {
        switch self {
        case .good: return "0~25°"
        case .some: return "25~60°"
        case .much: return "60° 이상"
        }
    }
}

/// 상황별 색: (진한 색, 글자 색, 연한 바탕)
extension UsageContext {
    var palette: (main: Color, text: Color, light: Color) {
        switch self {
        case .phone:   return (Color(hex: 0xF2BE1A), Color(hex: 0xD79E00), Color(hex: 0xFCEBA8))
        case .study:   return (Color(hex: 0x6FC36A), Color(hex: 0x3F9A3B), Color(hex: 0xDDF1CF))
        case .laptop:  return (Color(hex: 0x5AAED6), Color(hex: 0x2E86B3), Color(hex: 0xCFEAF4))
        case .unknown: return (Color(hex: 0xF28B6B), Color(hex: 0xD9664A), Color(hex: 0xFDE1D3))
        }
    }
}

enum GBRadius {
    static let card: CGFloat = 28
    static let option: CGFloat = 22
    static let tile: CGFloat = 17
}

// MARK: - 글꼴 (Pretendard, 없으면 시스템 글꼴로 대체)

extension Font {
    static func pretendard(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
        let name: String = switch weight {
        case .medium:          "Pretendard-Medium"
        case .semibold:        "Pretendard-SemiBold"
        case .bold:            "Pretendard-Bold"
        case .heavy, .black:   "Pretendard-ExtraBold"
        default:               "Pretendard-Regular"
        }
        if UIFont(name: name, size: size) != nil {
            return .custom(name, size: size)
        }
        return .system(size: size, weight: weight)
    }
}

extension View {
    /// CSS의 letter-spacing(em)을 그대로 쓰기 위한 도우미. 예: .gbFont(17, .heavy, tracking: -0.025)
    func gbFont(_ size: CGFloat, _ weight: Font.Weight = .regular, tracking em: CGFloat = 0) -> some View {
        self.font(.pretendard(size, weight)).tracking(size * em)
    }

    /// 카드 그림자: 0 8px 26px rgba(24,32,22,.06)
    func gbShadow() -> some View {
        self.shadow(color: Color(hex: 0x182016, opacity: 0.06), radius: 13, x: 0, y: 8)
    }

    /// 흰 카드 (둥근 모서리 28)
    func gbCard(padding: CGFloat = 18) -> some View {
        self.padding(padding)
            .background(GBColor.card, in: RoundedRectangle(cornerRadius: GBRadius.card, style: .continuous))
            .gbShadow()
    }
}


// MARK: - 지금 고개 각도 4단계 (피그마 홈 · 잠금화면 카드: 편안 · 조금 숙임 · 숙임 · 많이 숙임)
//  경계 15° · 25° · 35° (기록의 각도별 시간 칸과 같음). 숙임 시간을 세는 기준은 그대로 25°
//  조금 숙임과 숙임은 같은 거북이 그림

enum AngleStage: Int, CaseIterable {
    case relaxed, slight, bent, much

    static func of(_ angle: Double) -> AngleStage {
        angle < 15 ? .relaxed : (angle < 25 ? .slight : (angle < 35 ? .bent : .much))
    }

    var word: String {
        switch self {
        case .relaxed: return "편안"
        case .slight:  return "조금 숙임"
        case .bent:    return "숙임"
        case .much:    return "많이 숙임"
        }
    }

    /// 칩 · 게이지 색
    var color: Color {
        switch self {
        case .relaxed: return Color(hex: 0x44B57F)
        case .slight:  return Color(hex: 0xF7D24E)
        case .bent:    return Color(hex: 0xF2A345)
        case .much:    return Color(hex: 0xF95C35)
        }
    }

    /// 큰 숫자 색 (피그마 홈: 편안은 진초록, 조금 숙임은 칩보다 살짝 진한 노랑)
    var numberColor: Color {
        switch self {
        case .relaxed: return Color(hex: 0x2E7050)
        case .slight:  return Color(hex: 0xE9C43D)
        default:       return color
        }
    }

    var pose: TurtlePose {
        switch self {
        case .relaxed:       return .up
        case .slight, .bent: return .neckShort     // 2·3단계는 같은 거북이
        case .much:          return .neckLong
        }
    }
}
