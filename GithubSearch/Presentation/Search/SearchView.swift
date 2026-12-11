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
    /// 검색창 활성 여부. 검색 홈에서 최근 검색어를 고르면 활성으로 바꾼다 (S21)
    @State private var isSearchPresented = false

    init(viewModel: SearchViewModel, coordinator: Coordinator) {
        self.viewModel = viewModel
        self.coordinator = coordinator
    }

    var body: some View {
        content
            .navigationTitle("Search")
            .searchable(
                text: queryBinding,
                isPresented: $isSearchPresented,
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

    /// 최근 검색어·자동완성 후보 선택.
    private func select(_ keyword: String) {
        viewModel.send(.select(keyword: keyword))
        if isSearchPresented {
            UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
        } else {
            isSearchPresented = true
        }
    }

    // MARK: - 최근 검색 모드

    private var recentList: some View {
        Group {
            // 최근 검색어가 없으면 영역 전체(제목, 전체삭제 포함)를 표시하지 않는다 (S15).
            // 빈 목록도 그리지 않는다: iOS 17에서는 빈 목록으로 처음 그려진 뒤 최근 검색어가 채워지면
            // 큰 제목이 접힌 채로 시작하므로, 목록은 내용이 있을 때만 그린다
            if viewModel.state.recentSearches.isEmpty {
                Color.clear
            } else {
                List {
                    Section {
                        ForEach(viewModel.state.recentSearches, id: \.keyword) { search in
                            RecentSearchRow(
                                keyword: search.keyword,
                                onSelect: { select(search.keyword) },
                                onDelete: { viewModel.send(.delete(keyword: search.keyword)) }
                            )
                            // 예시 이미지처럼 행 사이 구분선을 두지 않는다
                            .listRowSeparator(.hidden)
                        }
                    } header: {
                        Text("최근 검색")
                            .font(.headline)
                            .foregroundStyle(.primary)
                            .textCase(nil)
                    } footer: {
                        // 예시 이미지처럼 목록 아래 오른쪽에 둔다
                        HStack {
                            Spacer()
                            Button("전체삭제") {
                                viewModel.send(.deleteAllTapped)
                            }
                            .font(.subheadline)
                        }
                    }
                    // 섹션 위아래(`전체삭제` 아래 포함) 구분선도 두지 않는다
                    .listSectionSeparator(.hidden)
                }
                .listStyle(.plain)
            }
        }
        .alert("최근 검색어를 모두 삭제할까요?", isPresented: deleteAllConfirmationBinding) {
            Button("삭제", role: .destructive) {
                viewModel.send(.deleteAll)
            }
            Button("취소", role: .cancel) {
                viewModel.send(.deleteAllCancelled)
            }
        }
    }

    /// 전체삭제 확인 표시. 닫힘은 버튼 동작(`.deleteAll`, `.deleteAllCancelled`)이 상태에 반영한다
    private var deleteAllConfirmationBinding: Binding<Bool> {
        Binding(
            get: { viewModel.state.isDeleteAllConfirmationPresented },
            set: { isPresented in
                if !isPresented && viewModel.state.isDeleteAllConfirmationPresented {
                    viewModel.send(.deleteAllCancelled)
                }
            }
        )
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
        // 예시 이미지처럼 삭제 버튼을 검색어 바로 옆에 둔다
        HStack(spacing: 8) {
            Button(action: onSelect) {
                Text(keyword)
                    .foregroundStyle(.primary)
                    .contentShape(Rectangle())
            }
            // 한 행에 버튼이 둘이라 각각 따로 눌리도록 borderless로 둔다
            .buttonStyle(.borderless)

            Button(action: onDelete) {
                Image(systemName: "xmark")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .frame(width: 20, height: 20)
                    .background(Circle().fill(Color.secondary.opacity(0.15)))
                    .contentShape(Circle())
            }
            .buttonStyle(.borderless)
            .accessibilityLabel("\(keyword) 삭제")

            Spacer(minLength: 0)
        }
    }
}
