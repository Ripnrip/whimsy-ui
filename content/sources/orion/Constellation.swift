/**
 * 🎭 The Constellation Rank — The Playbill Hung as a Night Sky
 *
 * "With nothing typed, every name in the house is a star at its own seeded
 *  place. Type, and the sky ranks itself: the matches fly into a column,
 *  seventy milliseconds apart, a trail strings them into a constellation —
 *  and then the stars bow out and the ordinary list takes the keyboard,
 *  exactly as it always has."
 *
 * - The Spellbinding Museum Director of Playbills
 *
 * See `docs/EFFECTS-SWIFT-NOTES.md` §09. No twinkle: the web canvas let every dim star
 * breathe forever, which is precisely the kind of idle loop Orion no longer allows.
 * The sky holds perfectly still until a keystroke gives it a reason to move.
 */

import SwiftUI

// MARK: - The arithmetic

/// 🌌 Constellation — every pure decision the playbill makes: who gets to be a star,
/// where each star hangs, where the ranked column stands, and when the sky hands the
/// stage back to the list. No views, no clocks — tests walk straight in.
public enum Constellation {
    /// ✨ The sky's capacity. A house with more names than this keeps the plain list —
    /// forty labelled stars is the most a 620pt sky can hold without becoming fog.
    public static let limit = 40
    /// 📐 The sky's own frame — the palette's 620pt width, tall enough for a six-row column.
    public static let fieldSize = CGSize(width: 620, height: 270)
    /// 🌠 The band the idle stars hang in: below the resume row and the hint line, so the
    /// row ↵ would run today stays in plain sight.
    public static let band = CGRect(x: 26, y: 88, width: 560, height: 168)
    /// 🧮 The sky's grid — 5 × 8 cells, one star per cell at most, jittered inside it.
    public static let cols = 5
    public static let rows = 8
    /// 🎲 Stars fill cells on a stride coprime to 40, so a small playbill spreads across
    /// the whole sky instead of crowding its top rows.
    static let cellStride = 17
    /// 🧭 The ranked column: one point per list row, landing on the row's glyph so the
    /// handoff to the real list reads as the stars *becoming* the rows.
    public static let columnX: CGFloat = 26
    /// ⏱️ The spec's spring and stagger, and the trail's late entrance.
    public static let flySpring = Animation.spring(response: 0.76, dampingFraction: 0.78)
    public static let stagger: Double = 0.07
    public static let trailDelay: Double = 0.7
    public static let trailDuration: Double = 0.5
    /// 🚪 When the sky bows out and the list takes over, measured from the first keystroke.
    public static let handoff: Double = 1.35
    /// 📜 The list never shows more than six rows; neither does the column.
    public static let columnDepth = 6

    /// 🌱 FNV-1a 64 — a stable hash of a star's key. `String.hashValue` is reseeded every
    /// launch, which would rearrange the sky each time; this never does.
    public static func seed(_ key: String) -> UInt64 {
        var h: UInt64 = 0xcbf2_9ce4_8422_2325
        for b in key.utf8 {
            h ^= UInt64(b)
            h = h &* 0x0000_0100_0000_01b3
        }
        return h
    }

    /// 🔑 What a star is seeded from: its bundle path for an installed app (the stable
    /// identity the catalog gives it), the fixture id otherwise.
    static func key(_ item: Item) -> String { item.appPath ?? item.id }

    /// 🌟 Who gets to be a star — the whole playbill in seeded order, or `nil` when the
    /// house is bigger than the sky (then the plain list stays, unchanged).
    static func stars(from pool: [Item]) -> [Item]? {
        guard !pool.isEmpty, pool.count <= limit else { return nil }
        return pool.sorted { seed(key($0)) < seed(key($1)) }
    }

    /// 🗺️ Where each star hangs: star `k` (in seeded order) takes cell `k·17 mod 40`, then a
    /// seeded jitter (±15% across, ±30% down) nudges it off the grid lines.
    static func layout(_ stars: [Item]) -> [String: CGPoint] {
        var out: [String: CGPoint] = [:]
        for (k, item) in stars.prefix(limit).enumerated() {
            out[item.id] = position(slot: k, key: key(item))
        }
        return out
    }

    /// 📍 One star's resting point for slot `k` — pure, so the tests can pin it.
    public static func position(slot k: Int, key: String) -> CGPoint {
        let cell = (k * cellStride) % (cols * rows)
        let cw = band.width / CGFloat(cols)
        let ch = band.height / CGFloat(rows)
        var rng = SplitMix64(seed: seed(key))
        let jx = CGFloat.random(in: -0.15...0.15, using: &rng)
        let jy = CGFloat.random(in: -0.3...0.3, using: &rng)
        let cx = band.minX + (CGFloat(cell % cols) + 0.2 + jx) * cw
        let cy = band.minY + (CGFloat(cell / cols) + 0.5 + jy) * ch
        return CGPoint(x: cx, y: cy)
    }

    /// 🧭 The column point for rank `r` — the list row's glyph centre (6pt list inset,
    /// 42pt rows).
    public static func columnPoint(rank r: Int) -> CGPoint {
        CGPoint(x: columnX, y: 6 + 21 + 42 * CGFloat(r))
    }

    /// 🎨 A lit star's ink: the head of the list wears ember, the next two lilac, the rest
    /// mist — and an agent row is always agent green, as in the canvas.
    static func ink(rank: Int, kind: Kind) -> Color {
        if kind == .agent { return .inkAgent }
        if rank == 0 { return .inkEmber }
        return rank < 3 ? .orionLilac : .orionMist
    }

    /// ✈️ A pinned frame of the flight — `progress` 0 → 1 across the whole rank, each star
    /// leaving `stagger` later than the one ranked above it, on an ease-out.
    public static func flight(from origin: CGPoint, to target: CGPoint, progress: Double, rank: Int) -> CGPoint {
        let local = effectsClamp((progress - Double(rank) * stagger) / 0.76, 0, 1)
        let e = CGFloat(1 - pow(1 - local, 3))
        return CGPoint(x: origin.x + (target.x - origin.x) * e, y: origin.y + (target.y - origin.y) * e)
    }

    /// 🧵 The trail — straight segments through the column points, top to bottom.
    public static func trail(through points: [CGPoint]) -> Path {
        var p = Path()
        guard let first = points.first else { return p }
        p.move(to: first)
        for pt in points.dropFirst() { p.addLine(to: pt) }
        return p
    }

    // MARK: Phase

    /// 🎬 The sky's three moods: hanging still (empty query), ranking (the flight in
    /// progress), and handed off to the plain list.
    public enum Phase: Equatable {
        case field, ranking, list
    }

    /// 🎟️ Whether the sky may perform at all right now — theatrics on, motion not reduced,
    /// no run on stage, and a query that belongs to the ranked list (not a calc answer,
    /// not the dig lane).
    static func eligible(theatrics: Bool, reduced: Bool, running: Bool, query: String) -> Bool {
        theatrics && !reduced && !running && calc(query) == nil && DigQuery(query) == nil
    }

    /// 🔀 The phase after a query edit. Only the *first* keystroke out of an empty sky
    /// starts a flight; once the list has the stage it keeps it until the query is
    /// emptied again. Further typing mid-flight just re-aims the column.
    public static func next(_ phase: Phase, from old: String, to new: String, eligible: Bool) -> Phase {
        guard eligible else { return .list }
        if new.isEmpty { return .field }
        if phase == .ranking { return .ranking }
        if phase == .field, old.isEmpty { return .ranking }
        return .list
    }
}

// MARK: - The sky

/// 🌌 ConstellationRankView — the sky itself, drawn over the palette's list area. Every
/// star keeps one identity across `.field` and `.ranking`, so a phase change is just a
/// new `.position` the spring carries it to. `frozenProgress` pins the flight for goldens.
struct ConstellationRankView: View {
    @ObservedObject var store: Store
    let phase: Constellation.Phase
    var stagger: Bool = true
    /// 📸 A fixed point in the flight (0 → 1) — goldens only; disables every animation.
    var frozenProgress: Double? = nil

    @State private var trail: Double = 0

    private struct Entry: Identifiable {
        let id: String
        let item: Item
        let origin: CGPoint?
        let rank: Int?
    }

    var body: some View {
        let pool = ITEMS + store.marquee
        let stars = Constellation.stars(from: pool) ?? []
        let spots = Constellation.layout(stars)
        let ranked = phase == .ranking ? Array(store.results.list.prefix(Constellation.columnDepth)) : []
        let rankOf = Dictionary(ranked.enumerated().map { ($1.id, $0) }, uniquingKeysWith: { a, _ in a })
        // 🌟 the sky's stars, plus any ranked row that isn't one (Ask Orion, a far file) —
        // those fade in at the column instead of flying
        let entries = stars.map { Entry(id: $0.id, item: $0, origin: spots[$0.id], rank: rankOf[$0.id]) }
            + ranked.filter { spots[$0.id] == nil }.map { Entry(id: $0.id, item: $0, origin: nil, rank: rankOf[$0.id]) }
        let column = ranked.indices.map { Constellation.columnPoint(rank: $0) }

        ZStack(alignment: .topLeading) {
            Constellation.trail(through: column)
                .trim(from: 0, to: frozenProgress.map { effectsClamp(($0 - 0.55) / 0.45, 0, 1) } ?? trail)
                .stroke(Color.orionLilac.opacity(0.55), style: StrokeStyle(lineWidth: 1, lineCap: .round))
                .opacity(phase == .ranking ? 1 : 0)

            ForEach(entries) { e in
                star(e)
            }

            if phase == .field {
                Text("\(stars.count) stars")
                    .font(.orionMono(10))
                    .foregroundStyle(Color.orionMeta)
                    .position(x: Constellation.fieldSize.width - 44, y: Constellation.fieldSize.height - 12)
            }
        }
        .frame(width: Constellation.fieldSize.width, height: Constellation.fieldSize.height, alignment: .topLeading)
        .allowsHitTesting(false)  // 🖱️ the real list underneath keeps every click and hover
        .onAppear { if phase == .ranking { drawTrail() } }
        .onChange(of: phase) { _, new in
            if new == .ranking { drawTrail() } else { trail = 0 }
        }
    }

    /// 🌟 One star — dot and name. Dim and mono while it hangs; lit, larger and inked by
    /// rank once it's in the column.
    @ViewBuilder private func star(_ e: Entry) -> some View {
        let lit = e.rank != nil
        let ink: Color = e.rank.map { Constellation.ink(rank: $0, kind: e.item.kind) }
            ?? (phase == .field ? .orionMist : .orionMeta)
        let target = e.rank.map { Constellation.columnPoint(rank: $0) } ?? e.origin ?? .zero
        let point: CGPoint = {
            if let p = frozenProgress, let r = e.rank, let o = e.origin {
                return Constellation.flight(from: o, to: target, progress: p, rank: r)
            }
            return target
        }()
        let fly = Motion.respecting(Constellation.flySpring.delay(Double(e.rank ?? 0) * Constellation.stagger))
        let animated = stagger && frozenProgress == nil
        let title = e.item.title.count > 14 && !lit ? String(e.item.title.prefix(13)) + "…" : e.item.title

        HStack(spacing: 8) {
            Circle()
                .fill(ink)
                .frame(width: 6, height: 6)
                .shadow(color: ink.opacity(0.8), radius: 4)
                .scaleEffect(lit ? 1.35 : 1)
            Text(title)
                .font(lit ? .orionGrotesk(13.5) : .orionMono(10))
                .foregroundStyle(ink)
                .lineLimit(1)
                .opacity(lit ? 1 : (phase == .field ? 0.42 : 0.2))
        }
        .frame(width: 300, alignment: .leading)
        .position(x: point.x - 3 + 150, y: point.y)
        .opacity(e.origin == nil && !lit ? 0 : 1)
        .animation(animated ? fly : nil, value: target)
        .transition(.opacity)
    }

    /// 🧵 The trail draws once, 0.7s after the flight begins — then holds still.
    private func drawTrail() {
        guard stagger, frozenProgress == nil else { trail = 1; return }
        var t = Transaction()
        t.disablesAnimations = true
        withTransaction(t) { trail = 0 }
        withAnimation(.easeOut(duration: Constellation.trailDuration).delay(Constellation.trailDelay)) {
            trail = 1
        }
    }
}
