//
//  GithubSearchApp.swift
//  GithubSearch
//
//  Created by 김기현 on 12/7/26.
//

import SwiftUI

@main
struct GithubSearchApp: App {
    var body: some Scene {
        WindowGroup {
            SearchView(
                viewModel: AppAssembly.makeSearchViewModel(),
                resultViewModelFactory: AppAssembly.makeSearchResultViewModelFactory()
            )
        }
    }
}
