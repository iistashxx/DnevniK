import SwiftUI

struct Parsed {
    var subject = "", cls = "", part = "", year = "", page = "", number = ""
    var chips: [String] {
        var c: [String] = []
        if !subject.isEmpty { c.append(subject) }
        if !cls.isEmpty { c.append("\(cls) класс") }
        if !part.isEmpty { c.append("часть \(part)") }
        if !year.isEmpty { c.append("\(year) г.") }
        if !page.isEmpty { c.append("стр. \(page)") }
        if !number.isEmpty { c.append("№ \(number)") }
        return c
    }
    var query: String {
        var q: [String] = []
        if !subject.isEmpty { q.append(subject) }
        if !cls.isEmpty { q.append("\(cls) класс") }
        if !part.isEmpty { q.append("часть \(part)") }
        if !year.isEmpty { q.append(year) }
        if !page.isEmpty { q.append("страница \(page)") }
        if !number.isEmpty { q.append("номер \(number)") }
        return q.joined(separator: " ")
    }
}

private func rx(_ pattern: String, _ s: String) -> (full: String, groups: [String])? {
    guard let re = try? NSRegularExpression(pattern: pattern),
          let m = re.firstMatch(in: s, range: NSRange(s.startIndex..., in: s)) else { return nil }
    var gs: [String] = []
    for i in 1..<m.numberOfRanges {
        let r = m.range(at: i)
        gs.append(r.location == NSNotFound ? "" : String(s[Range(r, in: s)!]))
    }
    return (String(s[Range(m.range, in: s)!]), gs)
}

struct GDZView: View {
    @EnvironmentObject var store: Store
    @Environment(\.openURL) private var openURL
    @State private var text = ""
    @AppStorage("gdzClass") private var cls = ""
    @AppStorage("gdzPart") private var part = ""
    @AppStorage("gdzYear") private var year = ""
    @State private var page = ""
    @State private var number = ""
    @Namespace private var ns

    private let subjects = [("алгебр", "Алгебра"), ("геометр", "Геометрия"), ("математ", "Математика"), ("русск", "Русский язык"),
                            ("литер", "Литература"), ("англ", "Английский язык"), ("физик", "Физика"), ("хими", "Химия"),
                            ("биолог", "Биология"), ("истори", "История"), ("географ", "География"), ("обществ", "Обществознание"), ("информат", "Информатика")]
    private let years = ["2019", "2022", "2026"]

    var parsed: Parsed {
        let raw = text.trimmingCharacters(in: .whitespaces); var t = raw.lowercased(); var r = Parsed()
        r.subject = subjects.first { t.contains($0.0) }?.1 ?? ""
        if let m = rx("(\\d{1,2})\\s*-?\\s*(?:й\\s*)?(?:класс|кл)", t) { r.cls = m.groups[0]; t = t.replacingOccurrences(of: m.full, with: " ") }
        if let m = rx("(\\d)\\s*-?\\s*(?:я\\s*)?част\\w*|част\\w*\\s*(\\d)", t) { r.part = m.groups[0].isEmpty ? m.groups[1] : m.groups[0]; t = t.replacingOccurrences(of: m.full, with: " ") }
        if let m = rx("\\b((?:19|20)\\d\\d)\\b", t) { r.year = m.groups[0]; t = t.replacingOccurrences(of: m.full, with: " ") }
        if let m = rx("(?:стр\\w*\\.?|с\\.)\\s*(\\d+)", t) { r.page = m.groups[0]; t = t.replacingOccurrences(of: m.full, with: " ") }
        if let m = rx("(?:№|номер|упр\\w*|задач\\w*)\\s*\\.?\\s*(\\d+)", t) ?? rx("(\\d+)", t) { r.number = m.groups[0] }
        if r.cls.isEmpty { r.cls = cls }
        if !part.isEmpty { r.part = part }
        if !year.isEmpty { r.year = year }
        if !page.isEmpty { r.page = page }
        if !number.isEmpty { r.number = number }
        if r.subject.isEmpty { r.subject = raw }
        return r
    }
    var url: URL? {
        let p = parsed; if p.chips.isEmpty { return nil }
        var c = URLComponents(string: "https://duckduckgo.com/")!
        c.queryItems = [URLQueryItem(name: "q", value: "!ducky site:gdz.ru гдз " + p.query)]
        return c.url
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("ГДЗ").font(.system(size: 40, weight: .bold)).padding(.top, 8)
                VStack(alignment: .leading, spacing: 14) {
                    Text("Что нужно решить?").font(.headline)
                    HStack {
                        TextField("Предмет, класс, номер", text: $text).textFieldStyle(.plain).padding(12).glassEffect(.regular, in: .rect(cornerRadius: 18))
                        TextField("Класс", text: $cls).keyboardType(.numberPad).textFieldStyle(.plain).padding(12).frame(width: 78).glassEffect(.regular, in: .rect(cornerRadius: 18))
                    }
                    label("Часть учебника")
                    Picker("Часть", selection: $part) { Text("—").tag(""); Text("1").tag("1"); Text("2").tag("2"); Text("3").tag("3") }.pickerStyle(.segmented)
                    label("Год учебника")
                    Picker("Год", selection: $year) { Text("—").tag(""); ForEach(years, id: \.self) { Text($0).tag($0) } }.pickerStyle(.segmented)
                    HStack {
                        TextField("Страница", text: $page).keyboardType(.numberPad).textFieldStyle(.plain).padding(12).glassEffect(.regular, in: .rect(cornerRadius: 18))
                        TextField("Номер", text: $number).textFieldStyle(.plain).padding(12).glassEffect(.regular, in: .rect(cornerRadius: 18))
                    }
                    Flow { ForEach(parsed.chips, id: \.self) { c in Text(c).font(.footnote.weight(.medium)).padding(.horizontal, 12).padding(.vertical, 7).glassEffect(.regular.tint(.white.opacity(0.3)), in: .capsule).transition(.scale.combined(with: .opacity)) } }
                        .animation(.bouncy, value: parsed.chips)
                    Button { if let u = url { openURL(u) } } label: { Text("Найти решение").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 6) }
                        .buttonStyle(.glassProminent).tint(.white).foregroundStyle(.black).disabled(url == nil)
                    Button { openURL(URL(string: "https://gdz.ru/")!) } label: { Text("Открыть gdz.ru").frame(maxWidth: .infinity).padding(.vertical, 6) }.buttonStyle(.glass)
                }
                .padding(18).glassEffect(.regular, in: .rect(cornerRadius: 36))

                VStack(alignment: .leading, spacing: 12) {
                    Text("Предметы по расписанию").font(.headline)
                    Flow { ForEach(todaySubjects, id: \.self) { s in
                        Button(s) { text = s + (cls.isEmpty ? " " : " \(cls) класс ") }.buttonStyle(.glass)
                    } }
                }
                .padding(18).frame(maxWidth: .infinity, alignment: .leading).glassEffect(.regular, in: .rect(cornerRadius: 36))
            }
            .padding(.horizontal, 18).padding(.bottom, 24)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(Backdrop())
    }
    func label(_ s: String) -> some View { Text(s).font(.footnote).foregroundStyle(.secondary) }
    var todaySubjects: [String] {
        let d = store.moment(Date()).day
        var seen = Set<String>()
        return (store.lessons[(1...5).contains(d) ? d : 1] ?? []).map { $0.name }.filter { !$0.isEmpty && seen.insert($0).inserted }
    }
}
