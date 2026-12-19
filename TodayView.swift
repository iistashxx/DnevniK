import SwiftUI

struct LessonRow: View {
    var index: Int; var lesson: Lesson; var bell: Bell?; var mode: Mode
    enum Mode { case normal, now, past }
    var body: some View {
        HStack(spacing: 14) {
            Text("\(index + 1)")
                .font(.headline.monospacedDigit())
                .frame(width: 36, height: 36)
                .glassEffect(.regular, in: .circle)
            VStack(alignment: .leading, spacing: 2) {
                Text(lesson.name.isEmpty ? "Без названия" : lesson.name).font(.headline)
                Text(sub).font(.footnote).foregroundStyle(.secondary)
            }
            Spacer()
            if mode == .now { Circle().fill(.red).frame(width: 9, height: 9).phaseAnimator([false, true]) { v, p in v.scaleEffect(p ? 1.5 : 1).opacity(p ? 0.5 : 1) } animation: { _ in .easeInOut(duration: 0.8) } }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassEffect(mode == .now ? .regular.tint(.white.opacity(0.3)).interactive() : .regular.interactive(), in: .rect(cornerRadius: 26))
        .opacity(mode == .past ? 0.45 : 1)
    }
    var sub: String {
        let t = bell.map { "\(Store.hm($0.start))–\(Store.hm($0.end))" } ?? "--:--"
        return lesson.room.isEmpty ? t : "\(t) · каб. \(lesson.room)"
    }
}

struct TodayView: View {
    @EnvironmentObject var store: Store
    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { ctx in
            let t = store.moment(ctx.date)
            let st = store.state(t)
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("Сегодня").font(.system(size: 40, weight: .bold)).padding(.top, 8)
                    Text(clock(t.sec)).font(.system(size: 34, weight: .semibold).monospacedDigit())
                        .contentTransition(.numericText()).animation(.snappy, value: Int(t.sec))
                    hero(st)
                    GlassEffectContainer(spacing: 10) {
                        VStack(spacing: 10) {
                            let L = store.lessons[t.day] ?? []
                            ForEach(Array(L.enumerated()), id: \.element.id) { i, l in
                                LessonRow(index: i, lesson: l, bell: i < store.bells.count ? store.bells[i] : nil,
                                          mode: i == st.current ? .now : (isPast(i, st) ? .past : .normal))
                                    .transition(.scale.combined(with: .opacity))
                            }
                        }
                    }
                    .animation(.bouncy, value: st.current)
                }
                .padding(.horizontal, 18).padding(.bottom, 24)
            }
        }
        .background(Backdrop())
    }
    func isPast(_ i: Int, _ st: LessonState) -> Bool {
        if let c = st.current { return i < c }
        if let u = st.upcoming { return i < u }
        return true
    }
    func clock(_ s: Double) -> String {
        let x = Int(s); return String(format: "%02d:%02d:%02d", (x / 3600) % 24, (x / 60) % 60, x % 60)
    }
    func hero(_ st: LessonState) -> some View {
        VStack(spacing: 14) {
            HStack(spacing: 8) {
                Circle().fill(.red).frame(width: 8, height: 8)
                Text(st.header).font(.subheadline).foregroundStyle(.secondary)
            }
            ZStack {
                Circle().stroke(.white.opacity(0.12), lineWidth: 10)
                Circle().trim(from: 0, to: max(0.001, min(1, st.progress)))
                    .stroke(.white, style: StrokeStyle(lineWidth: 10, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .animation(.smooth(duration: 1), value: st.progress)
                VStack(spacing: 2) {
                    Text(st.finished ? "--:--" : String(format: "%02d:%02d", st.remaining / 60, st.remaining % 60))
                        .font(.system(size: 52, weight: .bold).monospacedDigit())
                        .contentTransition(.numericText(countsDown: true))
                        .animation(.snappy, value: st.remaining)
                    Text(st.caption).font(.footnote).foregroundStyle(.secondary)
                }
            }
            .frame(width: 220, height: 220)
            Text(st.name).font(.title3.bold())
            if !st.detail.isEmpty { Text(st.detail).font(.subheadline).foregroundStyle(.secondary) }
        }
        .padding(22).frame(maxWidth: .infinity)
        .glassEffect(.regular, in: .rect(cornerRadius: 40))
    }
}
