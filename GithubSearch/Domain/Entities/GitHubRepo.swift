//
//  GitHubRepo.swift
//  GithubSearch
//
//  Created by 김기현 on 12/9/26.
//

import Foundation

nonisolated struct GitHubRepo: Equatable, Identifiable, Sendable {
    let id: Int
    let name: String          // Title
    let ownerLogin: String    // Description (owner.login)
    let avatarURL: URL?       // Thumbnail (owner.avatar_url)
    let htmlURL: URL          // WebView로 여는 저장소 주소 (html_url)
}
