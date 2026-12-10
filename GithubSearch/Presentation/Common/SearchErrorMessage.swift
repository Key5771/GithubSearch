//
//  SearchErrorMessage.swift
//  GithubSearch
//
//  Created by 김기현 on 12/10/26.
//

import Foundation

/// 오류 화면 문구 (계획 4절 오류 매핑 표, P14)
enum SearchErrorMessage {
    static func text(for error: SearchError) -> String {
        switch error {
        case .network: "네트워크 연결을 확인해 주세요."
        case .rateLimited: "요청 한도를 초과했습니다. 잠시 후 다시 시도해 주세요."
        case .decoding, .server: "검색 결과를 불러오지 못했습니다."
        }
    }
}
