//
//  GeocodingService.swift
//  Social Recharge
//
//  Created by Devon Arnone on 4/8/26.
//

import Foundation
import CoreLocation

// Using an actor so the coordinate cache stays thread-safe across async contexts.
// Each geocoding call gets its own CLGeocoder instance to avoid "already geocoding" errors.
actor GeocodingService {
    static let shared = GeocodingService()
    private var cache: [String: CLLocationCoordinate2D] = [:]
    private init() {}

    func coordinate(for query: String) async throws -> CLLocationCoordinate2D? {
        if let cached = cache[query] { return cached }

        let geocoder = CLGeocoder()
        let placemarks: [CLPlacemark] = try await withCheckedThrowingContinuation { continuation in
            geocoder.geocodeAddressString(query) { placemarks, error in
                if let error {
                    continuation.resume(throwing: error)
                } else {
                    continuation.resume(returning: placemarks ?? [])
                }
            }
        }

        guard let coord = placemarks.first?.location?.coordinate else { return nil }
        cache[query] = coord
        return coord
    }
}
