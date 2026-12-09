//
//  DefaultSearchRepositoriesUseCaseTests.swift
//  GithubSearchTests
//
//  Created by 김기현 on 12/9/26.
//

import Foundation
import Testing

@testable import GithubSearch

struct DefaultSearchRepositoriesUseCaseTests {

    // MARK: - Helpers

    private func repo(_ id: Int) throws -> GitHubRepo {
        try GitHubRepo(
            id: id,
            name: "repo-\(id)",
            ownerLogin: "owner-\(id)",
            avatarURL: URL(string: "https://avatars.example.com/\(id)"),
            htmlURL: #require(URL(string: "https://github.com/owner-\(id)/repo-\(id)"))
        )
    }

    // MARK: - 전달 (계획 4절)

    // 계획 8절 "받은 검색어·페이지를 그대로 Repository에 넘기고 결과를 그대로 돌려준다"
    @Test func execute_passesKeywordAndPageAndReturnsRepositoryPage() async throws {
        let page = GitHubRepoPage(totalCount: 266_714, items: [try repo(1), try repo(2)])
        let repository = StubSearchRepository(result: .success(page))
        let sut = DefaultSearchRepositoriesUseCase(repository: repository)

        let result = try await sut.execute(keyword: "swift ui", page: 3)

        #expect(repository.requests == [StubSearchRepository.Request(keyword: "swift ui", page: 3)])
        #expect(result == page)
    }

    // MARK: - 오류 (계획 4절 오류 매핑)

    // 계획 8절 "Repository의 SearchError를 그대로 던진다"
    @Test(arguments: [
        SearchError.network,
        .rateLimited,
        .server(statusCode: 500),
        .decoding,
    ])
    func execute_whenRepositoryThrowsSearchError_rethrowsSameError(error: SearchError) async {
        let repository = StubSearchRepository(result: .failure(error))
        let sut = DefaultSearchRepositoriesUseCase(repository: repository)

        await #expect(throws: error) {
            _ = try await sut.execute(keyword: "swift", page: 1)
        }
    }

    // 계획 8절 "Repository의 취소(CancellationError)를 SearchError로 바꾸지 않고 그대로 전파한다"
    @Test func execute_whenRepositoryIsCancelled_propagatesCancellationError() async {
        let repository = StubSearchRepository(result: .failure(CancellationError()))
        let sut = DefaultSearchRepositoriesUseCase(repository: repository)

        await #expect(throws: CancellationError.self) {
            _ = try await sut.execute(keyword: "swift", page: 1)
        }
    }
}
