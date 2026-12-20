//  JournalWeekView.swift
//  관찰 일지 · 주간 (피그마 56 관찰일지2) — 스크롤 없이 한 화면
//  함께 기록한 시간(○주차, 지난주 대비) → 주별 변화(최근 4주 숙임 비율) → 7일의 기록(하루 숙임 비율)
//  (피그마의 '주간 비교 참고'는 탭 바 아래로 가려지는 줄이라 한 화면에 맞추며 뺌)
//  주차는 첫 기록한 날부터 7일씩 셈

import SwiftUI

struct JournalWeekView: View {
    @Environment(AppModel.self) private var model
    /// 7일의 기록 카드 폭 (393pt 폰 353 · 13 mini 335) [v9.1]
    @State private var dayCardWidth: CGFloat = 353
    private let cal = Calendar.current

    var body: some View {
        let all = model.allSessions()
        let first = all.map(\.start).min().map { cal.startOfDay(for: $0) }
        let today = cal.startOfDay(for: .now)
        let weekNo = first.map { (cal.dateComponents([.day], from: $0, to: today).day ?? 0) / 7 + 1 } ?? 1
        let weeks = (1...weekNo).map { ratio(ofWeek: $0, first: first, sessions: all) }
        let thisWeek = weeks.last ?? nil
        let lastWeek = weeks.count >= 2 ? weeks[weeks.count - 2] : nil

        VStack(alignment: .leading, spacing: 0) {
            hero(weekNo: weekNo, change: thisWeek.flatMap { t in lastWeek.map { t - $0 } },
                 until: first.flatMap { cal.date(byAdding: .day, value: weekNo * 7 - 1, to: $0) })

            title("주별 변화").padding(.top, 16)
            let recent = weeks.indices.suffix(4).map { (number: $0 + 1, ratio: weeks[$0]) }
            VStack(spacing: 16) {
                if recent.allSatisfy({ $0.ratio == nil }) {
                    Text("측정 기록 없음").gbFont(12).foregroundStyle(Color(hex: 0x839276))
                        .frame(maxWidth: .infinity)
                } else {
                    ForEach(recent, id: \.number) { item in weekRow(label: "\(item.number)주", ratio: item.ratio) }
                }
            }
            .padding(.horizontal, 20).padding(.vertical, 20)
            .frame(maxWidth: .infinity, minHeight: 136, alignment: .top)
            .background(.white, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
            .compositingGroup()      // 그림자를 카드 모양에만 (글자에 그림자 번짐 방지)
            .shadow(color: Color(hex: 0x182016, opacity: 0.06), radius: 6.5, y: 8)
            .padding(.top, 9)

            HStack(alignment: .center) {
                title("7일의 기록")
                Spacer()
                Text("하루 숙임 비율").gbFont(12, .bold).foregroundStyle(Color(hex: 0x8B9089))
            }
            .padding(.top, 16)
            sevenDays(weekNo: weekNo, first: first ?? today, sessions: all)
                .padding(.top, 9)

        }
    }

    private func title(_ t: String) -> some View {
        Text(t).gbFont(19, .heavy, tracking: -0.03).foregroundStyle(Color(hex: 0x16191A))
    }

    // MARK: 함께 기록한 시간 (피그마 section.weekly-focus: 높이 158 · 모서리 20)

    private func hero(weekNo: Int, change: Double?, until: Date?) -> some View {
        ZStack(alignment: .topLeading) {
            TurtleView(pose: .hello, width: 147, flipped: true)
                .frame(width: 147, height: 147)
                .opacity(0.5)
                .offset(x: 212, y: 16)
                .frame(maxWidth: .infinity, alignment: .leading)

            VStack(alignment: .leading, spacing: 0) {
                Text("함께 기록한 시간").gbFont(10, .medium).foregroundStyle(Color(hex: 0x829272))
                    .frame(height: 16)
                    .padding(.top, 20)
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text("\(weekNo)").font(.pretendard(50, .heavy)).tracking(-1).foregroundStyle(Color(hex: 0x39613C))
                    Text("주차").font(.pretendard(24, .heavy)).tracking(-0.5).foregroundStyle(Color(hex: 0x849278))
                    if let c = change, abs(c) >= 0.5 {
                        HStack(spacing: 3) {
                            Image(systemName: c < 0 ? "arrowtriangle.down.fill" : "arrowtriangle.up.fill")
                                .font(.system(size: 13))
                            Text("\(Int(abs(c).rounded()))%p").font(.pretendard(18, .heavy)).tracking(-0.5)
                        }
                        .foregroundStyle(c < 0 ? Color(hex: 0x0090F6) : Color(hex: 0xE8744A))
                        .padding(.leading, 12)
                    }
                }
                .frame(height: 42)
                .padding(.top, 22)
                Spacer(minLength: 0)
                if let until {
                    Text("\(until.formatted(.dateTime.year().month(.twoDigits).day(.twoDigits))) 까지")
                        .gbFont(10, .medium, tracking: -0.015).foregroundStyle(Color(hex: 0x73876A))
                        .padding(.leading, 5)
                        .padding(.bottom, 12)
                }
            }
            .padding(.horizontal, 20)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 158)
        .background(LinearGradient(colors: [Color(hex: 0xE8F0DB), Color(hex: 0xF4F7EB)],
                                   startPoint: .topLeading, endPoint: .bottomTrailing))
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .compositingGroup()      // 그림자를 카드 모양에만 (글자에 그림자 번짐 방지)
        .shadow(color: Color(hex: 0x182016, opacity: 0.06), radius: 6.5, y: 8)
    }

    /// 주별 변화 한 줄 (피그마: 라벨 10 · 막대 12 · 값 12 Bold)
    private func weekRow(label: String, ratio: Double?) -> some View {
        HStack(spacing: 0) {
            Text(label).gbFont(10).foregroundStyle(Color(hex: 0x839276)).frame(width: 43, alignment: .leading)
            GeometryReader { g in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color(hex: 0xE7E9E2))
                    if let r = ratio {
                        Capsule().fill(Self.color(r)).frame(width: g.size.width * min(1, r / 100))
                    }
                }
            }
            .frame(height: 12)
            Text(ratio.map { "\(Int($0.rounded()))%" } ?? "—").gbFont(12, .bold).foregroundStyle(Color(hex: 0x487348))
                .frame(width: 52, alignment: .trailing)
        }
        .frame(height: 12)
    }

    /// 숙임 비율 색 (피그마: 25% 미만 초록 · 그 이상 노랑 · 60% 이상 주황)
    static func color(_ r: Double) -> Color {
        r < 25 ? Color(hex: 0x44B57F) : (r < 60 ? Color(hex: 0xF7D24E) : Color(hex: 0xF0A13B))
    }

    // MARK: 7일의 기록 (피그마 div#weeklyCharacters: 높이 158 · 막대 18×46 · 간격 33)

    private func sevenDays(weekNo: Int, first: Date, sessions: [MeasurementSession]) -> some View {
        let start = cal.date(byAdding: .day, value: (weekNo - 1) * 7, to: first)!
        // [v9.1] 간격 33 고정이면 13 mini(카드 335pt)에서 양 끝 거북이(40pt)가 잘림 → 카드 폭에 맞춰 줄임 (393pt 폰은 피그마 33 그대로)
        // [v9.1] 꽉 껴 보여서 살짝 줄임: 거북이 40 → 34 · 양옆 여백 14씩 · 위 여백 12 → 16
        let gap = max(16, min(33, (dayCardWidth - 28 - 34) / 6 - 18))
        return HStack(spacing: gap) {
            ForEach(0..<7, id: \.self) { i in
                let day = cal.date(byAdding: .day, value: i, to: start)!
                let r = dayRatio(day, sessions: sessions)
                VStack(spacing: 0) {
                    TurtleView(pose: r == nil ? .rest : (r! < 25 ? .up : .stretchBow), width: 34)
                        .frame(width: 34, height: 34)
                        .opacity(r == nil ? 0.3 : 1)
                    ZStack(alignment: .bottom) {
                        Capsule().fill(Color(hex: 0xE7E9E2))
                        if let r {
                            UnevenRoundedRectangle(topLeadingRadius: 2, bottomLeadingRadius: 9,
                                                   bottomTrailingRadius: 9, topTrailingRadius: 2)
                                .fill(Self.color(r))
                                .frame(height: max(4, 46 * min(1, r / 100)))
                        }
                    }
                    .frame(width: 18, height: 46)
                    .clipShape(Capsule())
                    .padding(.top, 7)
                    Text(r.map { "\(Int($0.rounded()))%" } ?? "—").gbFont(10, .heavy, tracking: -0.025)
                        .foregroundStyle(Color(hex: 0x5B754C))
                        .fixedSize()
                        .frame(height: 15)
                        .padding(.top, 13)
                    Text("\(i + 1)일차").gbFont(9, .bold).foregroundStyle(Color(hex: 0x8D9C7E))
                        .fixedSize()
                        .frame(height: 11)
                        .padding(.top, 3)
                }
                .frame(width: 18)
            }
        }
        .padding(.top, 16)
        .frame(maxWidth: .infinity, minHeight: 158, alignment: .top)
        .background {
            GeometryReader { g in
                Color.clear
                    .onAppear { dayCardWidth = g.size.width }
                    .onChange(of: g.size.width) { _, w in dayCardWidth = w }
            }
        }
        .background(.white, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
        .compositingGroup()      // 그림자를 카드 모양에만 (글자에 그림자 번짐 방지)
        .shadow(color: Color(hex: 0x182016, opacity: 0.06), radius: 6.5, y: 8)
    }

    // MARK: 계산

    private func ratio(ofWeek n: Int, first: Date?, sessions: [MeasurementSession]) -> Double? {
        guard let first else { return nil }
        let a = cal.date(byAdding: .day, value: (n - 1) * 7, to: first)!
        let b = cal.date(byAdding: .day, value: 7, to: a)!
        let list = sessions.filter { $0.start >= a && $0.start < b }
        let measured = list.reduce(0) { $0 + $1.durationSeconds }
        guard measured > 0 else { return nil }
        return Double(list.reduce(0) { $0 + $1.bentSeconds }) / Double(measured) * 100
    }

    private func dayRatio(_ day: Date, sessions: [MeasurementSession]) -> Double? {
        let list = sessions.filter { cal.isDate($0.start, inSameDayAs: day) }
        let measured = list.reduce(0) { $0 + $1.durationSeconds }
        guard measured > 0 else { return nil }
        return Double(list.reduce(0) { $0 + $1.bentSeconds }) / Double(measured) * 100
    }
}
