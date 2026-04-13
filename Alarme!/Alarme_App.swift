//
//  Alarme_App.swift
//  Alarme!
//
//  Created by Gisella Jayata on 23/03/26.
//

import SwiftUI
import Combine

enum AlarmFlowState {
    case none
    case wake
    case arGame
    case completion
}

class FlowManager: ObservableObject {
    static let shared = FlowManager()
    
    @Published var state: AlarmFlowState = .none
    
    @Published var activeSpawns: Int = 3
    
    var activeAlarmID: String = ""
}

@main
struct Alarme_App: App {
    @State private var viewModel = ViewModel()
    @StateObject private var flowManager = FlowManager.shared
        
    var body: some Scene {
        WindowGroup {
            ZStack {
                AlarmView(flowState: $flowManager.state)
                    .environment(viewModel)
                
                if flowManager.state == .wake {
                    WakeView(flowState: $flowManager.state)
                        .transition(.opacity)
                        .zIndex(1)
                } else if flowManager.state == .arGame {
                    
                    ARGameView(
                        flowState: $flowManager.state,
                        maxSpawns: flowManager.activeSpawns
                    )
                    .transition(.opacity)
                    .zIndex(2)
                    
                } else if flowManager.state == .completion {
                    CompletionView(flowState: $flowManager.state)
                        .transition(.opacity)
                        .zIndex(3)
                }
            }
            .animation(.easeInOut, value: flowManager.state)
        }
    }
}
