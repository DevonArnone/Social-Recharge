//
//  AvatarService.swift
//  Social Recharge
//
//  Created by Devon Arnone on 4/16/26.
//


import Foundation

struct AvatarService {
    static func url(for id: UUID) -> URL {
        URL(string: "https://api.dicebear.com/7.x/thumbs/png?seed=\(id.uuidString)")!
    }
}
