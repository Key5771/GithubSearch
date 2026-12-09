//
//  GitHubSearchRepository.swift
//  GithubSearch
//
//  Created by 김기현 on 12/9/26.
//

import Foundation

/// GitHub 저장소 검색으로 `SearchRepository`를 구현한다 (계획 4절 Data)
/// 요청은 `GitHubAPIClient`가 실행하고, 여기서는 응답을 Domain으로 매핑한다
nonisolated final class GitHubSearchRepository: SearchRepository {
    private let client: GitHubAPIClient

    init(client: GitHubAPIClient) {
        self.client = client
    }

    func search(keyword: String, page: Int) async throws -> GitHubRepoPage {
        let response: SearchRepositoriesResponseDTO = try await client.request(
            .searchRepositories(keyword: keyword, page: page)
        )
        return GitHubRepoPage(
            totalCount: response.totalCount,
            items: response.items.compactMap { makeRepo($0) }
        )
    }
    
    /// DTO → Domain (계획 4절 응답 매핑)
    /// html_url을 해석할 수 없으면 웹 화면을 열 수 없으므로 항목을 제외하고(nil),
    /// avatar_url을 해석할 수 없으면 썸네일만 자리 표시로 둔다(avatarURL == nil)
    private func makeRepo(_ dto: GitHubRepoDTO) -> GitHubRepo? {
        guard let htmlURL = webURL(from: dto.htmlURL) else {
            return nil
        }

        return GitHubRepo(
            id: dto.id,
            name: dto.name,
            ownerLogin: dto.owner.login,
            avatarURL: webURL(from: dto.owner.avatarURL),
            htmlURL: htmlURL
        )
    }

    /// http·https scheme과 host가 있는 절대 URL만 인정한다 (계획 4절 "URL이다"의 기준)
    /// iOS 17 이상의 `URL(string:)`은 잘못된 문자를 인코딩해 nil을 거의 돌려주지 않으므로 scheme·host까지 확인한다
    private func webURL(from string: String?) -> URL? {
        guard let string, let url = URL(string: string) else {
            return nil
        }

        guard let scheme = url.scheme?.lowercased(), scheme == "http" || scheme == "https" else {
            return nil
        }

        guard let host = url.host(), !host.isEmpty else {
            return nil
        }

        return url
    }
}
