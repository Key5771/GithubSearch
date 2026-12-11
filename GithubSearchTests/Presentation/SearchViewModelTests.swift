//
//  SearchViewModelTests.swift
//  GithubSearchTests
//
//  Created by 김기현 on 12/8/26.
//

import Foundation
import Testing

@testable import GithubSearch

@MainActor
struct SearchViewModelTests {

    // MARK: - Helpers

    private func search(_ keyword: String, _ minutes: Int) -> RecentSearch {
        RecentSearch(keyword: keyword, searchedAt: Date(timeIntervalSince1970: 1_800_000_000 + TimeInterval(minutes * 60)))
    }

    /// 날짜 내림차순으로 준비한 기본 최근 검색어
    private var defaultSearches: [RecentSearch] {
        [search("SwiftUI", 3), search("Kotlin", 2), search("Swift", 1)]
    }

    private func makeSUT(searches: [RecentSearch]? = nil) -> (sut: SearchViewModel, useCase: FakeRecentSearchUseCase) {
        let useCase = FakeRecentSearchUseCase(searches: searches ?? defaultSearches)
        let sut = SearchViewModel(useCase: useCase)
        return (sut, useCase)
    }

    /// `.result`에 담긴 제출. 결과 모드가 아니면 nil
    private func submission(_ mode: SearchMode) -> SearchSubmission? {
        if case .result(let submission) = mode { return submission }
        return nil
    }

    // MARK: - 화면 진입 (S1)

    // AC1-01, 계획 8절 "화면 진입 후 mode == .recent, recentSearches가 UseCase 결과와 같다"
    @Test func onAppear_showsRecentModeWithUseCaseSearches() {
        let (sut, useCase) = makeSUT()

        sut.send(.onAppear)

        #expect(sut.state.mode == .recent)
        #expect(sut.state.recentSearches == useCase.recentSearches())
        #expect(sut.state.recentSearches.count == 3)
    }

    // MARK: - 입력 (S2, S3)

    // AC1-05, 계획 8절 "query 입력 시 .autocomplete, suggestions가 입력에 맞는 후보다"
    @Test func query_whenTyped_showsAutocompleteWithUseCaseSuggestions() {
        let (sut, useCase) = makeSUT()
        sut.send(.onAppear)

        sut.send(.queryChanged("swi"))

        #expect(sut.state.mode == .autocomplete)
        #expect(sut.state.suggestions == useCase.suggestions(for: "swi"))
        #expect(sut.state.suggestions.map(\.keyword) == ["SwiftUI", "Swift"])
    }

    // AC1-17, 계획 6절 S3 "일치하는 것이 없으면 빈 목록" (최근 검색 영역도 아님)
    @Test func query_whenNothingMatches_showsAutocompleteWithEmptySuggestions() {
        let (sut, _) = makeSUT(searches: [search("Swift", 1)])
        sut.send(.onAppear)

        sut.send(.queryChanged("java"))

        #expect(sut.state.mode == .autocomplete)
        #expect(sut.state.suggestions.isEmpty)
    }

    // AC1-16, 계획 8절 "query가 공백뿐이면 .recent"
    @Test func query_whenOnlyWhitespace_showsRecentMode() throws {
        let (sut, _) = makeSUT()
        sut.send(.onAppear)
        sut.send(.queryChanged("swi"))
        try #require(sut.state.mode == .autocomplete) // Given: 자동완성 표시 중

        sut.send(.queryChanged("   "))

        #expect(sut.state.mode == .recent)
    }

    // AC1-26: 지우기 버튼(검색창이 빔) → 최근 검색 모드 (S2)
    @Test func query_whenCleared_showsRecentMode() throws {
        let (sut, _) = makeSUT()
        sut.send(.onAppear)
        sut.send(.queryChanged("swi"))
        try #require(sut.state.mode == .autocomplete) // Given: 자동완성 표시 중

        sut.send(.queryChanged(""))

        #expect(sut.state.mode == .recent)
    }

    // MARK: - 제출 (S4, S5, S10)

    // AC1-14, 계획 8절 "빈 검색어 제출은 모드와 저장에 변화가 없다"
    @Test func submit_whitespaceOnlyQuery_changesNothing() throws {
        let (sut, useCase) = makeSUT()
        sut.send(.onAppear)
        try #require(sut.state.recentSearches == defaultSearches) // Given: 최근 검색 표시 중
        sut.send(.queryChanged("   "))

        sut.send(.submit)

        #expect(sut.state.mode == .recent)
        #expect(sut.state.recentSearches == defaultSearches)
        #expect(useCase.addedKeywords.isEmpty)
    }

    // AC1-02, 계획 8절 "제출 시 .result이고 제출의 keyword가 공백 제거된 검색어, 저장 요청"
    @Test func submit_showsResultModeAndRequestsSave() throws {
        let (sut, useCase) = makeSUT()
        sut.send(.onAppear)
        sut.send(.queryChanged("swift"))

        sut.send(.submit)

        let submitted = try #require(submission(sut.state.mode))
        #expect(submitted.keyword == "swift")
        #expect(useCase.addedKeywords.map(trimmed) == ["swift"])
    }

    // AC1-15, 계획 8절 "앞뒤 공백이 있는 검색어를 제출하면 query가 공백 제거한 값이 된다"
    @Test func submit_keywordWithSurroundingWhitespace_trimsQueryAndSubmission() throws {
        let (sut, useCase) = makeSUT()
        sut.send(.onAppear)
        sut.send(.queryChanged("  swift  "))

        sut.send(.submit)

        #expect(sut.state.query == "swift")
        let submitted = try #require(submission(sut.state.mode))
        #expect(submitted.keyword == "swift")
        #expect(useCase.addedKeywords.map(trimmed) == ["swift"])
    }

    // R1·S5: 띄어쓰기가 있는 검색어를 한 글자씩 입력해 제출하면 그대로 검색·저장된다.
    // 검색창(TextField)은 화면에 보이는 값(state.query) 뒤에 글자를 붙여 보내므로, 그 과정을 그대로 흉내 낸다.
    // 입력 중에 공백을 지우면 "swift " → "swift"가 되어 결국 "swiftui"가 된다.
    @Test func submit_keywordTypedWithInnerSpace_keepsSpaceInQuerySubmissionAndSave() throws {
        let (sut, useCase) = makeSUT()
        sut.send(.onAppear)

        for character in "swift ui" {
            sut.send(.queryChanged(sut.state.query + String(character)))
        }
        sut.send(.submit)

        #expect(sut.state.query == "swift ui")
        let submitted = try #require(submission(sut.state.mode))
        #expect(submitted.keyword == "swift ui")
        #expect(useCase.addedKeywords.map(trimmed) == ["swift ui"])
        #expect(sut.state.recentSearches.first?.keyword == "swift ui")
    }

    // AC1-20, 계획 8절 "같은 검색어를 다시 제출하면 .result에 담긴 제출이 이전과 다르다"
    @Test func submit_sameKeywordAgain_createsDifferentSubmission() throws {
        let (sut, _) = makeSUT()
        sut.send(.onAppear)
        sut.send(.queryChanged("swift"))
        sut.send(.submit)
        let first = try #require(submission(sut.state.mode))

        sut.send(.submit)

        let second = try #require(submission(sut.state.mode))
        #expect(second.keyword == "swift")
        #expect(second != first)
    }

    // AC1-03 (S13): 제출 후 recentSearches가 UseCase의 최신 목록과 같다
    @Test func submit_updatesRecentSearchesFromUseCase() throws {
        let (sut, useCase) = makeSUT()
        sut.send(.onAppear)
        sut.send(.queryChanged("kotlin2"))

        sut.send(.submit)

        try #require(useCase.recentSearches().count == 4) // 전제: Fake가 추가를 반영했다
        #expect(sut.state.recentSearches == useCase.recentSearches())
    }

    // AC1-03: 제출 후 취소하면 최근 검색 모드에 방금 검색한 검색어가 반영돼 있다 (S13, S14)
    @Test func submitThenCancel_showsRecentModeWithLatestSearches() throws {
        let (sut, useCase) = makeSUT()
        sut.send(.onAppear)
        sut.send(.queryChanged("kotlin2"))
        sut.send(.submit)
        try #require(submission(sut.state.mode) != nil) // Given: 결과 모드

        sut.send(.cancel)

        #expect(sut.state.mode == .recent)
        #expect(sut.state.recentSearches == useCase.recentSearches())
        #expect(sut.state.recentSearches.first?.keyword == "kotlin2")
    }

    // MARK: - 선택 (S8)

    // AC1-04, 계획 8절 "최근 검색어 선택 시 query가 그 검색어이고 .result, 저장 요청"
    @Test func select_recentSearch_setsQueryShowsResultAndRequestsSave() throws {
        let (sut, useCase) = makeSUT()
        sut.send(.onAppear)

        sut.send(.select(keyword: "Swift"))

        #expect(sut.state.query == "Swift")
        let submitted = try #require(submission(sut.state.mode))
        #expect(submitted.keyword == "Swift")
        #expect(useCase.addedKeywords.map(trimmed) == ["Swift"])
    }

    // AC1-07, 계획 8절 "자동완성 후보 선택 시 query가 그 검색어이고 .result, 저장 요청"
    @Test func select_suggestion_setsQueryShowsResultAndRequestsSave() throws {
        let (sut, useCase) = makeSUT()
        sut.send(.onAppear)
        sut.send(.queryChanged("swi"))
        try #require(sut.state.suggestions.contains { $0.keyword == "SwiftUI" }) // Given: 후보에 SwiftUI

        sut.send(.select(keyword: "SwiftUI"))

        #expect(sut.state.query == "SwiftUI")
        let submitted = try #require(submission(sut.state.mode))
        #expect(submitted.keyword == "SwiftUI")
        #expect(useCase.addedKeywords.map(trimmed) == ["SwiftUI"])
    }

    // 계획 8절 "제출·선택 후 recentSearches가 UseCase가 돌려주는 최신 목록과 같다" (S13)
    @Test func select_updatesRecentSearchesFromUseCase() throws {
        let (sut, useCase) = makeSUT()
        sut.send(.onAppear)

        sut.send(.select(keyword: "Swift"))

        try #require(useCase.recentSearches().count == 4) // 전제: Fake가 추가를 반영했다
        #expect(sut.state.recentSearches == useCase.recentSearches())
    }

    // MARK: - 결과 모드에서 입력 변경 (S9)

    // AC1-18, 계획 8절 "결과 모드에서 query를 바꾸면 .result가 아니고, 원래 값으로 되돌려도 .result가 아니다"
    @Test func query_changedInResultMode_leavesResultEvenWhenRestored() throws {
        let (sut, _) = makeSUT()
        sut.send(.onAppear)
        sut.send(.queryChanged("swift"))
        sut.send(.submit)
        try #require(submission(sut.state.mode) != nil) // Given: 결과 모드

        sut.send(.queryChanged("swif"))
        #expect(sut.state.mode == .autocomplete)

        sut.send(.queryChanged("swift"))
        #expect(sut.state.mode == .autocomplete)
    }

    // AC1-30, 계획 8절 "제출·선택 직후 같은 query가 다시 들어와도 .result가 유지된다" (S9 예외): 공백 포함 제출
    // 검색창이 제출로 바뀐 query와 같은 값을 다시 보내도 사용자가 바꾼 것이 아니므로 결과 모드를 유지한다
    @Test func query_sameValueAfterTrimmedSubmit_keepsResult() throws {
        let (sut, _) = makeSUT()
        sut.send(.onAppear)
        sut.send(.queryChanged("  swift  "))
        sut.send(.submit)
        let submitted = try #require(submission(sut.state.mode)) // Given: "swift" 결과 모드
        try #require(sut.state.query == "swift")

        sut.send(.queryChanged("swift"))

        #expect(sut.state.mode == .result(submitted))
        #expect(sut.state.query == "swift")
    }

    // AC1-30, 계획 8절 "제출·선택 직후 같은 query가 다시 들어와도 .result가 유지된다" (S9 예외): 자동완성 선택
    @Test func query_sameValueAfterSelect_keepsResult() throws {
        let (sut, _) = makeSUT()
        sut.send(.onAppear)
        sut.send(.queryChanged("swi"))
        sut.send(.select(keyword: "SwiftUI"))
        let selected = try #require(submission(sut.state.mode)) // Given: "SwiftUI" 결과 모드
        try #require(sut.state.query == "SwiftUI")

        sut.send(.queryChanged("SwiftUI"))

        #expect(sut.state.mode == .result(selected))
        #expect(sut.state.query == "SwiftUI")
    }

    // AC1-19, 계획 8절 "결과 모드에서 입력을 바꿔 자동완성 후보를 선택하면 그 후보 검색어의 .result가 된다"
    @Test func select_suggestionAfterChangingQueryInResultMode_showsResultForSuggestion() throws {
        let (sut, _) = makeSUT()
        sut.send(.onAppear)
        sut.send(.queryChanged("swift"))
        sut.send(.submit)
        let first = try #require(submission(sut.state.mode)) // Given: "swift" 결과 모드
        sut.send(.queryChanged("swiftu"))

        sut.send(.select(keyword: "SwiftUI"))

        let second = try #require(submission(sut.state.mode))
        #expect(second.keyword == "SwiftUI")
        #expect(second != first)
        #expect(sut.state.query == "SwiftUI")
    }

    // MARK: - 삭제 (S11, S12)

    // AC1-08, AC1-34, 계획 8절 "삭제 후 recentSearches가 UseCase가 돌려주는 최신 목록과 같다".
    // `×` 삭제는 확인 없이 바로 지운다 (S11, S20)
    @Test func delete_updatesRecentSearchesFromUseCase() throws {
        let (sut, useCase) = makeSUT()
        sut.send(.onAppear)
        try #require(sut.state.recentSearches.count == 3) // Given: 3개 표시 중

        sut.send(.delete(keyword: "Kotlin"))

        #expect(useCase.deletedKeywords == ["Kotlin"])
        #expect(sut.state.recentSearches == useCase.recentSearches())
        #expect(sut.state.recentSearches.map(\.keyword) == ["SwiftUI", "Swift"])
        #expect(!sut.state.isDeleteAllConfirmationPresented)
    }

    // AC1-09, 계획 8절 "전체 삭제 후 recentSearches가 UseCase가 돌려주는 최신 목록과 같다"
    @Test func deleteAll_emptiesRecentSearches() throws {
        let (sut, useCase) = makeSUT()
        sut.send(.onAppear)
        try #require(sut.state.recentSearches.count == 3) // Given: 3개 표시 중

        sut.send(.deleteAll)

        #expect(useCase.deleteAllCallCount == 1)
        #expect(sut.state.recentSearches == useCase.recentSearches())
        #expect(sut.state.recentSearches.isEmpty)
    }

    // MARK: - 전체삭제 확인 (S18~S20)

    // 계획 8절 "`전체삭제`를 누르면 확인이 표시되고 최근 검색어는 그대로다" (S18)
    @Test func deleteAllTapped_presentsConfirmationWithoutDeleting() throws {
        let (sut, useCase) = makeSUT()
        sut.send(.onAppear)
        try #require(sut.state.recentSearches.count == 3)

        sut.send(.deleteAllTapped)

        #expect(sut.state.isDeleteAllConfirmationPresented)
        #expect(useCase.deleteAllCallCount == 0)
        #expect(sut.state.recentSearches.count == 3)
    }

    // 계획 8절 "확인에서 삭제하면 모두 지워지고 확인이 닫힌다" (S12, S19)
    @Test func deleteAllConfirmed_deletesAllAndDismissesConfirmation() throws {
        let (sut, useCase) = makeSUT()
        sut.send(.onAppear)
        sut.send(.deleteAllTapped)
        try #require(sut.state.isDeleteAllConfirmationPresented)

        sut.send(.deleteAll)

        #expect(!sut.state.isDeleteAllConfirmationPresented)
        #expect(useCase.deleteAllCallCount == 1)
        #expect(sut.state.recentSearches.isEmpty)
    }

    // 계획 8절 "확인에서 취소하면 아무것도 지우지 않고 확인이 닫힌다" (S20)
    @Test func deleteAllCancelled_keepsSearchesAndDismissesConfirmation() throws {
        let (sut, useCase) = makeSUT()
        sut.send(.onAppear)
        sut.send(.deleteAllTapped)
        try #require(sut.state.isDeleteAllConfirmationPresented)

        sut.send(.deleteAllCancelled)

        #expect(!sut.state.isDeleteAllConfirmationPresented)
        #expect(useCase.deleteAllCallCount == 0)
        #expect(sut.state.recentSearches == useCase.recentSearches())
        #expect(sut.state.recentSearches.count == 3)
    }

    // MARK: - 자동완성 반영 (S13)

    // AC1-24, 계획 8절 "삭제 후 suggestions가 UseCase가 돌려주는 최신 후보와 같다"
    @Test func suggestions_afterDelete_reflectUseCase() throws {
        let (sut, useCase) = makeSUT(searches: [search("SwiftUI", 2), search("Swift", 1)])
        sut.send(.onAppear)

        sut.send(.delete(keyword: "SwiftUI"))
        sut.send(.queryChanged("swi"))

        #expect(sut.state.suggestions == useCase.suggestions(for: "swi"))
        #expect(sut.state.suggestions.map(\.keyword) == ["Swift"])
    }

    // 계획 8절 "저장 후 suggestions가 UseCase가 돌려주는 최신 후보와 같다"
    @Test func suggestions_afterSubmit_reflectUseCase() throws {
        let (sut, useCase) = makeSUT(searches: [search("Swift", 1)])
        sut.send(.onAppear)
        sut.send(.queryChanged("swiftlint"))
        sut.send(.submit)
        sut.send(.cancel)

        sut.send(.queryChanged("swi"))

        #expect(sut.state.suggestions == useCase.suggestions(for: "swi"))
        #expect(sut.state.suggestions.map(\.keyword) == ["swiftlint", "Swift"])
    }

    // MARK: - 취소 (S14)

    // AC1-11, 계획 8절 "취소 시 query == "", .recent"
    @Test func cancel_clearsQueryAndShowsRecentMode() throws {
        let (sut, _) = makeSUT()
        sut.send(.onAppear)
        sut.send(.queryChanged("swi"))
        try #require(sut.state.mode == .autocomplete) // Given: 자동완성 표시 중

        sut.send(.cancel)

        #expect(sut.state.query == "")
        #expect(sut.state.mode == .recent)
    }

    // AC1-11, AC1-03: 화면의 취소 경로. 화면은 `.cancel`을 보내지 않고,
    // `취소`를 누르면 시스템이 검색창을 비워 `.queryChanged("")`가 온다 (계획 6절 `취소` 행, S14)
    @Test func queryClearedInResultMode_showsRecentModeWithLatestSearches() throws {
        let (sut, useCase) = makeSUT()
        sut.send(.onAppear)
        sut.send(.queryChanged("kotlin2"))
        sut.send(.submit)
        try #require(submission(sut.state.mode) != nil) // Given: 결과 모드

        sut.send(.queryChanged(""))

        #expect(sut.state.query == "")
        #expect(sut.state.mode == .recent)
        #expect(sut.state.recentSearches == useCase.recentSearches())
        #expect(sut.state.recentSearches.first?.keyword == "kotlin2")
    }

    private func trimmed(_ text: String) -> String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
