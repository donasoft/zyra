import SwiftUI

struct BattleWritingLayerView: View {
    @ObservedObject var viewModel: BattleViewModel
    let screenSize: CGSize

    var body: some View {
        WritingPanelControlsView(viewModel: viewModel, screenSize: screenSize)
    }
}
