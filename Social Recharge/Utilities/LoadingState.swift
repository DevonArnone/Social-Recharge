//
//  LoadingState.swift
//  Social Recharge
//
//  Created by Devon Arnone on 4/8/26.
//

import Foundation

enum LoadingState<T> {
    case idle
    case loading
    case loaded(T)
    case failed(Error)

    var isLoading: Bool {
        if case .loading = self { return true }
        return false
    }

    var value: T? {
        if case .loaded(let val) = self { return val }
        return nil
    }
}
