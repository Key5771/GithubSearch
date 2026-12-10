//
//  NextPageState.swift
//  GithubSearch
//
//  Created by 김기현 on 12/10/26.
//

import Foundation

/// 다음 페이지 상태 (계획 6절)
enum NextPageState: Equatable {
    case idle                     // 더 불러올 수 있고 요청 중이 아님
    case loading                  // 다음 페이지 요청 중
    case failed(SearchError)      // 다음 페이지 실패
    case exhausted                // 더 불러올 것이 없음
}
