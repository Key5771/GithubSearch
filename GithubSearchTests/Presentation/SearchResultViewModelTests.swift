//
//  SearchResultViewModelTests.swift
//  GithubSearchTests
//
//  Created by 김기현 on 12/10/26.
//

import Foundation
import Testing

@testable import GithubSearch

/// 테스트 방식
/// - Fake는 미리 정한 응답을 즉시 돌려준다.
/// - `run`은 동작을 보낸 뒤 ViewModel의 요청 작업(`task`)이 끝날 때까지 기다린다. 작업이 없으면 바로 돌아오므로 구현이 비어 있으면 즉시 실패한다.
/// - `send` 직후(작업이 실행되기 전)의 상태는 `send`가 바로 바꾼 상태다.
@MainActor
@Suite(.timeLimit(.minutes(1)))
struct SearchResultViewModelTests {

    private let keyword = "swift"

    // MARK: - Helpers

    private func makeSUT() -> (sut: SearchResultViewModel, useCase: FakeSearchRepositoriesUseCase) {
        let useCase = FakeSearchRepositoriesUseCase()
        let sut = SearchResultViewModel(keyword: keyword, useCase: useCase)
        return (sut, useCase)
    }

    private func repo(_ id: Int) -> GitHubRepo {
        GitHubRepo(
            id: id,
            name: "repo\(id)",
            ownerLogin: "owner\(id)",
            avatarURL: nil,
            htmlURL: URL(string: "https://github.com/owner\(id)/repo\(id)")!
        )
    }

    private func page(_ ids: [Int], total: Int) -> GitHubRepoPage {
        GitHubRepoPage(totalCount: total, items: ids.map(repo))
    }

    private func request(page: Int) -> FakeSearchRepositoriesUseCase.Request {
        .init(keyword: keyword, page: page)
    }

    /// ViewModel의 요청 작업이 모두 끝날 때까지 기다린다.
    /// 작업이 끝난 뒤 새 작업이 시작됐으면(P8a 자동 요청 등) 그것도 기다린다
    private func waitForTasks(_ sut: SearchResultViewModel) async {
        while let task = sut.task {
            await task.value
            if sut.task == task { return }
        }
    }

    /// 동작을 보내고 요청 작업이 끝날 때까지 기다린다
    private func run(_ sut: SearchResultViewModel, _ action: SearchResultViewModel.Action) async {
        sut.send(action)
        await waitForTasks(sut)
    }

    /// Given: 1페이지(id 1...30, total)를 받아 `.loaded`, `.idle`인 상태
    private func loadFirstPage(
        _ sut: SearchResultViewModel,
        _ useCase: FakeSearchRepositoriesUseCase,
        total: Int = 100
    ) async throws {
        useCase.enqueue(.success(page(Array(1...30), total: total)))
        await run(sut, .onAppear)
        try #require(sut.state.phase == .loaded, "1페이지가 표시되지 않음")
        try #require(sut.state.items.count == 30, "1페이지가 표시되지 않음")
        try #require(sut.state.nextPageState == .idle, "1페이지 뒤 다음 페이지를 요청할 수 있는 상태가 아님")
    }

    /// 마지막 항목이 나타남
    private func lastItemAppeared(_ sut: SearchResultViewModel) throws -> SearchResultViewModel.Action {
        .itemAppeared(try #require(sut.state.items.last))
    }

    // MARK: - 생성 직후·첫 페이지 전 (P0)

    // AC2-03, AC2-10, 계획 8절 "생성 직후 .loading, .idle, items 비어 있음, totalCount == 0이고,
    // .loaded 전에는 항목 표시가 있어도 다음 페이지를 요청하지 않는다" (P0)
    @Test func init_isLoadingIdleEmpty_andItemAppearedWhileLoadingRequestsNothing() async {
        let (sut, useCase) = makeSUT()

        #expect(sut.state.phase == .loading)
        #expect(sut.state.nextPageState == .idle)
        #expect(sut.state.items.isEmpty)
        #expect(sut.state.totalCount == 0)

        useCase.enqueue(.success(page(Array(1...30), total: 100)))
        sut.send(.onAppear)
        sut.send(.itemAppeared(repo(1)))   // 1페이지 응답 전
        await waitForTasks(sut)

        #expect(useCase.requests == [request(page: 1)])
    }

    // AC2-10: 첫 페이지 실패 상태에서 항목 표시가 있어도 다음 페이지를 요청하지 않는다 (P0)
    @Test func itemAppeared_whenFirstPageFailed_requestsNothing() async throws {
        let (sut, useCase) = makeSUT()
        useCase.enqueue(.failure(.network))
        await run(sut, .onAppear)
        try #require(sut.state.phase == .failed(.network))

        await run(sut, .itemAppeared(repo(1)))

        #expect(useCase.requests == [request(page: 1)])
        #expect(sut.state.nextPageState == .idle)
    }

    // MARK: - 첫 페이지 (P1~P4)

    // AC2-03, 계획 8절 "표시 시 .loading이고 1페이지를 요청한다" (P1)
    @Test func onAppear_requestsPage1WithKeywordWhileLoading() async {
        let (sut, useCase) = makeSUT()
        var phaseAtRequest: SearchResultPhase?
        useCase.onRequest = { _ in phaseAtRequest = sut.state.phase }
        useCase.enqueue(.success(page(Array(1...30), total: 100)))

        await run(sut, .onAppear)

        #expect(useCase.requests == [request(page: 1)])
        #expect(phaseAtRequest == .loading)
    }

    // AC2-17, 계획 8절 "표시가 두 번 일어나도 1페이지 요청은 한 번이고 상태가 유지된다" (P1)
    @Test func onAppear_againAfterLoaded_doesNotRequestAndKeepsState() async throws {
        let (sut, useCase) = makeSUT()
        try await loadFirstPage(sut, useCase)
        let loadedState = sut.state

        await run(sut, .onAppear)

        #expect(useCase.requests == [request(page: 1)])
        #expect(sut.state == loadedState)
    }

    // AC2-17: 첫 페이지 요청 중에 다시 표시되어도 요청은 한 번이다 (P1)
    @Test func onAppear_againWhileLoading_requestsPage1Once() async {
        let (sut, useCase) = makeSUT()
        useCase.enqueue(.success(page(Array(1...30), total: 100)))

        sut.send(.onAppear)
        sut.send(.onAppear)
        await waitForTasks(sut)

        #expect(useCase.requests == [request(page: 1)])
        #expect(sut.state.phase == .loaded)
    }

    // AC2-01, 계획 8절 "1페이지 성공 시 .loaded, items, totalCount" (P2)
    @Test func firstPageSuccess_isLoadedWithItemsAndTotalCount() async {
        let (sut, useCase) = makeSUT()
        useCase.enqueue(.success(page(Array(1...30), total: 100)))

        await run(sut, .onAppear)

        #expect(sut.state.phase == .loaded)
        #expect(sut.state.items == (1...30).map(repo))
        #expect(sut.state.totalCount == 100)
        #expect(sut.state.nextPageState == .idle)
    }

    // AC2-11, 계획 8절 "결과 0개 시 .empty, .exhausted" (P3)
    @Test func firstPageTotalCountZero_isEmptyAndExhausted() async {
        let (sut, useCase) = makeSUT()
        useCase.enqueue(.success(page([], total: 0)))

        await run(sut, .onAppear)

        #expect(sut.state.phase == .empty)
        #expect(sut.state.nextPageState == .exhausted)
        #expect(sut.state.items.isEmpty)
        #expect(useCase.requests == [request(page: 1)])
    }

    // AC2-23, 계획 8절 "total_count가 0보다 커도 1페이지 items가 비어 있으면 .empty, .exhausted" (P3)
    @Test func firstPageItemsEmptyWithPositiveTotalCount_isEmptyAndExhausted() async {
        let (sut, useCase) = makeSUT()
        useCase.enqueue(.success(page([], total: 5)))

        await run(sut, .onAppear)

        #expect(sut.state.phase == .empty)
        #expect(sut.state.nextPageState == .exhausted)
        #expect(useCase.requests == [request(page: 1)])
    }

    // AC2-12, 계획 8절 "totalCount가 30 이하이면 1페이지 성공 뒤 .exhausted이고,
    // 항목이 나타나도 다음 페이지를 요청하지 않는다" (P8)
    @Test(arguments: [5, 30])
    func firstPageTotalCountUpTo30_isExhaustedAndRequestsNothing(total: Int) async throws {
        let (sut, useCase) = makeSUT()
        useCase.enqueue(.success(page(Array(1...total), total: total)))
        await run(sut, .onAppear)
        try #require(sut.state.phase == .loaded)
        #expect(sut.state.nextPageState == .exhausted)

        await run(sut, try lastItemAppeared(sut))

        #expect(useCase.requests == [request(page: 1)])
        #expect(sut.state.nextPageState == .exhausted)
    }

    // AC2-24, AC2-25, AC2-26, 계획 8절 "1페이지 실패 시 .failed이고 items가 비어 있다,
    // 다시 시도 후 성공하면 .loaded" (P4)
    @Test(arguments: [SearchError.network, .rateLimited, .server(statusCode: 500), .decoding])
    func firstPageFailure_isFailedWithEmptyItems_andRetrySucceeds(error: SearchError) async {
        let (sut, useCase) = makeSUT()
        useCase.enqueue(.failure(error), .success(page(Array(1...30), total: 100)))

        await run(sut, .onAppear)
        #expect(sut.state.phase == .failed(error))
        #expect(sut.state.items.isEmpty)

        sut.send(.retry)
        #expect(sut.state.phase == .loading)
        await waitForTasks(sut)

        #expect(useCase.requests == [request(page: 1), request(page: 1)])
        #expect(sut.state.phase == .loaded)
        #expect(sut.state.items == (1...30).map(repo))
        #expect(sut.state.totalCount == 100)
    }

    // AC2-28, 계획 8절 "실패 상태가 아닐 때 첫 페이지·다음 페이지 다시 시도는 요청을 만들지 않는다" (P4, P9)
    @Test func retryAndRetryNextPage_whileFirstPageLoading_requestNothing() async {
        let (sut, useCase) = makeSUT()
        useCase.enqueue(.success(page(Array(1...30), total: 100)))

        sut.send(.onAppear)
        sut.send(.retry)
        sut.send(.retryNextPage)
        await waitForTasks(sut)

        #expect(useCase.requests == [request(page: 1)])
        #expect(sut.state.phase == .loaded)
    }

    // AC2-28: 1페이지 표시 중(.loaded, .idle)에도 다시 시도는 요청을 만들지 않는다 (P4, P9)
    @Test func retryAndRetryNextPage_whenLoadedAndIdle_requestNothing() async throws {
        let (sut, useCase) = makeSUT()
        try await loadFirstPage(sut, useCase)

        await run(sut, .retry)
        await run(sut, .retryNextPage)

        #expect(useCase.requests == [request(page: 1)])
        #expect(sut.state.phase == .loaded)
        #expect(sut.state.nextPageState == .idle)
    }

    // AC2-28: 다음 페이지 요청 중에도 다시 시도는 요청을 만들지 않는다 (P4, P9)
    @Test func retryAndRetryNextPage_whileNextPageLoading_requestNothing() async throws {
        let (sut, useCase) = makeSUT()
        try await loadFirstPage(sut, useCase)
        useCase.enqueue(.success(page(Array(31...60), total: 100)))

        sut.send(try lastItemAppeared(sut))
        sut.send(.retry)
        sut.send(.retryNextPage)
        await waitForTasks(sut)

        #expect(useCase.requests == [request(page: 1), request(page: 2)])
    }

    // MARK: - 다음 페이지 요청 시점 (P5, P6)

    // AC2-05, 계획 8절 "목록 길이 n일 때 인덱스 n-10 항목이 나타나면 다음 페이지를 요청한다" (P5)
    @Test func itemAtIndexNMinus10_requestsNextPageAndIsLoading() async throws {
        let (sut, useCase) = makeSUT()
        try await loadFirstPage(sut, useCase)
        useCase.enqueue(.success(page(Array(31...60), total: 100)))

        sut.send(.itemAppeared(sut.state.items[20]))   // n = 30, 인덱스 20 = n-10
        #expect(sut.state.nextPageState == .loading)
        await waitForTasks(sut)

        #expect(useCase.requests == [request(page: 1), request(page: 2)])
    }

    // AC2-08, 계획 8절 "인덱스 n-11 항목이 나타나면 요청하지 않는다" (P5)
    @Test func itemAtIndexNMinus11_requestsNothing() async throws {
        let (sut, useCase) = makeSUT()
        try await loadFirstPage(sut, useCase)

        await run(sut, .itemAppeared(sut.state.items[19]))   // n = 30, 인덱스 19 = n-11

        #expect(useCase.requests == [request(page: 1)])
        #expect(sut.state.nextPageState == .idle)
    }

    // AC2-09, 계획 8절 "요청 중 항목이 더 나타나도 요청은 한 번이다" (P6)
    @Test func itemsAppearingWhileNextPageLoading_requestOnce() async throws {
        let (sut, useCase) = makeSUT()
        try await loadFirstPage(sut, useCase)
        useCase.enqueue(.success(page(Array(31...60), total: 100)))

        for index in 20..<30 {
            sut.send(.itemAppeared(sut.state.items[index]))   // 첫 동작이 요청을 시작한 뒤, 응답 전에 나머지가 나타남
        }
        await waitForTasks(sut)

        #expect(useCase.requests == [request(page: 1), request(page: 2)])
    }

    // MARK: - 다음 페이지 도착 (P7, P8)

    // AC2-06, AC2-15, 계획 8절 "다음 페이지 성공 시 뒤에 붙고 중복 id는 빠진다, totalCount 갱신" (P7)
    @Test func nextPageSuccess_appendsWithoutDuplicateIds_andUpdatesTotalCount() async throws {
        let (sut, useCase) = makeSUT()
        try await loadFirstPage(sut, useCase, total: 100)
        useCase.enqueue(.success(page([30] + Array(31...59), total: 120)))   // id 30은 이미 목록에 있음

        await run(sut, try lastItemAppeared(sut))

        #expect(sut.state.items == (1...59).map(repo))
        #expect(sut.state.totalCount == 120)
        #expect(sut.state.phase == .loaded)
        #expect(sut.state.nextPageState == .idle)
    }

    // AC2-06, 계획 8절 "성공한 페이지 수 × 30이 totalCount에 닿으면 .exhausted이고 더 요청하지 않는다" (P8)
    @Test func successfulPagesTimesPageSizeReachingTotalCount_isExhausted() async throws {
        let (sut, useCase) = makeSUT()
        try await loadFirstPage(sut, useCase, total: 60)
        useCase.enqueue(.success(page(Array(31...60), total: 60)))

        await run(sut, try lastItemAppeared(sut))
        #expect(sut.state.nextPageState == .exhausted)

        await run(sut, try lastItemAppeared(sut))

        #expect(useCase.requests == [request(page: 1), request(page: 2)])
        #expect(sut.state.items.count == 60)
    }

    // AC2-14, 계획 8절 "빈 페이지가 오면 .exhausted이고 더 요청하지 않는다" (P8)
    @Test func emptyNextPage_isExhaustedAndRequestsNothing() async throws {
        let (sut, useCase) = makeSUT()
        try await loadFirstPage(sut, useCase, total: 100)
        useCase.enqueue(.success(page([], total: 100)))

        await run(sut, try lastItemAppeared(sut))
        #expect(sut.state.nextPageState == .exhausted)

        await run(sut, try lastItemAppeared(sut))

        #expect(useCase.requests == [request(page: 1), request(page: 2)])
        #expect(sut.state.items == (1...30).map(repo))
    }

    // AC2-13, 계획 8절 "성공한 페이지 수 × 30이 1000에 닿으면 .exhausted",
    // "totalCount가 1000을 넘고 일부 항목이 걸러지거나 중복으로 빠져도 34페이지 성공 후 .exhausted이고
    // 35페이지를 요청하지 않는다" (P8)
    @Test func over1000Results_withFilteredAndDuplicateItems_isExhaustedAfterPage34() async throws {
        let (sut, useCase) = makeSUT()
        let total = 5000

        for pageNumber in 1...34 {
            // 걸러져 28개만 오고, 2페이지부터는 직전 페이지의 첫 id가 중복으로 섞인다
            let start = pageNumber * 100
            var ids = Array(start..<(start + 28))
            if pageNumber > 1 {
                ids.append((pageNumber - 1) * 100)
            }
            useCase.enqueue(.success(page(ids, total: total)))

            if pageNumber == 1 {
                await run(sut, .onAppear)
            } else {
                try #require(sut.state.nextPageState == .idle, "페이지 \(pageNumber) 요청 전")
                await run(sut, try lastItemAppeared(sut))
            }
            try #require(sut.state.items.count == pageNumber * 28, "페이지 \(pageNumber) 뒤 항목 수")
        }

        #expect(sut.state.nextPageState == .exhausted)
        await run(sut, try lastItemAppeared(sut))

        #expect(useCase.requests == (1...34).map { request(page: $0) })
    }

    // MARK: - 모두 중복인 페이지 (P8a)

    // AC2-16, 계획 8절 "받은 페이지가 모두 중복이면 항목 표시 없이 바로 다음 페이지를 요청하고
    // 그동안 .loading이다, 그 요청이 실패하면 .failed" (P8a)
    @Test func allDuplicateNextPage_requestsFollowingPageImmediately_andFailureIsFailed() async throws {
        let (sut, useCase) = makeSUT()
        try await loadFirstPage(sut, useCase, total: 100)
        var nextPageStateAtPage3: NextPageState?
        useCase.onRequest = { request in
            if request.page == 3 { nextPageStateAtPage3 = sut.state.nextPageState }
        }
        useCase.enqueue(
            .success(page(Array(1...30), total: 100)),   // 2페이지: 모두 이미 목록에 있음
            .failure(.network)                            // 3페이지
        )

        await run(sut, try lastItemAppeared(sut))   // 2페이지를 요청하는 항목 표시는 한 번뿐

        #expect(useCase.requests == [request(page: 1), request(page: 2), request(page: 3)])
        #expect(nextPageStateAtPage3 == .loading)
        #expect(sut.state.nextPageState == .failed(.network))
        #expect(sut.state.items == (1...30).map(repo))
    }

    // MARK: - 다음 페이지 실패 (P9)

    // AC2-27, 계획 8절 "다음 페이지 실패 시 .failed, items 유지, 자동 재요청 없음,
    // 다시 시도 시 같은 페이지 요청" (P9)
    @Test func nextPageFailure_keepsItems_noAutoRetry_andRetryRequestsSamePage() async throws {
        let (sut, useCase) = makeSUT()
        try await loadFirstPage(sut, useCase, total: 100)
        useCase.enqueue(.failure(.rateLimited), .success(page(Array(31...60), total: 100)))

        await run(sut, try lastItemAppeared(sut))
        #expect(sut.state.nextPageState == .failed(.rateLimited))
        #expect(sut.state.items == (1...30).map(repo))
        #expect(sut.state.phase == .loaded)

        await run(sut, try lastItemAppeared(sut))
        #expect(useCase.requests == [request(page: 1), request(page: 2)])

        sut.send(.retryNextPage)
        #expect(sut.state.nextPageState == .loading)
        await waitForTasks(sut)

        #expect(useCase.requests == [request(page: 1), request(page: 2), request(page: 2)])
        #expect(sut.state.items == (1...60).map(repo))
        #expect(sut.state.nextPageState == .idle)
    }

    // MARK: - ViewModel 폐기 (P11)

    // AC2-19, 계획 8절 "요청이 진행 중일 때 ViewModel의 마지막 참조가 해제되면, 그 요청이 취소된다" (P11)
    @Test func releasingViewModelWhileRequesting_cancelsRequestTask() async throws {
        let useCase = FakeSearchRepositoriesUseCase()
        useCase.enqueue(.suspendUntilCancelled)
        var sut: SearchResultViewModel? = SearchResultViewModel(keyword: keyword, useCase: useCase)
        sut?.send(.onAppear)
        let task = try #require(sut?.task, "1페이지 요청 작업이 시작되지 않음")

        sut = nil
        let isCancelled = task.isCancelled
        if !isCancelled {
            task.cancel()   // 정리: 이 테스트가 시간 제한까지 멈추지 않게
        }
        await task.value

        #expect(isCancelled, "ViewModel이 해제됐지만 요청 작업이 취소되지 않음")
    }

    // MARK: - 총 개수 문구 (P13)

    // AC2-01, 계획 8절 "totalCountText: 266714 → 고정 문자열 266,714개 저장소와 같다" (P13)
    @Test func totalCountText_isCommaSeparated() async throws {
        let (sut, useCase) = makeSUT()
        useCase.enqueue(.success(page(Array(1...30), total: 266_714)))

        await run(sut, .onAppear)
        try #require(sut.state.phase == .loaded)

        #expect(sut.totalCountText == "266,714개 저장소")
    }
}
