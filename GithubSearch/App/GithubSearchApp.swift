//
//  GithubSearchApp.swift
//  GithubSearch
//
//  Created by 김기현 on 12/7/26.
//

import SwiftUI

@main
struct GithubSearchApp: App {
    /// 앱 수명 동안 하나. 의존성 조립과 팩토리 생성은 여기서 한 번만 한다 (계획 2절, 6절 C6)
    @StateObject private var coordinator: AppCoordinator

    init() {
        _coordinator = StateObject(wrappedValue: AppAssembly().makeAppCoordinator())
    }

    var body: some Scene {
        WindowGroup {
            NavigationStack(path: $coordinator.path) {
                SearchView(viewModel: coordinator.searchViewModel, coordinator: coordinator)
                    .navigationDestination(for: AppRoute.self) { route in
                        switch route {
                        case .repoWeb(let name, let url):
                            RepoWebView(name: name, url: url)
                        }
                    }
            }
        }
    }
}
