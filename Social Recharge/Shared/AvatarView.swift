//
//  AvatarView.swift
//  Social Recharge
//
//  Created by Devon Arnone on 4/15/26.
//


import SwiftUI

struct AvatarView: View {
    private let id: UUID
    private let name: String
    private let photoData: Data?
    private let photoURL: String?
    private let size: CGFloat

    init(friend: Friend, size: CGFloat) {
        self.id = friend.id
        self.name = friend.name
        self.photoData = friend.photoData
        self.photoURL = friend.photoURL
        self.size = size
    }

    var body: some View {
        avatarContent
            .frame(width: size, height: size)
            .clipShape(Circle())
    }

    @ViewBuilder
    private var avatarContent: some View {
        if let data = photoData, let uiImage = UIImage(data: data) {
            Image(uiImage: uiImage)
                .resizable()
                .scaledToFill()
        } else {
            let url = photoURL.flatMap(URL.init) ?? AvatarService.url(for: id)
            AsyncImage(url: url) { phase in
                switch phase {
                case .success(let image):
                    image.resizable().scaledToFill()
                default:
                    initialsPlaceholder
                }
            }
        }
    }

    private var initialsPlaceholder: some View {
        Circle()
            .fill(Color.orange.opacity(0.15))
            .overlay(
                Text(name.prefix(1).uppercased())
                    .font(.system(size: size * 0.38, weight: .semibold))
                    .foregroundStyle(.orange)
            )
    }
}
