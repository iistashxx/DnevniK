import SwiftUI

struct WeekView: View {
    @EnvironmentObject var store: Store
    @State private var sel = Calendar.current.component(.weekday, from: Date()) >= 2 && Calendar.current.component(.weekday, from: Date()) <= 6 ? Calendar.current.component(.weekday, from: Date()) - 1 : 1
    @Namespace private var ns
    private let short = ["Пн", "Вт", "Ср", "Чт", "Пт"]
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Неделя").font(.system(size: 40, weight: .bold)).padding(.top, 8)
                GlassEffectContainer(spacing: 8) {
                    HStack(spacing: 8) {
                        ForEach(1...5, id: \.self) { d in
                            Button { withAnimation(.bouncy) { sel = d } } label: {
                                Text(short[d - 1]).font(.subheadline.bold()).frame(maxWidth: .infinity).padding(.vertical, 12)
                            }
                            .buttonStyle(.plain)
                            .glassEffect(sel == d ? .regular.tint(.white.opacity(0.35)).interactive() : .regular.interactive(), in: .capsule)
                            .glassEffectID(d, in: ns)
                        }
                    }
                }
                GlassEffectContainer(spacing: 10) {
                    VStack(spacing: 10) {
                        let L = store.lessons[sel] ?? []
                        ForEach(Array(L.enumerated()), id: \.element.id) { i, l in
                            LessonRow(index: i, lesson: l, bell: i < store.bells.count ? store.bells[i] : nil, mode: .normal)
                        }
                    }
                }
                .id(sel).transition(.opacity.combined(with: .move(edge: .bottom)))
            }
            .padding(.horizontal, 18).padding(.bottom, 24)
        }
        .background(Backdrop())
    }
}
