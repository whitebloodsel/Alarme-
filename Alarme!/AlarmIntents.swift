//
//  AlarmIntents.swift
//  Alarme!
//
//  Created by Gisella Jayata on 27/03/26.
//

import AlarmKit
import AppIntents

struct StopIntent: LiveActivityIntent {
    func perform() throws -> some IntentResult {
        try AlarmManager.shared.stop(id: UUID(uuidString: alarmID)!)
        return .result()
    }
    
    static var title: LocalizedStringResource = "Stop"
    static var description = IntentDescription("Stop the alarm")
    
    @Parameter(title: "alarmID")
    var alarmID: String
    
    init(alarmID: String) { self.alarmID = alarmID }
    init() { self.alarmID = "" }
}

struct OpenAlarmAppIntent: LiveActivityIntent {
    static var title: LocalizedStringResource = "Open Alarme!"
    
    static var openAppWhenRun: Bool = true

    @Parameter(title: "Alarm ID")
    var alarmID: String

    @Parameter(title: "Target Spawns")
    var targetSpawns: Int

    init() {
        self.alarmID = ""
        self.targetSpawns = 3
    }
    
    init(alarmID: String, targetSpawns: Int) {
        self.alarmID = alarmID
        self.targetSpawns = targetSpawns
    }

    @MainActor
    func perform() async throws -> some IntentResult {
        FlowManager.shared.activeSpawns = targetSpawns
        FlowManager.shared.activeAlarmID = alarmID
        FlowManager.shared.state = .wake
                
        return .result()
    }
}
