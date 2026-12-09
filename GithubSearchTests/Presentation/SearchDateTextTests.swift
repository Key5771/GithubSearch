//
//  SearchDateTextTests.swift
//  GithubSearchTests
//
//  Created by 김기현 on 12/8/26.
//

import Foundation
import Testing

@testable import GithubSearch

@MainActor
struct SearchDateTextTests {

    /// 실행 환경의 현재 달력·시간대로 만든 날짜 (계획 8절). 날짜 경계를 피하려고 정오로 둔다
    private func date(year: Int, month: Int, day: Int) throws -> Date {
        try #require(Calendar.current.date(from: DateComponents(year: year, month: month, day: day, hour: 12)))
    }

    // AC1-06, 계획 8절 "3월 9일 → 03. 09."
    @Test func text_march9_isZeroPaddedMonthAndDay() throws {
        #expect(SearchDateText.text(for: try date(year: 2026, month: 3, day: 9)) == "03. 09.")
    }

    // 계획 8절 "12월 25일 → 12. 25."
    @Test func text_december25_isTwoDigitMonthAndDay() throws {
        #expect(SearchDateText.text(for: try date(year: 2026, month: 12, day: 25)) == "12. 25.")
    }
}
