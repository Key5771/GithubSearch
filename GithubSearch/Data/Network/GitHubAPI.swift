//
//  GitHubAPI.swift
//  GithubSearch
//
//  Created by 김기현 on 12/9/26.
//

import Foundation

/// GitHub API 엔드포인트 정의 (계획 4절 Data). API가 늘면 케이스를 추가한다
nonisolated enum GitHubAPI {
    /// `GET https://api.github.com/search/repositories?q={keyword}&page={page}`
    case searchRepositories(keyword: String, page: Int)

    // TODO(구현): 엔드포인트별 주소(경로)·HTTP 메서드·쿼리 파라미터 (검색은 q, page만)
}
