import SwiftUI

/// Lays children out in rows, wrapping when a row is full. SwiftUI invalidates the cache when
/// this layout or its subviews change; pointer motion and placement reuse the intrinsic sizes.
struct FlowLayout: Layout {
    var spacing: CGFloat = 4

    struct Cache {
        let sizes: [CGSize]
        private var width: CGFloat?
        private var spacing: CGFloat?
        private var result = Arrangement()

        init(sizes: [CGSize]) { self.sizes = sizes }

        mutating func arrangement(width: CGFloat, spacing: CGFloat) -> Arrangement {
            if self.width == width && self.spacing == spacing { return result }
            self.width = width
            self.spacing = spacing
            result = Arrangement(sizes: sizes, width: width, spacing: spacing)
            #if TEST_TOOLS
            if DragProfile.active { DragProfile.flowLayouts += 1 }
            #endif
            return result
        }
    }

    struct Arrangement {
        var size: CGSize = .zero
        var origins: [CGPoint] = []

        init() {}

        init(sizes: [CGSize], width: CGFloat, spacing: CGFloat) {
            origins.reserveCapacity(sizes.count)
            var rowWidth: CGFloat = 0
            var rowHeight: CGFloat = 0
            var y: CGFloat = 0
            var rowIsEmpty = true
            for item in sizes {
                let needed = rowIsEmpty ? item.width : rowWidth + spacing + item.width
                if needed > width && !rowIsEmpty {
                    size.width = max(size.width, rowWidth)
                    y += rowHeight + spacing
                    rowWidth = 0; rowHeight = 0; rowIsEmpty = true
                }
                let x = rowIsEmpty ? 0 : rowWidth + spacing
                origins.append(CGPoint(x: x, y: y))
                rowWidth = x + item.width
                rowHeight = max(rowHeight, item.height)
                rowIsEmpty = false
            }
            size = CGSize(width: max(size.width, rowWidth), height: y + rowHeight)
        }
    }

    func makeCache(subviews: Subviews) -> Cache {
        #if TEST_TOOLS
        let timingStart = DragProfile.startTiming()
        defer { DragProfile.finishTiming("chip_measurement", since: timingStart) }
        #endif
        #if TEST_TOOLS
        if DragProfile.active { DragProfile.chipMeasurements += subviews.count }
        #endif
        return Cache(sizes: subviews.map { $0.sizeThatFits(.unspecified) })
    }

    // The default updateCache recreates intrinsic measurements for changed text, settings,
    // or children. A width-only proposal changes wrapping without remeasuring each chip.
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout Cache) -> CGSize {
        #if TEST_TOOLS
        let timingStart = DragProfile.startTiming()
        defer { DragProfile.finishTiming("chip_size_layout", since: timingStart) }
        #endif
        return cache.arrangement(width: proposal.width ?? .infinity, spacing: spacing).size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout Cache) {
        #if TEST_TOOLS
        let timingStart = DragProfile.startTiming()
        defer { DragProfile.finishTiming("chip_placement", since: timingStart) }
        #endif
        let layout = cache.arrangement(width: bounds.width, spacing: spacing)
        for index in subviews.indices {
            let origin = layout.origins[index]
            subviews[index].place(at: CGPoint(x: bounds.minX + origin.x, y: bounds.minY + origin.y),
                                  proposal: ProposedViewSize(cache.sizes[index]))
        }
    }
}
