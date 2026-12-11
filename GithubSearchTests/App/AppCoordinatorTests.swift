//
//  AppCoordinatorTests.swift
//  GithubSearchTests
//
//  Created by 김기현 on 12/11/26.
//

import Foundation
import Testing

@testable import GithubSearch

/// 테스트 방식
/// - 검색 화면 동작은 `searchViewModel.send`로 일으킨다.
/// - "해제된다"는 약한 참조가 `nil`이 되는 것으로 확인한다. 약한 참조는 `weakResultViewModel(for:)`로 얻어
///   테스트 쪽 강한 참조가 남지 않게 한다. 해제 전에는 Coordinator가 보관하고 있는지(`nil`이 아닌지) 먼저 확인한다.
/// - 진행 중인 요청의 취소는 SearchResultViewModelTests(P11)가 이미 확인한다 (계획 8절).
@MainActor
struct AppCoordinatorTests {

    private final class WeakBox<T: AnyObject> {
        weak var value: T?
        init(_ value: T) { self.value = value }
    }

    // MARK: - Helpers

    private func makeSUT() -> (
        sut: AppCoordinator,
        searchFactory: FakeSearchViewModelFactory,
        resultFactory: FakeSearchResultViewModelFactory
    ) {
        let searchFactory = FakeSearchViewModelFactory()
        let resultFactory = FakeSearchResultViewModelFactory()
        let sut = AppCoordinator(searchViewModelFactory: searchFactory, resultViewModelFactory: resultFactory)
        return (sut, searchFactory, resultFactory)
    }

    /// 검색어를 입력하고 제출한 뒤, 결과 모드의 제출을 돌려준다
    private func submit(_ keyword: String, on sut: AppCoordinator) throws -> SearchSubmission {
        sut.searchViewModel.send(.queryChanged(keyword))
        sut.searchViewModel.send(.submit)
        return try #require(currentSubmission(of: sut))
    }

    private func currentSubmission(of sut: AppCoordinator) -> SearchSubmission? {
        if case .result(let submission) = sut.searchViewModel.state.mode { return submission }
        return nil
    }

    /// 테스트 쪽 강한 참조 없이 결과 ViewModel의 약한 참조만 돌려준다
    private func weakResultViewModel(
        for submission: SearchSubmission,
        on sut: AppCoordinator
    ) -> WeakBox<SearchResultViewModel> {
        WeakBox(sut.resultViewModel(for: submission))
    }

    private func repo() -> GitHubRepo {
        GitHubRepo(
            id: 1,
            name: "swift",
            ownerLogin: "apple",
            avatarURL: nil,
            htmlURL: URL(string: "https://github.com/apple/swift")!
        )
    }

    // MARK: - C0

    // AC3-01
    @Test func init_makesSearchViewModelOnceAndPathIsEmpty() {
        let (sut, searchFactory, _) = makeSUT()

        #expect(sut.path.isEmpty)
        #expect(searchFactory.makeCallCount == 1)
        #expect(searchFactory.madeViewModels.first === sut.searchViewModel)
    }

    // MARK: - C1

    // AC3-02
    @Test func resultViewModel_sameSubmissionInResultMode_returnsSameObjectMadeOnceWithKeyword() throws {
        let (sut, _, resultFactory) = makeSUT()
        let submission = try submit("swift", on: sut)

        let first = sut.resultViewModel(for: submission)
        let second = sut.resultViewModel(for: submission)

        #expect(first === second)
        #expect(resultFactory.requestedKeywords == ["swift"])
    }

    // AC3-09
    @Test func resultViewModel_notInResultMode_returnsViewModelWithoutKeepingIt() {
        let (sut, _, resultFactory) = makeSUT()
        let submission = SearchSubmission(id: 99, keyword: "swift")   // 결과 모드가 아닌 상태(최근 검색 모드)

        let viewModel = weakResultViewModel(for: submission, on: sut)

        #expect(viewModel.value == nil)
        #expect(resultFactory.requestedKeywords == ["swift"])
    }

    // MARK: - C2

    // AC3-06
    @Test func resubmitSameKeyword_releasesPreviousAndMakesNewOnRequest() throws {
        let (sut, _, resultFactory) = makeSUT()
        let firstSubmission = try submit("swift", on: sut)
        let previous = weakResultViewModel(for: firstSubmission, on: sut)
        try #require(previous.value != nil)   // 결과 모드 동안은 보관한다

        sut.searchViewModel.send(.submit)     // 같은 검색어 재제출
        let secondSubmission = try #require(currentSubmission(of: sut))

        #expect(secondSubmission != firstSubmission)
        #expect(previous.value == nil)
        let next = sut.resultViewModel(for: secondSubmission)
        #expect(sut.resultViewModel(for: secondSubmission) === next)
        #expect(resultFactory.requestedKeywords == ["swift", "swift"])
    }

    // MARK: - C3

    // AC3-07
    @Test func clearQueryInResultMode_releasesKeptResultViewModel() throws {
        let (sut, _, resultFactory) = makeSUT()
        let submission = try submit("swift", on: sut)
        let kept = weakResultViewModel(for: submission, on: sut)
        try #require(kept.value != nil)

        sut.searchViewModel.send(.queryChanged(""))

        #expect(sut.searchViewModel.state.mode == .recent)
        #expect(kept.value == nil)
        #expect(resultFactory.requestedKeywords == ["swift"])
    }

    // AC3-08
    @Test func changeQueryToAutocompleteInResultMode_releasesKeptResultViewModel() throws {
        let (sut, _, resultFactory) = makeSUT()
        let submission = try submit("swift", on: sut)
        let kept = weakResultViewModel(for: submission, on: sut)
        try #require(kept.value != nil)

        sut.searchViewModel.send(.queryChanged("swif"))

        #expect(sut.searchViewModel.state.mode == .autocomplete)
        #expect(kept.value == nil)
        #expect(resultFactory.requestedKeywords == ["swift"])
    }

    // MARK: - C5

    // AC3-03
    @Test func showRepository_appendsRepoWebRouteWithNameAndURL() {
        let (sut, _, _) = makeSUT()
        let repo = repo()

        sut.showRepository(repo)

        #expect(sut.path == [.repoWeb(name: repo.name, url: repo.htmlURL)])
    }

    // MARK: - C4

    // AC3-05
    @Test func showRepository_keepsResultViewModelOfCurrentSubmission() throws {
        let (sut, _, resultFactory) = makeSUT()
        let submission = try submit("swift", on: sut)
        let before = sut.resultViewModel(for: submission)

        sut.showRepository(repo())

        #expect(sut.resultViewModel(for: submission) === before)
        #expect(resultFactory.requestedKeywords == ["swift"])
    }
}
