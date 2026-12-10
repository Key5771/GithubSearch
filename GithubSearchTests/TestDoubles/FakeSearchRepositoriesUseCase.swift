//
//  FakeSearchRepositoriesUseCase.swift
//  GithubSearchTests
//
//  Created by 김기현 on 12/10/26.
//

import Foundation
import Testing

@testable import GithubSearch

/// 받은 요청을 기록하고, 미리 정해 둔 응답을 요청 순서대로 즉시 돌려주는 SearchRepositoriesUseCase.
/// - 응답을 정하지 않은 요청은 실패를 기록하고 `CancellationError`로 끝난다 (테스트가 멈추지 않게).
/// - `.suspendUntilCancelled`는 요청 작업이 취소될 때까지 끝나지 않고, 취소되면 `CancellationError`로 끝난다.
final class FakeSearchRepositoriesUseCase: SearchRepositoriesUseCase {
    enum Response {
        case success(GitHubRepoPage)
        case failure(SearchError)
        case suspendUntilCancelled
    }

    struct Request: Equatable {
        let keyword: String
        let page: Int
    }

    private(set) var requests: [Request] = []
    private var responses: [Response] = []

    /// 요청이 들어온 순간(응답 전)에 불린다. 그 시점의 ViewModel 상태를 기록할 때 쓴다
    var onRequest: (@MainActor (Request) -> Void)?

    /// 이후 요청들에 순서대로 돌려줄 응답을 더한다
    func enqueue(_ responses: Response...) {
        self.responses += responses
    }

    func execute(keyword: String, page: Int) async throws -> GitHubRepoPage {
        let request = Request(keyword: keyword, page: page)
        requests.append(request)
        await onRequest?(request)

        guard !responses.isEmpty else {
            Issue.record("응답을 정하지 않은 요청: \(request)")
            throw CancellationError()
        }

        switch responses.removeFirst() {
        case .success(let page):
            return page
        case .failure(let error):
            throw error
        case .suspendUntilCancelled:
            await waitUntilCancelled()
            throw CancellationError()
        }
    }

    /// 현재 작업이 취소될 때까지 기다린다. AsyncStream 반복은 작업이 취소되면 끝난다
    private func waitUntilCancelled() async {
        let (stream, continuation) = AsyncStream<Void>.makeStream()
        defer { continuation.finish() }
        for await _ in stream {}
    }
}
