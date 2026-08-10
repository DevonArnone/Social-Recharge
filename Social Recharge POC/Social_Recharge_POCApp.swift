//
//  Social_Recharge_POCApp.swift
//  Social Recharge POC
//
//  Created by Devon Arnone on 3/29/26.
//

import SwiftUI

@main
struct Social_Recharge_POCApp: App {
    @StateObject private var data = AppData()

    var body: some Scene {
        WindowGroup {
            rootView
        }
    }

    @ViewBuilder
    private var rootView: some View {
#if DEBUG
        if ProcessInfo.processInfo.arguments.contains("--readme-detail"),
           let person = data.people.first {
            NavigationStack {
                PersonDetailView(data: data, personID: person.id)
            }
        } else {
            ContentView(
                data: data,
                initiallyShowingAddPerson: ProcessInfo.processInfo.arguments.contains("--readme-add")
            )
        }
#else
        ContentView(data: data)
#endif
    }
}
