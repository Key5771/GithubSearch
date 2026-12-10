//
//  SearchResultPhase.swift
//  GithubSearch
//
//  Created by 김기현 on 12/10/26.
//

import Foundation

/// 결과 영역의 첫 페이지 상태 (계획 6절)
enum SearchResultPhase: Equatable {
    case loading                  // 첫 페이지 요청 중
    case loaded                   // 항목 1개 이상
    case empty                    // total_count 0 또는 항목 없음
    case failed(SearchError)      // 첫 페이지 실패
}
