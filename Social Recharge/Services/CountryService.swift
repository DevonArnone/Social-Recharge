//
//  CountryService.swift
//  Social Recharge
//
//  Created by Devon Arnone on 4/8/26.
//

import Foundation

struct CountryInfo {
    let name: String
    let flag: String   // Unicode emoji flag, e.g. "🇺🇸"
}

enum CountryError: Error {
    case notFound
}

// Uses RestCountries (free, no API key needed)
actor CountryService {
    static let shared = CountryService()
    private var cache: [String: CountryInfo] = [:]
    private init() {}

    func info(for country: String) async throws -> CountryInfo {
        let key = country.lowercased()
        if let cached = cache[key] { return cached }

        let encoded = country.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? country
        let url = URL(string: "https://restcountries.com/v3.1/name/\(encoded)?fields=name,flag")!
        let (data, _) = try await URLSession.shared.data(from: url)
        let results = try JSONDecoder().decode([CountryResult].self, from: data)
        guard let first = results.first else { throw CountryError.notFound }
        let info = CountryInfo(name: first.name.common, flag: first.flag)
        cache[key] = info
        return info
    }
}

// MARK: - Decodable models

private struct CountryResult: Decodable {
    let name: CountryName
    let flag: String

    struct CountryName: Decodable {
        let common: String
    }
}
