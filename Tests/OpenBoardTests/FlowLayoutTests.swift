import XCTest
import SwiftUI
@testable import OpenBoard

final class FlowLayoutTests: XCTestCase {
    /// Frozen pre-cache row algorithm, including its handling of oversized and empty children.
    private func reference(_ sizes: [CGSize], width: CGFloat, spacing: CGFloat) -> (CGSize, [CGPoint]) {
        var rows: [[Int]] = [[]]
        var widths: [CGFloat] = [0], heights: [CGFloat] = [0]
        for index in sizes.indices {
            let last = rows.count - 1
            let needed = rows[last].isEmpty ? sizes[index].width : widths[last] + spacing + sizes[index].width
            if needed > width && !rows[last].isEmpty {
                rows.append([]); widths.append(0); heights.append(0)
            }
            let row = rows.count - 1
            widths[row] = rows[row].isEmpty ? sizes[index].width : widths[row] + spacing + sizes[index].width
            heights[row] = max(heights[row], sizes[index].height)
            rows[row].append(index)
        }
        var points: [CGPoint] = [], y: CGFloat = 0
        for row in rows.indices {
            var x: CGFloat = 0
            for index in rows[row] {
                points.append(CGPoint(x: x, y: y)); x += sizes[index].width + spacing
            }
            y += heights[row] + spacing
        }
        return (CGSize(width: widths.max() ?? 0, height: heights.reduce(0, +) + spacing * CGFloat(max(rows.count - 1, 0))), points)
    }

    @MainActor func testCachedLayoutMatchesFrozenReference() async {
        var seed: UInt64 = 42
        func next() -> CGFloat {
            seed = seed &* 6364136223846793005 &+ 1
            return CGFloat((seed >> 32) % 401) / 4
        }
        for count in 0...30 {
            let sizes = (0..<count).map { _ in CGSize(width: next(), height: next()) }
            var cache = FlowLayout.Cache(sizes: sizes)
            for spacing: CGFloat in [0, 4, 6, 12] {
                for width: CGFloat in [0, 1, 50, 100, 240, 300, .infinity, 100, 0] {
                    let expected = reference(sizes, width: width, spacing: spacing)
                    let actual = cache.arrangement(width: width, spacing: spacing)
                    XCTAssertEqual(actual.size, expected.0)
                    XCTAssertEqual(actual.origins, expected.1)
                    XCTAssertEqual(cache.arrangement(width: width, spacing: spacing).origins, expected.1)
                }
            }
        }
    }

    @MainActor func testChangedContentReplacesCachedMeasurements() async {
        var cache = FlowLayout.Cache(sizes: [CGSize(width: 50, height: 20), CGSize(width: 50, height: 20)])
        XCTAssertEqual(cache.arrangement(width: 100, spacing: 4).size.height, 44)
        cache = FlowLayout.Cache(sizes: [CGSize(width: 20, height: 30)])
        XCTAssertEqual(cache.arrangement(width: 100, spacing: 4).size, CGSize(width: 20, height: 30))
    }
    @MainActor func testSwiftUIInvalidatesCacheWhenChildSizesChange() async {
        func content(_ width: CGFloat) -> some View {
            FlowLayout(spacing: 4) {
                Color.clear.frame(width: width, height: 12)
                Color.clear.frame(width: 40, height: 22)
            }.frame(width: 100)
        }
        let host = NSHostingView(rootView: content(40))
        XCTAssertEqual(host.fittingSize.height, 22, accuracy: 0.01)
        host.rootView = content(80)
        XCTAssertEqual(host.fittingSize.height, 38, accuracy: 0.01)
        host.rootView = content(20)
        XCTAssertEqual(host.fittingSize.height, 22, accuracy: 0.01)
    }

}
