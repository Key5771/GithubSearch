//
//  DefaultsRecentSearchRepositoryTests.swift
//  GithubSearchTests
//
//  Created by 김기현 on 12/8/26.
//

import Foundation
import Testing

@testable import GithubSearch

/// 테스트마다 새 인스턴스가 만들어지므로, 테스트마다 별도 UserDefaults suite를 쓰고 끝나면 지운다.
final class DefaultsRecentSearchRepositoryTests {
    private let suiteName: String
    private let userDefaults: UserDefaults

    init() throws {
        suiteName = "DefaultsRecentSearchRepositoryTests.\(UUID().uuidString)"
        userDefaults = try #require(UserDefaults(suiteName: suiteName))
    }

    deinit {
        userDefaults.removePersistentDomain(forName: suiteName)
    }

    // MARK: - Helpers

    /// 실제 앱에서 `now()`로 만드는 시각처럼 1초 미만 값을 포함한다.
    private func search(_ keyword: String, _ seconds: TimeInterval) -> RecentSearch {
        RecentSearch(keyword: keyword, searchedAt: Date(timeIntervalSince1970: 1_800_000_000.123 + seconds))
    }

    /// 앱 재시작 흉내: 같은 저장소(suite)를 쓰는 새 인스턴스
    private func makeRepository() -> DefaultsRecentSearchRepository {
        DefaultsRecentSearchRepository(userDefaults: userDefaults)
    }

    /// `action`을 실행하는 동안 이 suite에 새로 생긴 키 목록
    private func keysWritten(by action: () -> Void) -> Set<String> {
        let before = Set(userDefaults.dictionaryRepresentation().keys)
        action()
        return Set(userDefaults.dictionaryRepresentation().keys).subtracting(before)
    }

    // MARK: - 저장·읽기 (S16)

    // AC1-10, 계획 8절 "저장한 목록을 새 인스턴스가 같은 검색어·날짜·순서로 읽는다"
    @Test func load_afterSave_newInstanceReadsSameKeywordsDatesAndOrder() {
        // 순서가 날짜순이 아니어도 받은 순서 그대로 돌려줘야 한다(정렬은 UseCase 책임)
        let searches = [
            search("Swift", 20),
            search("kotlin", 30),
            search("Rust Lang", 10),
        ]
        makeRepository().save(searches)

        #expect(makeRepository().load() == searches)
    }

    // AC1-22: 삭제 후 저장한 목록이 재시작 후에도 그대로다 (S11)
    @Test func load_afterSavingListWithOneRemoved_readsRemainingTwo() throws {
        let three = [search("swift", 30), search("kotlin", 20), search("rust", 10)]
        let first = makeRepository()
        first.save(three)
        try #require(makeRepository().load() == three) // Given: 3개가 저장되어 있다

        first.save([search("swift", 30), search("rust", 10)])

        #expect(makeRepository().load() == [search("swift", 30), search("rust", 10)])
    }

    // AC1-23: 전체 삭제 후 저장한 빈 목록이 재시작 후에도 비어 있다 (S12)
    @Test func load_afterSavingEmptyList_readsEmpty() throws {
        let first = makeRepository()
        first.save([search("swift", 20), search("kotlin", 10)])
        try #require(makeRepository().load().count == 2) // Given: 2개가 저장되어 있다

        first.save([])

        #expect(makeRepository().load().isEmpty)
    }

    // MARK: - 오류 정책

    // 계획 8절 "저장된 값이 없으면 빈 목록"
    @Test func load_whenNothingStored_returnsEmpty() throws {
        // Given: 저장을 한 suite는 값을 읽는다(구현이 실제로 저장소를 읽는다는 전제 확인)
        let otherSuiteName = "\(suiteName).other"
        let otherDefaults = try #require(UserDefaults(suiteName: otherSuiteName))
        defer { otherDefaults.removePersistentDomain(forName: otherSuiteName) }
        DefaultsRecentSearchRepository(userDefaults: otherDefaults).save([search("swift", 0)])
        try #require(DefaultsRecentSearchRepository(userDefaults: otherDefaults).load() == [search("swift", 0)])

        // When/Then: 아무것도 저장하지 않은 이 suite는 빈 목록
        #expect(makeRepository().load().isEmpty)
    }

    // AC1-27, 계획 8절 "읽을 수 없는 데이터가 있으면 빈 목록" — 깨진 바이트
    @Test func load_whenStoredDataIsCorrupted_returnsEmpty() throws {
        // 저장 키 이름은 Data 계층 내부 결정이므로, 저장으로 생긴 키를 찾아 값을 깨뜨린다
        let keys = keysWritten { makeRepository().save([search("swift", 0)]) }
        try #require(!keys.isEmpty) // Given: 저장으로 생긴 키가 있다

        for key in keys {
            userDefaults.set(Data([0xFF, 0x00, 0x13, 0x37]), forKey: key)
        }

        #expect(makeRepository().load().isEmpty)
    }

    // AC1-27, 계획 8절 "읽을 수 없는 데이터가 있으면 빈 목록" — 다른 타입의 값
    @Test func load_whenStoredValueHasUnexpectedType_returnsEmpty() throws {
        let keys = keysWritten { makeRepository().save([search("swift", 0)]) }
        try #require(!keys.isEmpty) // Given: 저장으로 생긴 키가 있다

        for key in keys {
            userDefaults.set("not a recent search list", forKey: key)
        }

        #expect(makeRepository().load().isEmpty)
    }

    // AC1-27: 읽을 수 없는 데이터가 있어도 새로 저장하면 그 목록을 읽는다
    @Test func save_afterCorruptedData_newListIsReadable() throws {
        let keys = keysWritten { makeRepository().save([search("swift", 0)]) }
        try #require(!keys.isEmpty) // Given: 저장으로 생긴 키가 있다
        for key in keys {
            userDefaults.set(Data([0xFF, 0x00, 0x13, 0x37]), forKey: key)
        }

        makeRepository().save([search("kotlin", 10)])

        #expect(makeRepository().load() == [search("kotlin", 10)])
    }
}
