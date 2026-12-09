---
paths:
  - "**/*.swift"
---

# import 순서 규칙

import 문은 다음 순서로 작성하며 각 그룹 간에는 빈 줄로 구분합니다.

1. iOS SDK 및 시스템 프레임워크 (예: `Combine`, `Foundation`, `SwiftUI`, `Testing`, `WebKit`)
2. 3rd party 라이브러리 (예: `Alamofire`, `Kingfisher`)
3. 테스트 대상 모듈 (`@testable import GithubSearch`, 테스트 타깃에서만)

- 같은 그룹 안에서는 알파벳 순으로 정렬합니다.
- 해당하는 import가 없는 그룹은 생략하고, 빈 줄도 넣지 않습니다.

```swift
import Foundation
import SwiftUI

import Kingfisher
```

```swift
import Foundation
import Testing

@testable import GithubSearch
```
