import SwiftUI

struct BrandMark: View {
    var size: CGFloat = 36

    var body: some View {
        if let image = ApplicationIcon.image {
            // The 824 pt tile sits inside a 1024 pt Dock canvas. Reserve only
            // the visible tile in the header so its margins don't add spacing.
            let canvas = size * 1024 / 824
            Image(nsImage: image)
                .renderingMode(.original)
                .resizable()
                .interpolation(.high)
                .frame(width: canvas, height: canvas)
                .frame(width: size, height: size)
                .accessibilityHidden(true)
        }
    }
}
