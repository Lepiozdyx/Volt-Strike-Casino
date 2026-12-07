import SwiftUI

struct ActionButtonRow<Content: View>: View {
    var spacing: CGFloat = 10
    var widths: [CGFloat] = [1, 1]
    @ViewBuilder var content: Content

    var body: some View {
        EqualHeightActions(spacing: spacing, weights: widths) {
            content.environment(\.fillsActionRow, true)
        }
    }
}

extension EnvironmentValues {
    @Entry var fillsActionRow = false
}

private struct EqualHeightActions: Layout {
    let spacing: CGFloat
    let weights: [CGFloat]

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard !subviews.isEmpty else { return .zero }
        let gap = spacing * CGFloat(subviews.count - 1)
        let naturalWidth = subviews.reduce(gap) { $0 + $1.sizeThatFits(.unspecified).width }
        let width = proposal.width.flatMap { $0.isFinite ? $0 : nil } ?? naturalWidth
        let columns = columnWidths(width, count: subviews.count)
        let height = zip(subviews, columns).map { view, column in
            view.sizeThatFits(ProposedViewSize(width: column, height: nil)).height
        }.max() ?? 0
        return CGSize(width: width, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let columns = columnWidths(bounds.width, count: subviews.count)
        var x = bounds.minX
        for (view, width) in zip(subviews, columns) {
            view.place(at: CGPoint(x: x, y: bounds.minY), anchor: .topLeading,
                       proposal: ProposedViewSize(width: width, height: bounds.height))
            x += width + spacing
        }
    }

    private func columnWidths(_ width: CGFloat, count: Int) -> [CGFloat] {
        let columns = weights.count == count ? weights : Array(repeating: 1, count: count)
        let available = max(0, width - spacing * CGFloat(max(0, count - 1)))
        let total = columns.reduce(0, +)
        return columns.map { available * $0 / total }
    }
}
