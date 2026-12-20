//  ShellRecordView.swift
//  관찰 일지 · 등껍질 기록
//  육각형 한 칸 = 하루, 세로 줄 = 한 주 (홀수 주는 반 칸 아래로 → 등껍질 무늬)
//  색: 하루 '고개 든 시간'(측정 − 숙임)이 길수록 진한 초록, 기록 없는 날은 모래색
//  칸을 누르면 아래에 그날 측정 기록이 펼쳐짐 (서버 기록 번호도 함께)

import SwiftUI

struct ShellRecordView: View {
    @Environment(AppModel.self) private var model
    @State private var selected: Date?
    @State private var monthOffset = 0              // 0 = 이번 달, -1 = 지난달 …

    private let cal = Calendar.current

    /// 무늬 진하기 5단계 (피그마 57 범례: 옅은 무늬 → 진한 무늬)
    static let levels: [Color] = [Color(hex: 0xEFE5DC), Color(hex: 0xDCEBD2), Color(hex: 0xA9D398),
                                  Color(hex: 0x6DAE6E), Color(hex: 0x2F6E4E)]
    static let emptyColor = Color(hex: 0xECEADF)    // 기록 없는 날 · 아직 안 온 날
    static let todayStroke = Color(hex: 0x2E5E3E)   // 오늘: 진초록 테두리
    // 고개 든 시간이 가장 긴 날: 숫자 대신 거북이니 얼굴

    var body: some View {
        let month = cal.date(byAdding: .month, value: monthOffset, to: cal.dateInterval(of: .month, for: .now)!.start)!
        let days = cal.range(of: .day, in: .month, for: month)!.map { cal.date(byAdding: .day, value: $0 - 1, to: month)! }
        let summaries = Dictionary(uniqueKeysWithValues: days.map { ($0, model.daily($0)) })
        let recorded = days.filter { (summaries[$0]?.sessionCount ?? 0) > 0 }
        let upTotal = recorded.reduce(0) { $0 + upright(summaries[$1]) }
        let best = recorded.max { upright(summaries[$0]) < upright(summaries[$1]) }
        // [v9.9] 처음 기록한 달까지만 뒤로 갈 수 있음 (기록이 하나도 없으면 이번 달만)
        let thisMonth = cal.dateInterval(of: .month, for: .now)!.start
        let firstMonth = model.allSessions().map(\.start).min().map { cal.dateInterval(of: .month, for: $0)!.start } ?? thisMonth
        let minOffset = min(0, cal.dateComponents([.month], from: thisMonth, to: firstMonth).month ?? 0)
        let current = selected.flatMap { d in days.first { cal.isDate($0, inSameDayAs: d) } }
            ?? days.first { cal.isDateInToday($0) } ?? recorded.last

        VStack(alignment: .leading, spacing: 0) {
            // 요약 (피그마 57 새 디자인: 탭 바로 아래 · 높이 64 · 모서리 20)
            HStack(spacing: 0) {
                stat("고개 든 시간", Fmt.hm(upTotal))
                stat("채운 무늬", "\(recorded.count)칸")
                stat("연속 기록", "\(longestStreak(recorded))일")
            }
            .frame(height: 64)
            .background(.white, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .compositingGroup()      // 그림자를 카드 모양에만 (글자에 그림자 번짐 방지)
            .shadow(color: Color(hex: 0x182016, opacity: 0.06), radius: 6.5, y: 8)   // [지연 v9.10] 혼자 진해서 하루·주 탭 카드 그림자와 똑같이
            .padding(.top, 4)

            // 달 이동 + 육각형 등껍질 (피그마 section.shell-grid: 267 높이)
            VStack(spacing: 0) {
                HStack(spacing: 0) {
                    Button { withAnimation { monthOffset -= 1; selected = nil } } label: {
                        Image(systemName: "chevron.left").font(.system(size: 15, weight: .semibold)).frame(width: 24, height: 28)
                    }
                    .disabled(monthOffset <= minOffset)
                    .opacity(monthOffset <= minOffset ? 0.3 : 1)
                    Text(verbatim: "\(cal.component(.year, from: month))년 \(cal.component(.month, from: month))월")   // 피그마: '2026년 11월'
                        .gbFont(14, .bold).foregroundStyle(Color(hex: 0x505A50))
                        .frame(width: 99)
                    Button { withAnimation { monthOffset += 1; selected = nil } } label: {
                        Image(systemName: "chevron.right").font(.system(size: 15, weight: .semibold)).frame(width: 24, height: 28)
                    }
                    .disabled(monthOffset >= 0)
                    .opacity(monthOffset >= 0 ? 0.3 : 1)
                }
                .buttonStyle(.plain)
                .foregroundStyle(Color(hex: 0x505A50))
                .padding(.top, 3)

                ShellGrid(days: days, summaries: summaries, best: best, selected: current) { d in
                    withAnimation(.easeInOut(duration: 0.2)) { selected = d }
                }
                .padding(.top, 12)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 347.8, alignment: .top)
            .padding(.top, 28)

            legend
            Text("고개를 든 날마다 등껍질 무늬가 한 칸씩 진해져요").gbFont(13).foregroundStyle(Color(hex: 0x8B9089))
                .padding(.top, 10)

            // 그날의 기록 (스크롤하면 아래로 이어짐 · 피그마 358:9040)
            if let d = current { dayDetail(d, summary: summaries[d]).padding(.top, 28) }
        }
    }

    // MARK: 범례 (피그마 div.shell-legend)

    private var legend: some View {
        HStack(spacing: 0) {
            Text("옅은 무늬").gbFont(11).foregroundStyle(Color(hex: 0x8B9089)).frame(width: 49, alignment: .leading)
            HStack(spacing: 3.6) {
                ForEach(0..<5, id: \.self) { i in
                    Hexagon().fill(Self.levels[i]).frame(width: 15.4, height: 13.3)
                }
            }
            Text("진한 무늬").gbFont(11).foregroundStyle(Color(hex: 0x8B9089)).padding(.leading, 7.6)
            Spacer(minLength: 4)
            Hexagon().stroke(Self.todayStroke, lineWidth: 1).frame(width: 14, height: 12)
            Text("오늘").gbFont(11).foregroundStyle(Color(hex: 0x8B9089)).padding(.leading, 5)
            Image("face_neutral").resizable().scaledToFit().frame(width: 20, height: 15)   // 피그마 내보낸 화면 기준 얼굴 폭 약 20pt
                .frame(width: 29, height: 20).padding(.leading, 4)
            Text("최고").gbFont(11).foregroundStyle(Color(hex: 0x8B9089))
        }
        .frame(height: 20)
        .padding(.top, 10)
    }

    // MARK: 누른 날 상세 (피그마: 날짜 24 ExtraBold · 측정 카드 높이 92)

    private func dayDetail(_ d: Date, summary: DailySummary?) -> some View {
        let list = model.sessions(on: d)
        return VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .center, spacing: 0) {
                HStack(alignment: .lastTextBaseline, spacing: 6) {
                    Text(d.formatted(.dateTime.month().day().locale(Locale(identifier: "ko_KR"))))
                        .gbFont(24, .heavy).foregroundStyle(Color(hex: 0x296949))
                    Text(d.formatted(.dateTime.weekday(.narrow).locale(Locale(identifier: "ko_KR"))))
                        .gbFont(12, .semibold).foregroundStyle(Color(hex: 0x8B9089))
                }
                .padding(.leading, 4)
                Spacer()
            }
            .frame(height: 30)
            if list.isEmpty {
                Text("이날은 측정 기록이 없어요.").gbFont(12).foregroundStyle(Color(hex: 0x8B9089))
                    .padding(.top, 10)
            }
            VStack(spacing: 12) {
                ForEach(list) { s in
                    VStack(alignment: .leading, spacing: 0) {
                        Text("\(time(s.start)) ~ \(time(s.end))").gbFont(15, .bold).foregroundStyle(Color(hex: 0x16191A))
                            .padding(.leading, 16).padding(.top, 12)
                        // 피그마 div.session: 칸 가운데 x 66.5 · 176.5 · 286.5 (폭 110), 라벨 y 40 · 값 y 58
                        HStack(spacing: 0) {
                            mini("측정", sec(s.durationSeconds))
                            mini("숙임", sec(s.bentSeconds))
                            mini("공백", sec(gapSeconds(s)))
                        }
                        .padding(.horizontal, 11.5)
                        .padding(.top, 10)
                        Spacer(minLength: 0)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .frame(height: 92)
                    .background(.white, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .compositingGroup()      // 그림자를 카드 모양에만 (글자에 그림자 번짐 방지)
                    .shadow(color: Color(hex: 0x182016, opacity: 0.06), radius: 6.5, y: 8)   // [지연 v9.10] 혼자 진해서 하루·주 탭 카드 그림자와 똑같이
                }
            }
            .padding(.top, 16)                                // 피그마: 날짜 아래 16
        }
    }

    // MARK: 계산

    private func upright(_ s: DailySummary?) -> Int {
        guard let s else { return 0 }
        return max(0, s.measuredSeconds - s.bentSeconds)
    }

    private func longestStreak(_ recorded: [Date]) -> Int {
        var best = 0, cur = 0
        var prev: Date?
        for d in recorded {
            if let p = prev, cal.dateComponents([.day], from: p, to: d).day == 1 { cur += 1 } else { cur = 1 }
            best = max(best, cur); prev = d
        }
        return best
    }

    private func sec(_ s: Int) -> String {
        let h = s / 3600, m = s % 3600 / 60, r = s % 60
        if h > 0 { return "\(h)시간 \(m)분" }
        return r == 0 ? "\(m)분" : String(format: "%d분 %02d초", m, r)
    }

    /// [v9.6] 공백 = 측정 시작~끝 − 실제로 잰 시간
    /// 서버(Firebase)는 시각을 초 단위로 잘라서 저장해서 (14:47:10.9 → 14:47:10) 앱도 똑같이 초를 잘라서 뺌
    /// 예전엔 (끝 − 시작)을 통째로 잘라서 서버보다 1초 적게 나올 때가 있었음 (지원 확인: 14:47 · 15:00 기록)
    private func gapSeconds(_ s: MeasurementSession) -> Int {
        let total = Int(s.end.timeIntervalSince1970.rounded(.down)) - Int(s.start.timeIntervalSince1970.rounded(.down))
        return max(0, total - s.durationSeconds)
    }

    private func time(_ d: Date) -> String {
        d.hhmm24   // [v9.6] 오후 2시가 02:47로 보이던 것 → 24시간 14:47
    }

    private func stat(_ label: String, _ value: String) -> some View {
        VStack(spacing: 6) {
            Text(label).gbFont(11, .bold).foregroundStyle(Color(hex: 0x839276))
            Text(value).gbFont(16, .heavy).foregroundStyle(Color(hex: 0x284830)).lineLimit(1).minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity)
    }

    private func mini(_ label: String, _ value: String) -> some View {
        VStack(spacing: 5) {
            Text(label).gbFont(11, .semibold).foregroundStyle(Color(hex: 0x8B9089))
            Text(value).gbFont(13, .bold).foregroundStyle(Color(hex: 0x16191A))
        }
        .frame(width: 110)
    }
}

// MARK: - 등껍질 (피그마 57 hex-grid: 한 달 31칸을 등껍질 모양으로)
//  줄마다 칸 수 2 · 5 · 6 · 5 · 6 · 5 · 2 (칸 42×47.6 · 가로 간격 44.8 · 세로 간격 39.2 · 줄마다 반 칸씩 엇갈림)

private struct ShellGrid: View {
    let days: [Date]
    let summaries: [Date: DailySummary]
    let best: Date?
    let selected: Date?
    let onTap: (Date) -> Void

    private let cal = Calendar.current
    private let cell: CGFloat = 47.6
    private let dx: CGFloat = 44.8, dy: CGFloat = 39.2
    /// (줄 시작 x, 칸 수) — 피그마 좌표 (353pt 폭 기준, 칸 왼쪽 위)
    private let rows: [(x: CGFloat, count: Int)] = [(130.3, 2), (63.1, 5), (40.7, 6), (63.1, 5), (40.7, 6), (63.1, 5), (130.3, 2)]

    var body: some View {
        ZStack(alignment: .topLeading) {
            // 등껍질 가장자리 조각 6개 (피그마 Group 59 · fill k0 j1 / k0 j4 / k3 j-1 / k3 j5 / k6 j1 / k6 j4)
            // [12/3] 삼각형으로 그렸던 것을 피그마 렌더에서 꼭짓점을 재서 사각형 조각으로 고침
            //        (바깥 변은 등껍질 테두리선, 안쪽 변은 옆 칸 모서리를 따라감)
            Canvas { ctx, _ in
                let tris: [[CGPoint]] = [
                    [CGPoint(x: 130.3, y: 15.1), CGPoint(x: 90.8, y: 37.0), CGPoint(x: 109.5, y: 48.8), CGPoint(x: 130.3, y: 37.0)],     // 위 왼쪽
                    [CGPoint(x: 223.6, y: 15.1), CGPoint(x: 263.1, y: 37.0), CGPoint(x: 244.4, y: 48.8), CGPoint(x: 223.6, y: 37.0)],    // 위 오른쪽
                    [CGPoint(x: 44.2, y: 118.8), CGPoint(x: 63.0, y: 129.7), CGPoint(x: 63.0, y: 153.0), CGPoint(x: 44.2, y: 164.3)],    // 가운데 왼쪽
                    [CGPoint(x: 309.7, y: 118.8), CGPoint(x: 290.9, y: 129.7), CGPoint(x: 290.9, y: 153.0), CGPoint(x: 309.7, y: 164.3)], // 가운데 오른쪽
                    [CGPoint(x: 109.4, y: 234.3), CGPoint(x: 90.9, y: 246.0), CGPoint(x: 130.3, y: 267.8), CGPoint(x: 130.3, y: 246.0)], // 아래 왼쪽
                    [CGPoint(x: 244.5, y: 234.3), CGPoint(x: 263.0, y: 246.0), CGPoint(x: 223.6, y: 267.8), CGPoint(x: 223.6, y: 246.0)], // 아래 오른쪽
                ]
                for t in tris {
                    var p = Path(); p.addLines(t); p.closeSubpath()
                    ctx.fill(p, with: .color(Color(hex: 0xC6D9A0)))
                }
            }
            .frame(width: 353, height: dy * 6 + cell)
            .allowsHitTesting(false)

            ForEach(days.indices, id: \.self) { i in
                let (row, col) = position(i)
                let isSel = selected.map { cal.isDate($0, inSameDayAs: days[i]) } ?? false
                cellView(days[i], number: i + 1, pinBelow: row == 0)
                    .offset(x: rows[row].x + CGFloat(col) * dx, y: CGFloat(row) * dy)
                    .zIndex(isSel ? 1 : 0)                  // 고른 칸의 핀이 옆 칸 위에 그려지게
            }
        }
        .frame(width: 353, height: dy * 6 + cell, alignment: .topLeading)
    }

    private func position(_ index: Int) -> (Int, Int) {
        var i = index
        for (r, row) in rows.enumerated() {
            if i < row.count { return (r, i) }
            i -= row.count
        }
        return (rows.count - 1, 0)
    }

    @ViewBuilder private func cellView(_ d: Date, number: Int, pinBelow: Bool) -> some View {
        let s = summaries[d]
        let isSelected = selected.map { cal.isDate($0, inSameDayAs: d) } ?? false
        let isFuture = d > cal.startOfDay(for: .now)
        let has = (s?.sessionCount ?? 0) > 0
        let isToday = cal.isDateInToday(d)
        let isBest = best.map { cal.isDate($0, inSameDayAs: d) } ?? false
        let level = has ? Self.level(s!) : -1
        let fill: Color = isBest ? ShellRecordView.levels[4]
            : (level >= 0 ? ShellRecordView.levels[level] : ShellRecordView.emptyColor)
        let ink: Color = level >= 3 ? .white : (level < 0 ? Color(hex: 0x929683) : Color(hex: 0x545E4F))

        Button { if !isFuture { onTap(d) } } label: {
            ZStack {
                PointyHexagon().fill(fill).frame(width: 42, height: cell)        // 칸 안 육각형 42×47.6
                if isBest {
                    // 피그마 '13일 · 최고': 얼굴 그림 자리 42×29 (x 3.3 · y 8.4) — 그 그림은 둘레에 투명 여백이 있어서
                    // 여백 없이 잘린 앱 그림(face_neutral)은 같은 크기면 꽉 차 보임 → 얼굴 자체 크기(약 33×25)로 맞춤
                    Image("face_neutral").resizable().scaledToFit()
                        .frame(width: 30, height: 22)                    // 피그마 내보낸 화면 기준 얼굴 폭 약 30pt · 칸 가운데

                } else {
                    Text("\(number)").font(.pretendard(16.8, .bold)).foregroundStyle(ink)
                }
                if isToday {                                                     // 테두리는 오늘만 (최고인 날이어도 맨 위에)
                    PointyHexagon().stroke(isBest ? Color(hex: 0xC6D9A0) : ShellRecordView.todayStroke, lineWidth: 2.6)
                        .frame(width: 39.4, height: cell - 2.6)              // 진한 칸(최고)이면 연두 테두리로 보이게
                }
            }
            .frame(width: cell, height: cell)
            .contentShape(PointyHexagon())
        }
        .buttonStyle(.plain)                                // 아직 안 온 날도 흐리게 하지 않음 (피그마) · 누르면 무시
        // [v9.4] 고른 날: 칸 위에 작은 거북이 핀 (맨 윗줄은 월 이름과 겹치지 않게 칸 아래로)
        .overlay(alignment: pinBelow ? .bottom : .top) {
            if isSelected {
                ShellPin(pointsUp: pinBelow)
                    .offset(y: pinBelow ? ShellPin.height - 3 : -(ShellPin.height - 3))
                    .transition(.scale(scale: 0.6, anchor: pinBelow ? .top : .bottom).combined(with: .opacity))
                    .allowsHitTesting(false)
            }
        }
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityLabel(d.formatted(.dateTime.month().day().locale(Locale(identifier: "ko_KR"))))
    }

    /// 고개 든 시간(분)으로 무늬 진하기 0~4
    static func level(_ s: DailySummary) -> Int {
        let up = Double(max(0, s.measuredSeconds - s.bentSeconds)) / 60
        return up < 20 ? 0 : (up < 45 ? 1 : (up < 90 ? 2 : (up < 130 ? 3 : 4)))
    }
}

/// [v9.4] 등껍질에서 고른 날 표시: 흰 말풍선 안 거북이니 얼굴 (여백 넉넉히) + 칸을 가리키는 꼬리
private struct ShellPin: View {
    var pointsUp = false
    static let height: CGFloat = 35          // 말풍선 30 + 꼬리 6 — [v9.9] 납작해 보여서 26 → 30

    var body: some View {
        VStack(spacing: -1) {
            if pointsUp { tail.rotationEffect(.degrees(180)) }
            Image("face_up").resizable().scaledToFit()   // [v9.6] 숙인 얼굴 → 바른 자세 얼굴 (다이나믹 아일랜드 '편안' 얼굴과 같은 그림)
                .frame(width: 20, height: 13.5)          // 얼굴은 작게, 둘레 여백 넉넉히 (그림 비율 3:2)
                .frame(width: 36, height: 30)
                .background(.white, in: Capsule())
                .overlay(Capsule().strokeBorder(Color(hex: 0xD9E3D0), lineWidth: 1))
            if !pointsUp { tail }
        }
        .compositingGroup()
        .shadow(color: Color(hex: 0x283C28, opacity: 0.16), radius: 4, y: 2)
    }

    private var tail: some View {
        PinTail().fill(.white).frame(width: 10, height: 6)
    }
}

private struct PinTail: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.minX, y: r.minY))
        p.addLine(to: CGPoint(x: r.maxX, y: r.minY))
        p.addLine(to: CGPoint(x: r.midX, y: r.maxY))
        p.closeSubpath()
        return p
    }
}

/// 꼭짓점이 위아래인 육각형 (등껍질 칸)
struct PointyHexagon: Shape {
    func path(in rect: CGRect) -> Path {
        let h = rect.height
        var p = Path()
        p.move(to: CGPoint(x: rect.midX, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.minY + h * 0.25))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.minY + h * 0.75))
        p.addLine(to: CGPoint(x: rect.midX, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.minX, y: rect.minY + h * 0.75))
        p.addLine(to: CGPoint(x: rect.minX, y: rect.minY + h * 0.25))
        p.closeSubpath()
        return p
    }
}

// MARK: - 육각형 (평평한 윗변)

struct Hexagon: Shape {
    func path(in rect: CGRect) -> Path {
        let w = rect.width
        var p = Path()
        p.move(to: CGPoint(x: rect.minX + w * 0.25, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.minX + w * 0.75, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
        p.addLine(to: CGPoint(x: rect.minX + w * 0.75, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.minX + w * 0.25, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.minX, y: rect.midY))
        p.closeSubpath()
        return p
    }
}
