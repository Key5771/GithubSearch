//
//  SearchMode.swift
//  GithubSearch
//
//  Created by 김기현 on 12/8/26.
//

import Foundation

enum SearchMode: Equatable {
    case recent
    case autocomplete
    case result(SearchSubmission)
}

struct SearchSubmission: Equatable {
    let id: Int          // 제출마다 이전 제출과 다른 값 (같은 검색어 재제출도 구분)
    let keyword: String  // 앞뒤 공백을 제거한 검색어
}
