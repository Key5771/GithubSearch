//
//  StubSearchRepository.swift
//  GithubSearchTests
//
//  Created by 김기현 on 12/9/26.
//

import Foundation

@testable import GithubSearch

/// 정해 둔 결과(성공 또는 오류)를 돌려주고, 받은 요청을 기록하는 SearchRepository.
final class StubSearchRepository: SearchRepository {
    struct Request: Equatable {
        let keyword: String
        let page: Int
    }

    private let result: Result<GitHubRepoPage, Error>
    private(set) var requests: [Request] = []

    init(result: Result<GitHubRepoPage, Error>) {
        self.result = result
    }

    func search(keyword: String, page: Int) async throws -> GitHubRepoPage {
        requests.append(Request(keyword: keyword, page: page))
        return try result.get()
    }
}
