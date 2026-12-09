//
//  DefaultSearchRepositoriesUseCase.swift
//  GithubSearch
//
//  Created by 김기현 on 12/9/26.
//

import Foundation

/// `SearchRepository`의 결과와 오류를 그대로 전달한다 (계획 4절)
nonisolated final class DefaultSearchRepositoriesUseCase: SearchRepositoriesUseCase {
    private let repository: SearchRepository

    init(repository: SearchRepository) {
        self.repository = repository
    }

    func execute(keyword: String, page: Int) async throws -> GitHubRepoPage {
        try await repository.search(keyword: keyword, page: page)
    }
}
