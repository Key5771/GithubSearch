//
//  AppRoute.swift
//  GithubSearch
//
//  Created by 김기현 on 12/11/26.
//

import Foundation

/// 내비게이션 스택의 이동 경로 (계획 2절, 4절)
enum AppRoute: Hashable {
    case repoWeb(name: String, url: URL)
}
