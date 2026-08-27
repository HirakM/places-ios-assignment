import Foundation

/// Minimal networking surface so services do not depend on `URLSession` directly.
protocol HTTPClient: Sendable {
    func data(from url: URL) async throws -> (Data, URLResponse)
}

extension URLSession: HTTPClient {}
