//
//  SearchResultCoordinator.swift
//  GithubSearch
//
//  Created by 김기현 on 12/11/26.
//

import Foundation

/// 결과 화면이 정의하는 전환. 이동 대상 화면과 방식은 구현(App)이 정한다 (계획 2절, 4절)
protocol SearchResultCoordinator: AnyObject {
    /// 결과 행 선택. 저장소 웹 화면으로 이동한다
    func showRepository(_ repo: GitHubRepo)
}
