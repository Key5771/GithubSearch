//
//  SearchDateText.swift
//  GithubSearch
//
//  Created by 김기현 on 12/8/26.
//

import Foundation

// 자동완성 날짜 표시 문구
enum SearchDateText {
    /// 월·일 숫자가 기기 달력·지역 설정에 따라 바뀌지 않도록 그레고리력과 en_US_POSIX로 고정한다. 시간대는 기기 기준
    private static let formatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "MM. dd."
        return formatter
    }()

    /// "MM. dd." (기기 시간대 기준), 예: "03. 09."
    static func text(for date: Date) -> String {
        formatter.string(from: date)
    }
}
