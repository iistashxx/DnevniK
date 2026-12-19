import SwiftUI

struct Bell: Identifiable, Codable, Hashable { var id = UUID(); var start: Int; var end: Int }
struct Lesson: Identifiable, Codable, Hashable { var id = UUID(); var name: String; var room: String }

struct LessonState {
    var header = ""; var remaining = 0; var caption = ""; var name = ""; var detail = ""
    var progress = 0.0; var current: Int? = nil; var upcoming: Int? = nil; var finished = false
}

final class Store: ObservableObject {
    @Published var bells: [Bell] { didSet { save() } }
    @Published var lessons: [Int: [Lesson]] { didSet { save() } }
    @Published var demo = false { didSet { demoStart = Date() } }
    var demoStart = Date()

    private struct Saved: Codable { var bells: [Bell]; var lessons: [Int: [Lesson]] }

    static func defaults() -> (bells: [Bell], lessons: [Int: [Lesson]]) {
        let b = [(510, 555), (565, 610), (620, 665), (685, 730), (750, 795), (805, 850)].map { Bell(start: $0.0, end: $0.1) }
        func L(_ a: [(String, String)]) -> [Lesson] { a.map { Lesson(name: $0.0, room: $0.1) } }
        return (b, [
            1: L([("Математика", "214"), ("Русский язык", "108"), ("Физика", "305"), ("История", "112"), ("Английский", "220"), ("Физкультура", "Зал")]),
            2: L([("Алгебра", "214"), ("Литература", "108"), ("Химия", "310"), ("Биология", "301"), ("Информатика", "401"), ("География", "115")]),
            3: L([("Геометрия", "214"), ("Английский", "220"), ("Физика", "305"), ("Русский язык", "108"), ("Обществознание", "112"), ("Физкультура", "Зал")]),
            4: L([("Математика", "214"), ("История", "112"), ("Литература", "108"), ("Химия", "310"), ("Информатика", "401"), ("Биология", "301")]),
            5: L([("Алгебра", "214"), ("Физика", "305"), ("Английский", "220"), ("География", "115"), ("Русский язык", "108"), ("Классный час", "214")])
        ])
    }

    init() {
        if let d = UserDefaults.standard.data(forKey: "diary"), let s = try? JSONDecoder().decode(Saved.self, from: d) {
            bells = s.bells; lessons = s.lessons
        } else { let d = Store.defaults(); bells = d.bells; lessons = d.lessons }
    }
    func save() {
        if let d = try? JSONEncoder().encode(Saved(bells: bells, lessons: lessons)) { UserDefaults.standard.set(d, forKey: "diary") }
    }
    func reset() { let d = Store.defaults(); bells = d.bells; lessons = d.lessons }
    func generate(start: Int, count: Int, lesson: Int, brk: Int) {
        var t = start; var r: [Bell] = []
        for _ in 0..<count { r.append(Bell(start: t, end: t + lesson)); t += lesson + brk }
        bells = r
    }

    func moment(_ d: Date) -> (day: Int, sec: Double) {
        if demo { return (2, 10 * 3600 + 12 * 60 + d.timeIntervalSince(demoStart)) }
        let c = Calendar.current
        let wd = (c.component(.weekday, from: d) + 5) % 7 + 1
        let p = c.dateComponents([.hour, .minute, .second], from: d)
        return (wd, Double((p.hour ?? 0) * 3600 + (p.minute ?? 0) * 60 + (p.second ?? 0)))
    }

    func state(_ t: (day: Int, sec: Double)) -> LessonState {
        let L = lessons[t.day] ?? []
        var s = LessonState()
        if L.isEmpty { s.header = "Выходной"; s.name = "Отдыхайте"; s.finished = true; return s }
        for i in 0..<min(L.count, bells.count) {
            let a = Double(bells[i].start * 60), b = Double(bells[i].end * 60)
            if t.sec >= a && t.sec < b {
                s.header = "Идёт урок \(i + 1)"; s.remaining = Int((b - t.sec).rounded(.up)); s.caption = "до конца урока"
                s.name = L[i].name; s.detail = "Кабинет \(L[i].room) · до \(Store.hm(bells[i].end))"
                s.progress = (t.sec - a) / (b - a); s.current = i; return s
            }
            if t.sec < a {
                let prev = i > 0 ? Double(bells[i - 1].end * 60) : a - 1800
                s.header = i > 0 ? "Перемена" : "До начала занятий"; s.remaining = Int((a - t.sec).rounded(.up)); s.caption = "до начала урока"
                s.name = "Далее: \(L[i].name)"; s.detail = "Кабинет \(L[i].room) · в \(Store.hm(bells[i].start))"
                s.progress = (t.sec - prev) / (a - prev); s.upcoming = i; return s
            }
        }
        s.header = "Уроки закончились"; s.name = "До завтра"; s.progress = 1; s.finished = true
        return s
    }
    static func hm(_ m: Int) -> String { String(format: "%02d:%02d", m / 60, m % 60) }
}
