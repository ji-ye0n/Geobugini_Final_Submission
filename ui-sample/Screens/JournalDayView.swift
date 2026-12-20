//  JournalDayView.swift
//  관찰 일지 · 하루 (피그마 52 관찰일지1)
//  최근 측정 카드 → 구간별 시간(0~25° · 25~60° · 60° 이상) → 이번 측정의 거북이니

import SwiftUI

struct JournalDayView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let latest = model.recentSessions().first

        VStack(alignment: .leading, spacing: 0) {
            // (피그마 55: 상태 안내 줄 없음 · 한 화면에 맞춤)

            sectionTitle("최근 측정")
            if let s = latest {
                RecordCard(record: s).padding(.top, 12)
                insight(s).padding(.top, 12)          // [v9.10] '이번 측정의 거북이니'를 최근 측정 바로 밑으로

                // [v9.10] 구간별 시간은 최근 측정 하나가 아니라 그날(최근 측정한 날) 기록 전부를 합쳐서
                let dayRecords = model.allSessions().filter { Calendar.current.isDate($0.start, inSameDayAs: s.start) }
                let isToday = Calendar.current.isDateInToday(s.start)
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    sectionTitle("구간별 시간")
                    Text(isToday ? "오늘 전체" : "\(s.start.formatted(.dateTime.month().day())) 전체")
                        .gbFont(12, .medium).foregroundStyle(GBColor.gray)
                }
                .padding(.top, model.exhibitionOn ? 16 : 26)   // [지연 v10.9] 전시: 평균 숙임 각도 칸이 첫 화면에 들어가게 조금 촘촘히
                BandDonutCard(records: dayRecords.isEmpty ? [s] : dayRecords, centerLabel: isToday ? "오늘 측정" : "그날 측정",
                              compact: model.exhibitionOn)
                    .padding(.top, 12)
            } else {
                emptyCard.padding(.top, 12)
            }
        }
    }

    private func sectionTitle(_ t: String) -> some View {
        Text(t).gbFont(19, .heavy, tracking: -0.035).foregroundStyle(GBColor.ink)
    }

    // MARK: 이번 측정의 거북이니

    private func insight(_ s: MeasurementSession) -> some View {
        let r = model.sessionReaction(s)
        return HStack(spacing: 16) {
            TurtleView(pose: r.pose, width: 50)
            VStack(alignment: .leading, spacing: 4) {
                Text("이번 측정의 거북이니").gbFont(11).foregroundStyle(Color(hex: 0x8A967E))
                Text(r.title).gbFont(15, .heavy, tracking: -0.02).foregroundStyle(Color(hex: 0x34543B))
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 18).padding(.vertical, 14)   // [v9.10] 위아래 18 → 14 (조금 납작하게)
        .gbCard(padding: 0)
    }

    private var emptyCard: some View {
        VStack(spacing: 12) {
            Text("측정 기록 없음").gbFont(15, .heavy).foregroundStyle(GBColor.ink)
            Text(model.dataStatus == .loading ? "서버에서 기록을 불러오는 중이에요." : "측정을 마치면 여기에서 기록을 볼 수 있어요.")
                .gbFont(13).foregroundStyle(GBColor.gray)
            Button("측정 시작") { model.requestMeasurement() }.buttonStyle(.gb(.primary, height: 48))
        }
        .frame(maxWidth: .infinity)
        .gbCard(padding: 20)
    }
}

func percent(_ v: Double) -> String {
    let r = (v * 10).rounded() / 10
    return (r == r.rounded() ? String(Int(r)) : String(format: "%.1f", r)) + "%"
}

/// 숙임 비율 색 (피그마 일지: 25% 미만 초록 · 25% 이상 주황 · 60% 이상 진한 주황)
func ratioColor(_ ratio: Double) -> Color {
    ratio < 25 ? GBZone.good.color : (ratio < 60 ? Color(hex: 0xF2A13E) : Color(hex: 0xE8744A))
}

// MARK: - 최근 측정 카드

private struct RecordCard: View {
    let record: MeasurementSession

    var body: some View {
        let measured = record.durationSeconds
        let ratio = measured > 0 ? Double(record.bentSeconds) / Double(measured) * 100 : 0
        let color = ratioColor(ratio)
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 10) {
                minutesText(measured)
                chip("25° 이상 숙임", msText(record.bentSeconds))   // [지연 v10.2] 초까지 ("17분 48초")
                chip("숙임 최장 연속", msText(record.longestBentSeconds))   // [지연 v10.2] 이름 바꿈 · "17:24" → "17분 24초"
            }
            Spacer(minLength: 8)
            ZStack {
                Circle().stroke(Color(hex: 0xEEF0EA), lineWidth: 16)
                Circle().trim(from: 0, to: min(1, ratio / 100))
                    .stroke(color, style: StrokeStyle(lineWidth: 16, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                VStack(spacing: 2) {
                    // [v9.10] 원 안 글자가 꽉 껴 보여서: 원 112 → 122, 글자 26·11 → 22·10
                    Text("\(Int(ratio.rounded()))%").gbFont(22, .heavy, tracking: -0.03).foregroundStyle(color)
                    Text("숙임 비율").gbFont(10, .semibold).foregroundStyle(GBColor.gray)
                }
            }
            .frame(width: 122, height: 122)
        }
        .padding(.horizontal, 20).padding(.vertical, 23)   // [v9.10] 위아래 20 → 23 (조금 크게)
        .gbCard(padding: 0)
    }

    /// [지연 v10.2] "30분 12초" · 1시간 넘으면 "1시간 5분 12초" (초까지 다 보여서 버림·반올림 없음 · 앞에선 분 아래를 버렸음)
    private func minutesText(_ s: Int) -> some View {
        let s = max(0, s)
        let ink = Color(hex: 0x2E4A33), unit = Color(hex: 0x6E8A64)
        return HStack(alignment: .firstTextBaseline, spacing: 2) {
            if s >= 3600 {
                // 1시간 넘으면 "1시간 5분 12초" (초까지 · 길면 minimumScaleFactor로 조금 작아짐)
                Text("\(s / 3600)").font(.pretendard(40, .heavy)).foregroundStyle(ink)
                Text("시간").font(.pretendard(20, .heavy)).foregroundStyle(unit).padding(.trailing, 4)
                Text("\(s % 3600 / 60)").font(.pretendard(40, .heavy)).foregroundStyle(ink)
                Text("분").font(.pretendard(20, .heavy)).foregroundStyle(unit).padding(.trailing, 4)
                Text("\(s % 60)").font(.pretendard(40, .heavy)).foregroundStyle(ink)
                Text("초").font(.pretendard(20, .heavy)).foregroundStyle(unit)
            } else {
                Text("\(s / 60)").font(.pretendard(40, .heavy)).foregroundStyle(ink)   // 52 → 40: 초와 같은 크기
                Text("분").font(.pretendard(20, .heavy)).foregroundStyle(unit).padding(.trailing, 4)
                Text("\(s % 60)").font(.pretendard(40, .heavy)).foregroundStyle(ink)
                Text("초").font(.pretendard(20, .heavy)).foregroundStyle(unit)
            }
        }
        .lineLimit(1)
        .minimumScaleFactor(0.7)
    }

    /// [지연 v10.2] 칩 글자: 1시간 안이면 "17분 48초", 넘으면 반올림 "1시간 08분"
    private func msText(_ s: Int) -> String {
        let s = max(0, s)
        return s >= 3600 ? Fmt.hm(s) : "\(s / 60)분 \(s % 60)초"
    }

    private func chip(_ label: String, _ value: String) -> some View {
        HStack(spacing: 6) {
            Text(label).gbFont(11.5).foregroundStyle(Color(hex: 0x76876D))
            Text(value).gbFont(11.5, .bold).foregroundStyle(Color(hex: 0x4D6746))
        }
        .padding(.horizontal, 12).frame(height: 26)
        .background(GBColor.bg, in: Capsule())
    }
}

// MARK: - 구간별 시간 (3구간 도넛)

private struct BandDonutCard: View {
    let records: [MeasurementSession]          // [v9.10] 하루 기록 전부 (구간별 시간을 합침)
    var centerLabel = "오늘 측정"
    var compact = false                        // [지연 v10.9] 전시 모드: 도넛을 조금 작게 (136 → 116)

    var body: some View {
        let perRecord = records.map { SessionSummaryView.threeBands($0) }
        let bands = (0..<3).map { i in perRecord.reduce(0) { $0 + $1[i] } }
        let totalSeconds = records.reduce(0) { $0 + $1.durationSeconds }
        HStack(spacing: 22) {
            ZStack {
                Canvas { ctx, size in
                    let total = max(1, Double(bands.reduce(0, +)))
                    let r = min(size.width, size.height) / 2 - 10
                    let c = CGPoint(x: size.width / 2, y: size.height / 2)
                    var start = -90.0
                    for (i, v) in bands.enumerated() where v > 0 {
                        let sweep = Double(v) / total * 360
                        var p = Path()
                        p.addArc(center: c, radius: r, startAngle: .degrees(start), endAngle: .degrees(start + sweep), clockwise: false)
                        ctx.stroke(p, with: .color(SummaryColor.all[i]), style: StrokeStyle(lineWidth: compact ? 17 : 20))
                        start += sweep
                    }
                }
                Circle().fill(Color(hex: 0xF7FAF4)).padding(compact ? 20 : 22)
                VStack(spacing: 2) {
                    Text(centerLabel).gbFont(10).foregroundStyle(Color(hex: 0x8B967E))
                    Text(Fmt.hm(totalSeconds)).gbFont(compact ? 21 : 24, .heavy, tracking: -0.03).foregroundStyle(Color(hex: 0x3F6341))
                        .lineLimit(1).minimumScaleFactor(0.6)
                }
                .padding(.horizontal, 26)
            }
            .frame(width: compact ? 116 : 136, height: compact ? 116 : 136)

            VStack(spacing: compact ? 13 : 16) {
                ForEach(0..<3, id: \.self) { i in
                    let z = GBZone(rawValue: i)!
                    HStack(spacing: 8) {
                        Circle().fill(SummaryColor.all[i]).frame(width: 12, height: 12)
                        Text(z.bandLabel).gbFont(14, .semibold).foregroundStyle(Color(hex: 0x6E7D66))
                        Spacer(minLength: 0)
                        Text(Fmt.mmss(bands[i]).replacingOccurrences(of: "^0", with: "", options: .regularExpression))
                            .gbFont(15, .heavy).foregroundStyle(Color(hex: 0x3C553B))
                    }
                }
            }
        }
        .gbCard(padding: compact ? 16 : 20)
    }
}
