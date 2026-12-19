import SwiftUI

private func timeBinding(_ m: Binding<Int>) -> Binding<Date> {
    Binding(
        get: { Calendar.current.date(bySettingHour: m.wrappedValue / 60, minute: m.wrappedValue % 60, second: 0, of: Date()) ?? Date() },
        set: { let c = Calendar.current.dateComponents([.hour, .minute], from: $0); m.wrappedValue = (c.hour ?? 0) * 60 + (c.minute ?? 0) }
    )
}

struct SettingsView: View {
    @EnvironmentObject var store: Store
    @State private var day = 1
    @State private var genStart = 510
    @State private var genCount = 6
    @State private var genLesson = 45
    @State private var genBreak = 10
    private let short = ["Пн", "Вт", "Ср", "Чт", "Пт"]

    var body: some View {
        List {
            Section("Автозаполнение звонков") {
                DatePicker("Первый урок", selection: timeBinding($genStart), displayedComponents: .hourAndMinute)
                Stepper("Уроков: \(genCount)", value: $genCount, in: 1...12)
                Stepper("Урок: \(genLesson) мин", value: $genLesson, in: 10...120, step: 5)
                Stepper("Перемена: \(genBreak) мин", value: $genBreak, in: 0...60, step: 5)
                Button("Заполнить звонки") { withAnimation(.bouncy) { store.generate(start: genStart, count: genCount, lesson: genLesson, brk: genBreak) } }
                    .buttonStyle(.glassProminent).tint(.white).foregroundStyle(.black)
            }
            Section("Расписание звонков") {
                ForEach(store.bells.indices, id: \.self) { i in
                    HStack {
                        Text("\(i + 1)").font(.headline.monospacedDigit()).frame(width: 28)
                        DatePicker("", selection: timeBinding($store.bells[i].start), displayedComponents: .hourAndMinute).labelsHidden()
                        Text("–").foregroundStyle(.secondary)
                        DatePicker("", selection: timeBinding($store.bells[i].end), displayedComponents: .hourAndMinute).labelsHidden()
                    }
                }
                .onDelete { store.bells.remove(atOffsets: $0) }
                Button("Добавить звонок") {
                    let e = store.bells.last?.end ?? 510
                    withAnimation(.bouncy) { store.bells.append(Bell(start: e + 10, end: e + 55)) }
                }
            }
            Section("Уроки по дням") {
                Picker("День", selection: $day) { ForEach(1...5, id: \.self) { Text(short[$0 - 1]).tag($0) } }.pickerStyle(.segmented)
                ForEach((store.lessons[day] ?? []).indices, id: \.self) { i in
                    HStack {
                        Text("\(i + 1)").font(.headline.monospacedDigit()).frame(width: 28)
TextField("Предмет", text: Binding(
    get: {
        let lessons = store.lessons[day] ?? []
        guard lessons.indices.contains(i) else {
            return ""
        }
        return lessons[i].name
    },
    set: { newValue in
        var lessons = store.lessons[day] ?? []
        guard lessons.indices.contains(i) else {
            return
        }
        lessons[i].name = newValue
        store.lessons[day] = lessons
    }
))
                        TextField("Каб.", text: Binding(
    get: {
        let lessons = store.lessons[day] ?? []
        guard lessons.indices.contains(i) else {
            return ""
        }
        return lessons[i].room
    },
    set: { newValue in
        var lessons = store.lessons[day] ?? []
        guard lessons.indices.contains(i) else {
            return
        }
        lessons[i].room = newValue
        store.lessons[day] = lessons
    }
))
.frame(width: 60)
.multilineTextAlignment(.center)
                    }
                }
                .onDelete { store.lessons[day, default: []].remove(atOffsets: $0) }
                Button("Добавить урок") {
                    withAnimation(.bouncy) {
                        store.lessons[day, default: []].append(Lesson(name: "", room: ""))
                        if store.bells.count < store.lessons[day, default: []].count {
                            let e = store.bells.last?.end ?? 510
                            store.bells.append(Bell(start: e + 10, end: e + 55))
                        }
                    }
                }
            }
            Section {
                Toggle("Демо-время 10:12", isOn: $store.demo).tint(.red)
                Button("Сбросить расписание", role: .destructive) { withAnimation { store.reset() } }
            }
        }
        .scrollContentBackground(.hidden)
        .background(Backdrop())
    }
}
