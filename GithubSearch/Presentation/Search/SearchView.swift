//
//  SearchView.swift
//  GithubSearch
//
//  Created by 김기현 on 12/9/26.
//

import SwiftUI

/// 검색 화면 (계획 5절). 화면은 `send(_:)`로 동작을 보내고 `state`만 읽는다 (계획 6절).
/// ViewModel은 소유자가 만든 객체를 관찰만 하고, 결과 화면은 Coordinator가 준다.
/// 내비게이션 스택은 App이 구성한다 (이동·의존성 전달 계획 2절, 4절)
struct SearchView<Coordinator: SearchCoordinator>: View {
    @ObservedObject private var viewModel: SearchViewModel
    private let coordinator: Coordinator

    init(viewModel: SearchViewModel, coordinator: Coordinator) {
        self.viewModel = viewModel
        self.coordinator = coordinator
    }

    var body: some View {
        content
            .navigationTitle("Search")
            .searchable(
                text: queryBinding,
                placement: .navigationBarDrawer(displayMode: .always),
                prompt: "저장소 검색"
            )
            .onSubmit(of: .search) {
                viewModel.send(.submit)
            }
            .onAppear {
                viewModel.send(.onAppear)
            }
    }

    /// 사용자가 검색창을 편집할 때만 `.queryChanged`를 보낸다.
    /// 제출·선택으로 ViewModel이 바꾼 query는 이 setter를 거치지 않는다 (S9 예외)
    private var queryBinding: Binding<String> {
        Binding(
            get: { viewModel.state.query },
            set: { viewModel.send(.queryChanged($0)) }
        )
    }

    @ViewBuilder
    private var content: some View {
        switch viewModel.state.mode {
        case .recent:
            recentList
        case .autocomplete:
            autocompleteList
        case .result(let submission):
            // 결과 ViewModel은 Coordinator가 제출별로 보관한다(C1~C3).
            // 제출마다 결과 영역의 화면 상태(스크롤 위치 등)를 새로 시작한다 (S10, C7)
            coordinator.resultView(for: submission)
                .id(submission.id)
        }
    }

    /// 최근 검색어·자동완성 후보 선택. 검색하면서 키보드를 내린다 (키보드 내림 계획 K4).
    /// 검색창의 포커스만 해제하므로 검색어는 바뀌지 않는다. iOS 17에는 검색창 포커스를 다루는 SwiftUI API가 없어 응답자 해제를 보낸다
    private func select(_ keyword: String) {
        viewModel.send(.select(keyword: keyword))
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    }

    // MARK: - 최근 검색 모드

    private var recentList: some View {
        List {
            // 최근 검색어가 없으면 영역 전체(제목, 전체삭제 포함)를 표시하지 않는다 (S15)
            if !viewModel.state.recentSearches.isEmpty {
                Section {
                    ForEach(viewModel.state.recentSearches, id: \.keyword) { search in
                        RecentSearchRow(
                            keyword: search.keyword,
                            onSelect: { select(search.keyword) },
                            onDelete: { viewModel.send(.delete(keyword: search.keyword)) }
                        )
                    }
                } header: {
                    HStack {
                        Text("최근 검색")
                            .font(.headline)
                            .foregroundStyle(.primary)
                        Spacer()
                        Button("전체삭제") {
                            viewModel.send(.deleteAll)
                        }
                        .font(.subheadline)
                    }
                    .textCase(nil)
                }
            }
        }
        .listStyle(.plain)
    }

    // MARK: - 자동완성 모드

    private var autocompleteList: some View {
        List(viewModel.state.suggestions, id: \.keyword) { search in
            Button {
                select(search.keyword)
            } label: {
                HStack {
                    Text(search.keyword)
                        .foregroundStyle(.primary)
                    Spacer()
                    Text(SearchDateText.text(for: search.searchedAt))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .listStyle(.plain)
    }
}

// MARK: - 행

private struct RecentSearchRow: View {
    let keyword: String
    let onSelect: () -> Void
    let onDelete: () -> Void

    var body: some View {
        HStack {
            Button(action: onSelect) {
                Text(keyword)
                    .foregroundStyle(.primary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
            }
            // 한 행에 버튼이 둘이라 각각 따로 눌리도록 borderless로 둔다
            .buttonStyle(.borderless)

            Button(action: onDelete) {
                Image(systemName: "xmark")
                    .foregroundStyle(.secondary)
            }
            .buttonStyle(.borderless)
            .accessibilityLabel("\(keyword) 삭제")
        }
    }
}
