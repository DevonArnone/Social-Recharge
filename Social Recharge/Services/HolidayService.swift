//
//  AvatarService.swift
//  Social Recharge
//
//  Created by Devon Arnone on 4/16/26.
//

import Foundation

struct Holiday {
    let name: String
    let date: Date
    var daysUntil: Int {
        Calendar.current.dateComponents([.day], from: .now, to: date).day ?? 0
    }
}

struct HolidayService {
    static func upcomingHolidays(countryCode: String, limit: Int = 3) async throws -> [Holiday] {
        guard countryCode.count == 2 else { return [] }
        let code = countryCode.uppercased()
        let url = URL(string: "https://date.nager.at/api/v3/NextPublicHolidays/\(code)")!
        let (data, _) = try await URLSession.shared.data(from: url)
        let results = try JSONDecoder().decode([HolidayResult].self, from: data)

        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        formatter.timeZone = TimeZone(identifier: "UTC")

        return results.prefix(limit).compactMap { result in
            guard let date = formatter.date(from: result.date) else { return nil }
            return Holiday(name: result.localName, date: date)
        }
    }
}

private struct HolidayResult: Decodable {
    let date: String
    let localName: String
}
