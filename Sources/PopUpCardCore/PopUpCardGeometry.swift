import Foundation

/// How a paper piece is folded. The opening angle drives the piece angle.
public enum PopUpFoldKind: String, Equatable, Sendable, Codable {
    /// A ridge in the medial plane. The rise angle is half the card angle.
    case vFold
    /// A layer parallel to the spine, pulled up by a tab glued to the front page.
    case parallel
}

/// Which page holds the hinge. The sky and the hills sit on the back; the
/// foreground pines sit nearer the front edge of the back page as well, stacked
/// by distance from the spine.
public enum PopUpPage: String, Equatable, Sendable, Codable {
    case back
    case front
}

/// One paper layer. `distance` is the hinge's distance from the spine.
/// `height` is the rise of the piece. `width` runs along the spine.
public struct PopUpLayerSpec: Equatable, Sendable, Codable, Identifiable {
    public var id: String
    public var kind: PopUpFoldKind
    public var page: PopUpPage
    public var distance: Double
    public var height: Double
    public var width: Double
    /// Bottom of the piece along the spine, from the foot of the page.
    public var foot: Double
    /// Painter bias. Larger draws later when depths tie.
    public var stack: Int

    public init(
        id: String,
        kind: PopUpFoldKind,
        page: PopUpPage,
        distance: Double,
        height: Double,
        width: Double,
        foot: Double,
        stack: Int
    ) {
        self.id = id
        self.kind = kind
        self.page = page
        self.distance = distance
        self.height = height
        self.width = width
        self.foot = foot
        self.stack = stack
    }
}

/// The erected quad, its angle, and the shadow the lamp throws on the page.
public struct PopUpLayerPose: Equatable, Sendable {
    public var id: String
    public var kind: PopUpFoldKind
    public var angle: Double
    public var corners: [PopUpVec3]
    public var wing: [PopUpVec3]
    public var normal: PopUpVec3
    public var depth: Double
    public var shadowOffset: Vec2
    public var shadowOpacity: Double
    public var stack: Int

    public init(
        id: String,
        kind: PopUpFoldKind,
        angle: Double,
        corners: [PopUpVec3],
        wing: [PopUpVec3],
        normal: PopUpVec3,
        depth: Double,
        shadowOffset: Vec2,
        shadowOpacity: Double,
        stack: Int
    ) {
        self.id = id
        self.kind = kind
        self.angle = angle
        self.corners = corners
        self.wing = wing
        self.normal = normal
        self.depth = depth
        self.shadowOffset = shadowOffset
        self.shadowOpacity = shadowOpacity
        self.stack = stack
    }
}

/// Fold geometry. Card angle 0 is shut, π is flat open.
public enum PopUpCardGeometry {
    public static let bisectSteps = 48

    /// Front-page point that was at `(distance, y, 0)` when the card was shut.
    public static func frontPoint(distance: Double, y: Double, cardAngle: Double) -> PopUpVec3 {
        let c = PopUpCardMath.cos(cardAngle)
        let s = PopUpCardMath.sin(cardAngle)
        return PopUpVec3(distance * c, y, distance * s)
    }

    /// Cover corners, outer face. Shut, the cover lies on the back page.
    public static func coverCorners(cardAngle: Double) -> [PopUpVec3] {
        let w = PopUpCardTuning.pageWidth
        let h = PopUpCardTuning.pageHeight
        let lift = PopUpCardTuning.coverThickness
        let a = frontPoint(distance: 0, y: 0, cardAngle: cardAngle)
        let b = frontPoint(distance: w, y: 0, cardAngle: cardAngle)
        let c = frontPoint(distance: w, y: h, cardAngle: cardAngle)
        let d = frontPoint(distance: 0, y: h, cardAngle: cardAngle)
        let n = coverNormal(cardAngle: cardAngle)
        return [a, b, c, d].map { $0 + n * lift }
    }

    public static func coverNormal(cardAngle: Double) -> PopUpVec3 {
        // Rotating +z with the cover: shut cover faces +z.
        PopUpVec3(-PopUpCardMath.sin(cardAngle), 0, PopUpCardMath.cos(cardAngle))
    }

    /// V-fold rise. The ridge stays in the medial plane, so the angle is half the card angle.
    public static func vFoldAngle(cardAngle: Double) -> Double {
        PopUpCardMath.clamp(cardAngle, 0, PopUpCardMath.pi) * 0.5
    }

    /// Rigid 45° rib used by the identity check. The tip stays on the sphere of radius `rib`.
    /// `z = x * tan(cardAngle / 2)` while the card is opening and the rib is still rising.
    public static func vFoldRibTip(cardAngle: Double, rib: Double) -> PopUpVec3 {
        let theta = PopUpCardMath.clamp(cardAngle, 0, PopUpCardMath.pi)
        let r = max(rib, 0)
        if theta <= 1e-12 { return PopUpVec3(0, r, 0) }
        if theta >= PopUpCardMath.pi - 1e-9 { return PopUpVec3(0, r, 0) }
        let t = PopUpCardMath.tan(theta * 0.5)
        let x = (2 * r) / (2 + t * t)
        let z = x * t
        let y = r - x
        return PopUpVec3(x, y, z)
    }

    /// Tab attachment on the front page, chosen so the layer is flat when shut and upright when flat-open.
    public static func parallelAttachment(distance: Double, height: Double) -> Double {
        let d = max(distance, 0.5)
        let h = max(height, 0.5)
        return (d * h) / (2 * d + h)
    }

    public static func parallelTabLength(distance: Double, height: Double) -> Double {
        let d = max(distance, 0.5)
        let h = max(height, 0.5)
        let s = parallelAttachment(distance: d, height: h)
        return PopUpCardMath.hypot(d + s, h)
    }

    /// Parallel-fold rise, from the tab length. Flat at 0, upright at π, and it only increases.
    public static func parallelAngle(cardAngle: Double, distance: Double, height: Double) -> Double {
        let theta = PopUpCardMath.clamp(cardAngle, 0, PopUpCardMath.pi)
        if theta <= 1e-12 { return 0 }
        if theta >= PopUpCardMath.pi - 1e-9 { return PopUpCardMath.halfPi }
        let d = max(distance, 0.5)
        let h = max(height, 0.5)
        let s = parallelAttachment(distance: d, height: h)
        let length = parallelTabLength(distance: d, height: h)
        let pull = frontPoint(distance: s, y: 0, cardAngle: theta)

        func gap(_ phi: Double) -> Double {
            let topX = d + h * PopUpCardMath.cos(phi)
            let topZ = h * PopUpCardMath.sin(phi)
            let dx = topX - pull.x
            let dz = topZ - pull.z
            return PopUpCardMath.hypot(dx, dz) - length
        }

        var lo = 0.0
        var hi = PopUpCardMath.halfPi
        let gLo = gap(lo)
        let gHi = gap(hi)
        if gLo <= 0 { return 0 }
        if gHi >= 0 { return PopUpCardMath.halfPi }
        for _ in 0..<bisectSteps {
            let mid = (lo + hi) * 0.5
            if gap(mid) > 0 { lo = mid } else { hi = mid }
        }
        return (lo + hi) * 0.5
    }

    public static func layerAngle(spec: PopUpLayerSpec, cardAngle: Double) -> Double {
        switch spec.kind {
        case .vFold:
            return vFoldAngle(cardAngle: cardAngle)
        case .parallel:
            return parallelAngle(cardAngle: cardAngle, distance: spec.distance, height: spec.height)
        }
    }

    /// Pose of one layer. Parallel quads are hinge-bottom, hinge-top, free-top, free-bottom.
    /// A V-fold returns the back wing in `corners` and the front wing in `wing`.
    public static func pose(
        spec: PopUpLayerSpec,
        cardAngle: Double,
        lampAngle: Double,
        shadowStrength: Double
    ) -> PopUpLayerPose {
        let theta = PopUpCardMath.clamp(cardAngle, 0, PopUpCardMath.pi)
        let angle = layerAngle(spec: spec, cardAngle: theta)
        let y0 = spec.foot
        let y1 = spec.foot + spec.width
        let corners: [PopUpVec3]
        let wing: [PopUpVec3]
        let normal: PopUpVec3

        switch spec.kind {
        case .parallel:
            let hinge = hingePoint(spec: spec, y: y0, cardAngle: theta)
            let hingeTop = hingePoint(spec: spec, y: y1, cardAngle: theta)
            let rise = riseVector(spec: spec, angle: angle, cardAngle: theta)
            let free = hinge + rise
            let freeTop = hingeTop + rise
            corners = [hinge, hingeTop, freeTop, free]
            wing = []
            normal = faceNormal(corners)
        case .vFold:
            let mu = angle
            let dir = PopUpVec3(PopUpCardMath.cos(mu), 0, PopUpCardMath.sin(mu))
            let base0 = PopUpVec3(0, y0, 0)
            let base1 = PopUpVec3(0, y1, 0)
            let tip0 = base0 + dir * spec.height
            let tip1 = base1 + dir * spec.height
            let backGlue0 = PopUpVec3(spec.distance, y0, 0)
            let backGlue1 = PopUpVec3(spec.distance, y1, 0)
            let frontGlue0 = frontPoint(distance: spec.distance, y: y0, cardAngle: theta)
            let frontGlue1 = frontPoint(distance: spec.distance, y: y1, cardAngle: theta)
            corners = [backGlue0, backGlue1, tip1, tip0]
            wing = [frontGlue0, tip0, tip1, frontGlue1]
            normal = faceNormal(corners)
        }

        let lamp = PopUpCardTuning.clampLamp(lampAngle)
        let strength = PopUpCardTuning.clampShadow(shadowStrength)
        let upright = PopUpCardMath.sin(angle)
        let reach = spec.height * upright * (0.35 + 0.9 * PopUpCardMath.cos(lamp))
        let shadow = Vec2(-reach * PopUpCardMath.cos(lamp * 0.35), reach * 0.22)
        let opacity = strength * (0.12 + 0.78 * upright) * (0.55 + 0.45 * PopUpCardMath.sin(lamp))
        let depth = corners.map(\.z).reduce(0, +) / Double(max(corners.count, 1))
            + Double(spec.stack) * 0.001

        return PopUpLayerPose(
            id: spec.id,
            kind: spec.kind,
            angle: angle,
            corners: corners,
            wing: wing,
            normal: normal,
            depth: depth,
            shadowOffset: shadow,
            shadowOpacity: PopUpCardMath.clamp01(opacity),
            stack: spec.stack
        )
    }

    /// Back to front. Lower depth draws first; stack breaks ties.
    public static func drawOrder(_ poses: [PopUpLayerPose]) -> [PopUpLayerPose] {
        poses.sorted { lhs, rhs in
            if abs(lhs.depth - rhs.depth) > 1e-9 { return lhs.depth < rhs.depth }
            if lhs.stack != rhs.stack { return lhs.stack < rhs.stack }
            return lhs.id < rhs.id
        }
    }

    /// A parallel layer hinged on the back stays on the back side of the spine.
    public static func crossesSpine(_ pose: PopUpLayerPose, spec: PopUpLayerSpec) -> Bool {
        guard spec.kind == .parallel, spec.page == .back else { return false }
        return pose.corners.contains { $0.x < -1e-6 }
    }

    /// Neighbours intersect when their quads come closer than the paper thickness
    /// and their spine ranges overlap.
    public static func intersects(_ a: PopUpLayerPose, _ b: PopUpLayerPose) -> Bool {
        let gap = PopUpCardTuning.paperThickness
        let aMin = a.corners.map(\.x).min() ?? 0
        let aMax = a.corners.map(\.x).max() ?? 0
        let bMin = b.corners.map(\.x).min() ?? 0
        let bMax = b.corners.map(\.x).max() ?? 0
        let separated = aMax + gap < bMin || bMax + gap < aMin
        if separated { return false }
        let aY0 = a.corners.map(\.y).min() ?? 0
        let aY1 = a.corners.map(\.y).max() ?? 0
        let bY0 = b.corners.map(\.y).min() ?? 0
        let bY1 = b.corners.map(\.y).max() ?? 0
        if aY1 < bY0 || bY1 < aY0 { return false }
        // Same side and overlapping x: compare the free-edge heights. A taller
        // rear layer may overlap in x while its face stays behind the nearer hinge.
        let aZ = a.corners.map(\.z).max() ?? 0
        let bZ = b.corners.map(\.z).max() ?? 0
        if aZ < 1e-6 && bZ < 1e-6 { return false }
        return facesCross(a.corners, b.corners)
    }

    public static func sceneLayers(preset: PopUpCardPreset) -> [PopUpLayerSpec] {
        switch preset {
        case .villageNight, .generic:
            return villageLayers
        case .snowyForest:
            return forestLayers
        case .fireplace:
            return fireplaceLayers
        }
    }

    /// Back to front in the shut card. Distances increase so the erected faces stay apart.
    public static let villageLayers: [PopUpLayerSpec] = [
        PopUpLayerSpec(id: "sky", kind: .parallel, page: .back, distance: 8, height: 118, width: 168, foot: 74, stack: 0),
        PopUpLayerSpec(id: "hills", kind: .parallel, page: .back, distance: 28, height: 56, width: 166, foot: 58, stack: 1),
        PopUpLayerSpec(id: "village", kind: .parallel, page: .back, distance: 48, height: 72, width: 164, foot: 46, stack: 2),
        PopUpLayerSpec(id: "tree", kind: .vFold, page: .back, distance: 34, height: 142, width: 92, foot: 40, stack: 3),
        PopUpLayerSpec(id: "sleigh", kind: .parallel, page: .back, distance: 16, height: 18, width: 48, foot: 188, stack: 4),
        PopUpLayerSpec(id: "foreground", kind: .parallel, page: .back, distance: 70, height: 58, width: 168, foot: 10, stack: 5),
    ]

    public static let forestLayers: [PopUpLayerSpec] = [
        PopUpLayerSpec(id: "sky", kind: .parallel, page: .back, distance: 8, height: 114, width: 166, foot: 76, stack: 0),
        PopUpLayerSpec(id: "hills", kind: .parallel, page: .back, distance: 26, height: 52, width: 166, foot: 60, stack: 1),
        PopUpLayerSpec(id: "village", kind: .parallel, page: .back, distance: 46, height: 68, width: 162, foot: 48, stack: 2),
        PopUpLayerSpec(id: "tree", kind: .vFold, page: .back, distance: 32, height: 150, width: 98, foot: 36, stack: 3),
        PopUpLayerSpec(id: "sleigh", kind: .parallel, page: .back, distance: 16, height: 16, width: 46, foot: 190, stack: 4),
        PopUpLayerSpec(id: "foreground", kind: .parallel, page: .back, distance: 68, height: 64, width: 168, foot: 8, stack: 5),
    ]

    public static let fireplaceLayers: [PopUpLayerSpec] = [
        PopUpLayerSpec(id: "sky", kind: .parallel, page: .back, distance: 10, height: 108, width: 164, foot: 78, stack: 0),
        PopUpLayerSpec(id: "hills", kind: .parallel, page: .back, distance: 30, height: 44, width: 160, foot: 64, stack: 1),
        PopUpLayerSpec(id: "village", kind: .parallel, page: .back, distance: 50, height: 78, width: 158, foot: 44, stack: 2),
        PopUpLayerSpec(id: "tree", kind: .vFold, page: .back, distance: 30, height: 108, width: 70, foot: 52, stack: 3),
        PopUpLayerSpec(id: "sleigh", kind: .parallel, page: .back, distance: 18, height: 16, width: 44, foot: 192, stack: 4),
        PopUpLayerSpec(id: "foreground", kind: .parallel, page: .back, distance: 72, height: 48, width: 164, foot: 12, stack: 5),
    ]

    private static func hingePoint(spec: PopUpLayerSpec, y: Double, cardAngle: Double) -> PopUpVec3 {
        switch spec.page {
        case .back:
            return PopUpVec3(spec.distance, y, 0)
        case .front:
            return frontPoint(distance: spec.distance, y: y, cardAngle: cardAngle)
        }
    }

    /// Rise direction. On the back page the layer leans toward the spine as it stands,
    /// which is the tab pulling the free edge upward.
    private static func riseVector(spec: PopUpLayerSpec, angle: Double, cardAngle: Double) -> PopUpVec3 {
        let c = PopUpCardMath.cos(angle)
        let s = PopUpCardMath.sin(angle)
        switch spec.page {
        case .back:
            // Flat, the free edge lies toward the fore-edge. Upright, it stands over the hinge.
            return PopUpVec3(spec.height * c, 0, spec.height * s)
        case .front:
            let n = coverNormal(cardAngle: cardAngle)
            let along = PopUpVec3(PopUpCardMath.cos(cardAngle), 0, PopUpCardMath.sin(cardAngle))
            return along * (spec.height * c) + n * (spec.height * s)
        }
    }

    private static func faceNormal(_ corners: [PopUpVec3]) -> PopUpVec3 {
        guard corners.count >= 3 else { return PopUpVec3(0, 0, 1) }
        let n = (corners[1] - corners[0]).cross(corners[2] - corners[0])
        let len = n.length
        if len < 1e-12 { return PopUpVec3(0, 0, 1) }
        return n * (1 / len)
    }

    /// Coarse crossing test: any edge of one quad pierces the other quad's plane
    /// inside its bounds, within a paper thickness.
    private static func facesCross(_ a: [PopUpVec3], _ b: [PopUpVec3]) -> Bool {
        guard a.count == 4, b.count == 4 else { return false }
        return edgesPierce(a, b) || edgesPierce(b, a)
    }

    private static func edgesPierce(_ edges: [PopUpVec3], _ face: [PopUpVec3]) -> Bool {
        let normal = faceNormal(face)
        let origin = face[0]
        for i in 0..<4 {
            let p = edges[i]
            let q = edges[(i + 1) % 4]
            let dp = (p - origin).dot(normal)
            let dq = (q - origin).dot(normal)
            if dp * dq > 0 { continue }
            let denom = dp - dq
            if abs(denom) < 1e-12 { continue }
            let t = dp / denom
            if t < -0.02 || t > 1.02 { continue }
            let hit = p + (q - p) * t
            if insideQuad(hit, face) { return true }
        }
        return false
    }

    private static func insideQuad(_ point: PopUpVec3, _ face: [PopUpVec3]) -> Bool {
        let normal = faceNormal(face)
        var sign = 0
        for i in 0..<4 {
            let a = face[i]
            let b = face[(i + 1) % 4]
            let cross = (b - a).cross(point - a).dot(normal)
            if abs(cross) < 1e-7 { continue }
            let next = cross > 0 ? 1 : -1
            if sign == 0 { sign = next }
            else if sign != next { return false }
        }
        return true
    }
}
