//
//  SearchCoordinator.swift
//  GithubSearch
//
//  Created by 김기현 on 12/11/26.
//

import SwiftUI

/// 검색 화면이 정의하는 전환. 결과 모드에서 보여 줄 결과 화면은 구현(App)이 정한다 (계획 2절, 4절)
protocol SearchCoordinator: AnyObject {
    associatedtype ResultView: View
    /// 결과 모드에서 보여 줄 결과 화면. 현재 결과 모드의 제출이면 같은 결과 ViewModel로 만든다 (C1)
    func resultView(for submission: SearchSubmission) -> ResultView
}
