//
//  WeatherService.swift
//  Social Recharge
//
//  Created by Devon Arnone on 4/8/26.
//

import Foundation
import CoreLocation

struct WeatherData {
    let temperature: Int
    let description: String
    let symbolName: String
}

// Uses Open-Meteo (free, no API key needed)
struct WeatherService {
    static func weather(at coordinate: CLLocationCoordinate2D) async throws -> WeatherData {
        let lat = coordinate.latitude
        let lon = coordinate.longitude
        let urlStr = "https://api.open-meteo.com/v1/forecast?latitude=\(lat)&longitude=\(lon)&current=temperature_2m,weather_code&temperature_unit=fahrenheit&timezone=auto"
        let url = URL(string: urlStr)!
        let (data, _) = try await URLSession.shared.data(from: url)
        let response = try JSONDecoder().decode(OpenMeteoResponse.self, from: data)
        let (symbol, desc) = wmoInfo(for: response.current.weatherCode)
        return WeatherData(
            temperature: Int(response.current.temperature2m.rounded()),
            description: desc,
            symbolName: symbol
        )
    }

    // WMO weather interpretation codes → SF Symbol + readable description
    private static func wmoInfo(for code: Int) -> (symbol: String, description: String) {
        switch code {
        case 0:          return ("sun.max.fill",           "Clear sky")
        case 1, 2, 3:   return ("cloud.sun.fill",         "Partly cloudy")
        case 45, 48:    return ("cloud.fog.fill",          "Foggy")
        case 51, 53, 55: return ("cloud.drizzle.fill",    "Drizzle")
        case 61, 63, 65: return ("cloud.rain.fill",       "Rain")
        case 71, 73, 75: return ("cloud.snow.fill",       "Snow")
        case 80, 81, 82: return ("cloud.heavyrain.fill",  "Heavy rain")
        case 95:         return ("cloud.bolt.fill",        "Thunderstorm")
        default:         return ("cloud.fill",             "Cloudy")
        }
    }
}

// MARK: - Decodable models

private struct OpenMeteoResponse: Decodable {
    let current: CurrentWeather

    struct CurrentWeather: Decodable {
        let temperature2m: Double
        let weatherCode: Int

        enum CodingKeys: String, CodingKey {
            case temperature2m = "temperature_2m"
            case weatherCode   = "weather_code"
        }
    }
}
