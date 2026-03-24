import SwiftUI

struct FloatingAddButton: View {
    var action: () -> Void

    var body: some View {
        Button(action: {
            HapticService.light()
            action()
        }) {
            Image(systemName: "plus")
                .font(.system(size: 22, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 56, height: 56)
                .background(Theme.accent)
                .clipShape(Circle())
                .shadow(color: Theme.accent.opacity(0.35), radius: 8, y: 4)
        }
        .accessibilityLabel("Quick add")
        .accessibilityHint("Opens quick add menu for assignments, life blocks, materials, or courses")
    }
}
