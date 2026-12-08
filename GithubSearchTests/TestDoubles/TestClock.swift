//
//  TestClock.swift
//  GithubSearchTests
//
//  Created by 김기현 on 12/8/26.
//

import Foundation

/// 테스트에서 현재 시각을 고정·변경하기 위한 시계. `now`를 UseCase에 주입한다.
final class TestClock {
    var current: Date

    init(_ current: Date) {
        self.current = current
    }

    var now: () -> Date {
        { self.current }
    }
}
