//
//  SearchResultRepoRow.swift
//  GithubSearch
//
//  Created by 김기현 on 12/11/26.
//

import SwiftUI

import Kingfisher

struct SearchResultRepoRow: View {
    let repo: GitHubRepo

    @Environment(\.displayScale) private var displayScale
    /// 썸네일 표시 크기(포인트). 원본 아바타를 이 크기에 맞춰 줄여 디코딩·캐시한다
    private let thumbnailSize: CGFloat = 40

    var body: some View {
        HStack(spacing: 12) {
            thumbnail(for: repo.avatarURL)

            VStack(alignment: .leading, spacing: 2) {
                Text(repo.name)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(.primary)
                Text(repo.ownerLogin)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
    }
    
    private func thumbnail(for avatarURL: URL?) -> some View {
        KFImage(avatarURL)
            .placeholder { thumbnailPlaceholder }
            .downsampling(size: CGSize(width: thumbnailSize, height: thumbnailSize))
            .scaleFactor(displayScale)
            .resizable()
            .frame(width: thumbnailSize, height: thumbnailSize)
            .clipShape(RoundedRectangle(cornerRadius: 8))
    }

    private var thumbnailPlaceholder: some View {
        RoundedRectangle(cornerRadius: 8)
            .fill(Color.secondary.opacity(0.2))
            .frame(width: thumbnailSize, height: thumbnailSize)
    }
}
