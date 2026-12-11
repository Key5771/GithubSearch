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
            .resizable()
            .frame(width: 40, height: 40)
            .clipShape(RoundedRectangle(cornerRadius: 8))
    }

    private var thumbnailPlaceholder: some View {
        RoundedRectangle(cornerRadius: 8)
            .fill(Color.secondary.opacity(0.2))
            .frame(width: 40, height: 40)
    }
}
