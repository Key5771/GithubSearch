//
//  DefaultRecentSearchUseCaseTests.swift
//  GithubSearchTests
//
//  Created by 김기현 on 12/8/26.
//

import Foundation
import Testing

@testable import GithubSearch

struct DefaultRecentSearchUseCaseTests {

    // MARK: - Helpers

    /// 기준 시각에서 `minutes`분 뒤. 숫자가 클수록 최근이다.
    private func date(_ minutes: Int) -> Date {
        Date(timeIntervalSince1970: 1_800_000_000 + TimeInterval(minutes * 60))
    }

    private func search(_ keyword: String, _ minutes: Int) -> RecentSearch {
        RecentSearch(keyword: keyword, searchedAt: date(minutes))
    }

    private func makeSUT(
        stored: [RecentSearch] = [],
        persistsSaves: Bool = true,
        now: Int = 1_000
    ) -> (sut: DefaultRecentSearchUseCase, repository: FakeRecentSearchRepository, clock: TestClock) {
        let repository = FakeRecentSearchRepository(stored: stored, persistsSaves: persistsSaves)
        let clock = TestClock(date(now))
        let sut = DefaultRecentSearchUseCase(repository: repository, now: clock.now)
        return (sut, repository, clock)
    }

    // MARK: - 조회 (S1)

    // AC1-01, 계획 8절 "날짜 내림차순으로 돌려준다"
    @Test func recentSearches_returnsStoredSearchesInDescendingDateOrder() {
        let (sut, _, _) = makeSUT(stored: [
            search("swift", 2),
            search("kotlin", 3),
            search("rust", 1),
        ])

        #expect(sut.recentSearches() == [
            search("kotlin", 3),
            search("swift", 2),
            search("rust", 1),
        ])
    }

    // 계획 8절 "저장된 것이 10개를 넘어도 10개만 돌려준다"
    @Test func recentSearches_whenMoreThanTenStored_returnsLatestTen() {
        let stored = (1...12).map { search("keyword\($0)", $0) }
        let (sut, _, _) = makeSUT(stored: stored)

        let expected = (3...12).reversed().map { search("keyword\($0)", $0) }
        #expect(sut.recentSearches() == expected)
    }

    // MARK: - 추가 (S4~S7)

    // AC1-03, 계획 8절 "추가한 검색어가 주입한 시각으로 맨 앞에 온다"
    @Test func add_newKeyword_isPlacedFirstWithInjectedTime() {
        let (sut, _, _) = makeSUT(stored: [
            search("swift", 2),
            search("rust", 1),
        ], now: 100)

        sut.add(keyword: "kotlin")

        #expect(sut.recentSearches() == [
            search("kotlin", 100),
            search("swift", 2),
            search("rust", 1),
        ])
    }

    // AC1-15, 계획 8절 "앞뒤 공백이 제거된 표기로 저장된다"
    @Test func add_keywordWithSurroundingWhitespace_isStoredTrimmed() {
        let (sut, _, _) = makeSUT(now: 100)

        sut.add(keyword: "  swift  ")

        #expect(sut.recentSearches() == [search("swift", 100)])
    }

    // AC1-14, 계획 8절 "공백뿐인 검색어는 저장하지 않는다"
    @Test func add_whitespaceOnlyKeyword_changesNothing() throws {
        let existing = [search("swift", 1)]
        let (sut, repository, _) = makeSUT(stored: existing, now: 100)
        try #require(sut.recentSearches() == existing) // Given: 저장된 최근 검색어가 보인다

        sut.add(keyword: "   ")

        #expect(sut.recentSearches() == existing)
        #expect(repository.saveCallCount == 0)
    }

    // AC1-13, 계획 8절 "대소문자만 다른 검색어를 추가하면 하나만 남고 새 표기·새 시각이다"
    @Test func add_keywordDifferingOnlyInCase_replacesExistingWithNewSpellingAndTime() {
        let (sut, _, _) = makeSUT(stored: [
            search("kotlin", 2),
            search("Swift", 1),
        ], now: 100)

        sut.add(keyword: "swift")

        #expect(sut.recentSearches() == [
            search("swift", 100),
            search("kotlin", 2),
        ])
    }

    // AC1-04, AC1-07: 이미 있는 검색어를 다시 검색(선택)하면 날짜가 갱신되어 맨 앞으로 온다
    @Test func add_existingKeyword_movesToFrontWithUpdatedTime() {
        let (sut, _, _) = makeSUT(stored: [
            search("Kotlin", 2),
            search("Swift", 1),
        ], now: 100)

        sut.add(keyword: "Swift")

        #expect(sut.recentSearches() == [
            search("Swift", 100),
            search("Kotlin", 2),
        ])
    }

    // AC1-12, 계획 8절 "11번째 추가 시 가장 오래된 항목이 지워진다"
    @Test func add_eleventhKeyword_removesOldest() {
        let stored = (1...10).map { search("keyword\($0)", $0) }
        let (sut, _, _) = makeSUT(stored: stored, now: 100)

        sut.add(keyword: "rust")

        let result = sut.recentSearches()
        #expect(result.count == 10)
        #expect(result.first == search("rust", 100))
        #expect(!result.contains(search("keyword1", 1)))
        #expect(Array(result.dropFirst()) == (2...10).reversed().map { search("keyword\($0)", $0) })
    }

    // AC1-27 (Domain 부분): 읽을 수 있는 데이터가 없어(빈 목록) 시작해도 새 검색어가 저장되어 보인다
    @Test func add_whenRepositoryLoadsEmpty_showsNewKeyword() {
        let (sut, repository, _) = makeSUT(stored: [], now: 100)

        sut.add(keyword: "swift")

        #expect(sut.recentSearches() == [search("swift", 100)])
        #expect(repository.stored == [search("swift", 100)])
    }

    // MARK: - 삭제 (S11, S12)

    // AC1-08, 계획 8절 "삭제는 해당 항목만 지운다"
    @Test func delete_removesOnlyThatKeywordAndKeepsOrder() {
        let (sut, _, _) = makeSUT(stored: [
            search("swift", 3),
            search("kotlin", 2),
            search("rust", 1),
        ])

        sut.delete(keyword: "kotlin")

        #expect(sut.recentSearches() == [
            search("swift", 3),
            search("rust", 1),
        ])
    }

    // 계획 8절 "삭제는 해당 항목만 지운다(대소문자 무시)"
    @Test func delete_ignoresCase() {
        let (sut, _, _) = makeSUT(stored: [
            search("Swift", 2),
            search("kotlin", 1),
        ])

        sut.delete(keyword: "sWIFT")

        #expect(sut.recentSearches() == [search("kotlin", 1)])
    }

    // AC1-09, 계획 8절 "전체 삭제 후 빈 목록"
    @Test func deleteAll_leavesEmptyList() throws {
        let (sut, _, _) = makeSUT(stored: [
            search("swift", 3),
            search("kotlin", 2),
            search("rust", 1),
        ])
        try #require(sut.recentSearches().count == 3) // Given: 3개가 보인다

        sut.deleteAll()

        #expect(sut.recentSearches().isEmpty)
    }

    // MARK: - 자동완성 (S3)

    // AC1-05, 계획 8절 "자동완성: 포함 일치, 대소문자 무시, 날짜 내림차순"
    @Test func suggestions_returnsKeywordsContainingInputIgnoringCaseInDescendingDateOrder() {
        let (sut, _, _) = makeSUT(stored: [
            search("Swift", 1),
            search("Kotlin", 3),
            search("SwiftUI", 2),
        ])

        #expect(sut.suggestions(for: "swi") == [
            search("SwiftUI", 2),
            search("Swift", 1),
        ])
    }

    // 계획 8절 "자동완성: 포함 일치" (앞부분이 아닌 가운데 일치)
    @Test func suggestions_matchesInputInMiddleOfKeyword() {
        let (sut, _, _) = makeSUT(stored: [
            search("awesome-swift", 2),
            search("kotlin", 1),
        ])

        #expect(sut.suggestions(for: "SWIFT") == [search("awesome-swift", 2)])
    }

    // S3 "query(앞뒤 공백 제거)", 계획 4절 "입력의 앞뒤 공백은 무시한다"(수정 제안)
    @Test func suggestions_ignoreSurroundingWhitespaceInInput() {
        let (sut, _, _) = makeSUT(stored: [
            search("Swift", 1),
            search("Kotlin", 3),
            search("SwiftUI", 2),
        ])

        #expect(sut.suggestions(for: " swi \n") == [
            search("SwiftUI", 2),
            search("Swift", 1),
        ])
    }

    // S2·S3: 공백뿐인 입력은 후보가 없다
    @Test func suggestions_whitespaceOnlyInput_returnsEmpty() throws {
        let (sut, _, _) = makeSUT(stored: [search("swift ui", 1)])
        try #require(!sut.recentSearches().isEmpty) // Given: 공백이 들어간 검색어가 저장되어 있다

        #expect(sut.suggestions(for: " ").isEmpty)
    }

    // O3, 계획 8절 "후보는 최근 검색어 중에서만 나온다"
    @Test func suggestions_comeOnlyFromRecentSearches() throws {
        let (sut, _, _) = makeSUT(stored: [
            search("swift", 2),
            search("swiftlint", 1),
        ])

        let suggestions = sut.suggestions(for: "swift")

        try #require(!suggestions.isEmpty)
        let recent = sut.recentSearches()
        #expect(suggestions.allSatisfy { recent.contains($0) })
    }

    // O3: 최근 10개 밖으로 밀려난 검색어는 후보가 되지 않는다
    @Test func suggestions_doNotIncludeKeywordsBeyondLatestTen() {
        let stored = [search("swift-old", 1)] + (2...11).map { search("keyword\($0)", $0) }
        let (sut, _, _) = makeSUT(stored: stored)

        #expect(sut.suggestions(for: "keyword").count == 10)
        #expect(sut.suggestions(for: "swift").isEmpty)
    }

    // AC1-17, 계획 8절 "자동완성: 일치 없으면 빈 목록"
    @Test func suggestions_whenNothingMatches_returnsEmpty() throws {
        let (sut, _, _) = makeSUT(stored: [search("Swift", 1)])
        try #require(sut.recentSearches() == [search("Swift", 1)]) // Given: "Swift"가 저장되어 있다

        #expect(sut.suggestions(for: "java").isEmpty)
    }

    // AC1-24: 삭제 후 자동완성에 바로 반영된다 (S13)
    @Test func suggestions_afterDelete_excludeDeletedKeyword() {
        let (sut, _, _) = makeSUT(stored: [
            search("Swift", 1),
            search("SwiftUI", 2),
        ])

        sut.delete(keyword: "SwiftUI")

        #expect(sut.suggestions(for: "swi") == [search("Swift", 1)])
    }

    // S13: 추가 후 자동완성에 바로 반영된다
    @Test func suggestions_afterAdd_includeNewKeyword() {
        let (sut, _, _) = makeSUT(stored: [search("Swift", 1)], now: 100)

        sut.add(keyword: "SwiftUI")

        #expect(sut.suggestions(for: "swi") == [
            search("SwiftUI", 100),
            search("Swift", 1),
        ])
    }

    // MARK: - 저장 실패 (오류 정책)

    // AC1-28, 계획 8절 "Repository 저장이 반영되지 않아도 앱 실행 중 목록에는 추가가 반영된다"
    @Test func add_whenSaveIsNotPersisted_stillShowsKeywordWhileRunning() {
        let (sut, repository, _) = makeSUT(stored: [search("kotlin", 1)], persistsSaves: false, now: 100)

        sut.add(keyword: "swift")

        #expect(sut.recentSearches() == [
            search("swift", 100),
            search("kotlin", 1),
        ])
        #expect(repository.stored == [search("kotlin", 1)]) // 전제: Fake는 저장을 반영하지 않았다
    }

    // 계획 8절 "Repository 저장이 반영되지 않아도 앱 실행 중 목록에는 삭제가 반영된다"
    @Test func delete_whenSaveIsNotPersisted_stillRemovesKeywordWhileRunning() throws {
        let stored = [search("swift", 2), search("kotlin", 1)]
        let (sut, _, _) = makeSUT(stored: stored, persistsSaves: false)
        try #require(sut.recentSearches() == stored) // Given: 2개가 보인다

        sut.delete(keyword: "swift")

        #expect(sut.recentSearches() == [search("kotlin", 1)])
    }

    // 계획 8절 "Repository 저장이 반영되지 않아도 앱 실행 중 목록에는 전체 삭제가 반영된다"
    @Test func deleteAll_whenSaveIsNotPersisted_stillEmptiesListWhileRunning() throws {
        let (sut, _, _) = makeSUT(stored: [search("swift", 1)], persistsSaves: false)
        try #require(!sut.recentSearches().isEmpty) // Given: 1개가 보인다

        sut.deleteAll()

        #expect(sut.recentSearches().isEmpty)
    }

    // MARK: - Repository 저장 (S11, S12, S16)

    // 계획 8절 "변경 내용이 Repository에 저장된다" — 추가
    @Test func add_savesUpdatedListToRepository() {
        let (sut, repository, _) = makeSUT(stored: [
            search("rust", 1),
            search("Swift", 2),
        ], now: 100)

        sut.add(keyword: "swift")

        #expect(repository.stored == [
            search("swift", 100),
            search("rust", 1),
        ])
    }

    // 계획 8절 "변경 내용이 Repository에 저장된다" — 추가 시 10개 제한
    @Test func add_savesAtMostTenToRepository() {
        let stored = (1...10).map { search("keyword\($0)", $0) }
        let (sut, repository, _) = makeSUT(stored: stored, now: 100)

        sut.add(keyword: "rust")

        #expect(repository.stored == [search("rust", 100)] + (2...10).reversed().map { search("keyword\($0)", $0) })
    }

    // AC1-08 · S11, 계획 8절 "변경 내용이 Repository에 저장된다" — 삭제
    @Test func delete_savesUpdatedListToRepository() {
        let (sut, repository, _) = makeSUT(stored: [
            search("swift", 3),
            search("kotlin", 2),
            search("rust", 1),
        ])

        sut.delete(keyword: "kotlin")

        #expect(repository.stored == [
            search("swift", 3),
            search("rust", 1),
        ])
    }

    // AC1-09 · S12, 계획 8절 "변경 내용이 Repository에 저장된다" — 전체 삭제
    @Test func deleteAll_savesEmptyListToRepository() {
        let (sut, repository, _) = makeSUT(stored: [
            search("swift", 2),
            search("kotlin", 1),
        ])

        sut.deleteAll()

        #expect(repository.stored.isEmpty)
        #expect(repository.saveCallCount == 1)
    }

    // S16: 같은 Repository로 새 UseCase를 만들면 이전 변경이 그대로 보인다 (재시작 흉내)
    @Test func newUseCaseWithSameRepository_seesPreviousChanges() {
        let (sut, repository, clock) = makeSUT(stored: [search("rust", 1)], now: 100)
        sut.add(keyword: "swift")

        let restarted = DefaultRecentSearchUseCase(repository: repository, now: clock.now)

        #expect(restarted.recentSearches() == [
            search("swift", 100),
            search("rust", 1),
        ])
    }
}
