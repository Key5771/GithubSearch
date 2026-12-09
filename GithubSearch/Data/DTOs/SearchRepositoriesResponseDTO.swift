//
//  SearchRepositoriesResponseDTO.swift
//  GithubSearch
//
//  Created by 김기현 on 12/9/26.
//

import Foundation

/// `GET /search/repositories` 응답 (계획 4절 응답 매핑). Data 밖으로 나가지 않는다
nonisolated struct SearchRepositoriesResponseDTO: Decodable, Sendable {
    let totalCount: Int
    let items: [GitHubRepoDTO]

    private enum CodingKeys: String, CodingKey {
        case totalCount = "total_count"
        case items
    }
}

/// 응답의 저장소 항목
/// URL 필드는 `String`으로 받는다. 해석은 Domain으로 바꿀 때 `URL(string:)`으로 한다 (.claude/rules/dto-decoding.md)
nonisolated struct GitHubRepoDTO: Decodable, Sendable {
    let id: Int
    let name: String
    let owner: GitHubOwnerDTO
    /// 키가 없거나 `null`이어도 응답 전체가 실패하지 않게 옵셔널로 받는다. 해석할 수 없으면 그 항목을 제외한다
    let htmlURL: String?

    private enum CodingKeys: String, CodingKey {
        case id
        case name
        case owner
        case htmlURL = "html_url"
    }
}

/// 저장소 소유자
nonisolated struct GitHubOwnerDTO: Decodable, Sendable {
    let login: String
    /// 키가 없거나 `null`이면 nil. 해석할 수 없으면 `avatarURL == nil` (썸네일 자리 표시)
    let avatarURL: String?

    private enum CodingKeys: String, CodingKey {
        case login
        case avatarURL = "avatar_url"
    }
}
