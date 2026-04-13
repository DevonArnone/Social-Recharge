//
//  RandomUser.swift
//  Social Recharge
//
//  Created by Devon Arnone on 4/8/26.
//

import Foundation

private struct RandomUserResponse: Decodable {
    let results: [RandomUser]
}

private struct RandomUser: Decodable {
    let name: Name
    let picture: Picture
    let location: Location

    struct Name: Decodable {
        let first: String
        let last: String
    }
    struct Picture: Decodable {
        let large: String
    }
    struct Location: Decodable {
        let city: String
        let country: String
    }
}

struct RandomUserService {
    func fetchFriends(count: Int = 10) async throws -> [(name: String, photoURL: String, city: String, country: String)] {
        let url = URL(string: "https://randomuser.me/api/?results=\(count)&inc=name,picture,location&noinfo")!
        let (data, _) = try await URLSession.shared.data(from: url)
        let response = try JSONDecoder().decode(RandomUserResponse.self, from: data)
        return response.results.map { user in
            (
                name: "\(user.name.first) \(user.name.last)",
                photoURL: user.picture.large,
                city: user.location.city,
                country: user.location.country
            )
        }
    }
}
