import SwiftUI

extension View {
    func holdProducts(of wallId: UUID) -> some View {
        modifier(HoldProductsModifier(wallId: wallId))
    }
}
