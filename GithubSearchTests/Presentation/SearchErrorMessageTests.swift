//
//  SearchErrorMessageTests.swift
//  GithubSearchTests
//
//  Created by 김기현 on 12/10/26.
//

import Foundation
import Testing

@testable import GithubSearch

@MainActor
struct SearchErrorMessageTests {

    // AC2-24, AC2-25, AC2-26, 계획 8절 "SearchErrorMessage: 오류 종류별 문구가 4절 표와 같다" (P14)
    @Test(arguments: [
        (SearchError.network, "네트워크 연결을 확인해 주세요."),
        (SearchError.rateLimited, "요청 한도를 초과했습니다. 잠시 후 다시 시도해 주세요."),
        (SearchError.server(statusCode: 500), "검색 결과를 불러오지 못했습니다."),
        (SearchError.server(statusCode: 422), "검색 결과를 불러오지 못했습니다."),
        (SearchError.decoding, "검색 결과를 불러오지 못했습니다."),
    ])
    func text_matchesErrorMappingTable(error: SearchError, expected: String) {
        #expect(SearchErrorMessage.text(for: error) == expected)
    }
}
