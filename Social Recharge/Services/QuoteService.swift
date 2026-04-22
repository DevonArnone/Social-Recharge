//
//  QuoteService.swift
//  Social Recharge
//
//  Created by Devon Arnone on 4/16/26.
//

import Foundation

struct Quote {
    let text: String
    let author: String
}

enum QuoteError: Error {
    case empty
}

struct QuoteService {
    static func fetchRandom() async throws -> Quote {
        let url = URL(string: "https://zenquotes.io/api/random")!
        let (data, _) = try await URLSession.shared.data(from: url)
        let results = try JSONDecoder().decode([QuoteResult].self, from: data)
        guard let first = results.first else { throw QuoteError.empty }
        return Quote(text: first.q, author: first.a)
    }
}

private struct QuoteResult: Decodable {
    let q: String
    let a: String
}
