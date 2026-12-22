import Foundation
import SuperwallKit

public final class MonetizationManager {
    public static let shared = MonetizationManager()
    public private(set) var isConfigured = false

    public init() {}

    /// Configura SuperwallKit con tu clave pública de API (no uses claves reales en el repositorio).
    @discardableResult
    public func configure(apiKey: String) -> Bool {
        let trimmed = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !isConfigured else { return isConfigured }

        Superwall.configure(apiKey: trimmed)
        isConfigured = true
        return true
    }

    /// Registra un *placement* en Superwall para evaluar si corresponde mostrar un *paywall*.
    public func registerPlacement(
        _ placement: String,
        feature: (() -> Void)? = nil
    ) {
        guard isConfigured else {
            feature?()
            return
        }

        Superwall.shared.register(placement: placement) {
            feature?()
        }
    }
}
