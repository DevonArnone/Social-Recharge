//
//  CountryService.swift
//  Social Recharge
//
//  Created by Devon Arnone on 4/16/26.
//

import Foundation

struct CountryInfo {
    let name: String
    let flag: String
    let region: String
    let timezone: String?
}

enum CountryError: Error {
    case notFound
    case invalidCode
}

actor CountryService {
    static let shared = CountryService()
    private var cache: [String: CountryInfo] = [:]
    private init() {}

    func info(code: String) async throws -> CountryInfo {
        guard code.count == 2 else { throw CountryError.invalidCode }
        let key = code.uppercased()
        if let cached = cache[key] { return cached }

        let url = URL(string: "https://restcountries.com/v3.1/alpha/\(key)?fields=name,flag,region,timezones")!
        let (data, _) = try await URLSession.shared.data(from: url)
        let result = try JSONDecoder().decode(CountryResult.self, from: data)
        let info = CountryInfo(
            name: result.name.common,
            flag: result.flag,
            region: result.region,
            timezone: result.timezones.first
        )
        cache[key] = info
        return info
    }
}

private struct CountryResult: Decodable {
    let name: CountryName
    let flag: String
    let region: String
    let timezones: [String]

    struct CountryName: Decodable {
        let common: String
    }
}
