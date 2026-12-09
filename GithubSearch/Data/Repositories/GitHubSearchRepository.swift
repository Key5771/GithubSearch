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
        // TODO(구현): client로 GitHubAPI 검색 엔드포인트(q={keyword}, page={page})를 요청한다
        // TODO(구현): DTO를 GitHubRepoPage로 매핑 (avatar_url 해석 불가 → nil, html_url 해석 불가 → 항목 제외)
        GitHubRepoPage(totalCount: 0, items: [])
    }
}
