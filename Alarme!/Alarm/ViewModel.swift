import AlarmKit
import SwiftUI

@Observable class ViewModel {
    typealias AlarmsMap = [UUID: (Alarm, LocalizedStringResource)]
    @MainActor var alarmsMap = AlarmsMap()
    @ObservationIgnored private let alarmManager = AlarmManager.shared
    
    @MainActor var hasUpcomingAlerts: Bool {
        !alarmsMap.isEmpty
    }
    
    init() { observeAlarms() }
    
    func fetchAlarms() {
        Task {
            do {
                let remoteAlarms = try alarmManager.alarms
                await updateAlarmState(with: remoteAlarms)
            } catch { print("Error: \(error)") }
        }
    }
    
    func scheduleAlarm(with userInput: AlarmForm) {
        Task {
            guard await requestAuthorization() else { return }
            
            let alertContent = AlarmPresentation.Alert(
                title: "Wake Up",
                secondaryButton: .openAppButton,
                secondaryButtonBehavior: .custom,
            )
            
            let countdownContent = AlarmPresentation.Countdown(title: "Snoozing", pauseButton: nil)
            
            let attributes = AlarmAttributes<EmptyAlarmData>(
                presentation: AlarmPresentation(alert: alertContent, countdown: countdownContent),
                metadata: EmptyAlarmData(),
                tintColor: Color("OrangeAlarme")
            )
            
            guard let schedule = userInput.schedule else { return }
            let id = UUID()
            let durationInterval = TimeInterval(userInput.durationMinutes * 60)
            
            let configuration = AlarmManager.AlarmConfiguration<EmptyAlarmData>(
                countdownDuration: .init(preAlert: nil, postAlert: durationInterval),
                schedule: schedule,
                attributes: attributes,
                stopIntent: StopIntent(alarmID: id.uuidString),
                secondaryIntent: OpenAlarmAppIntent(alarmID: id.uuidString)            )
            
            do {
                let alarm = try await alarmManager.schedule(id: id, configuration: configuration)
                await MainActor.run { alarmsMap[id] = (alarm, "Alarm") }
            } catch {
                print("Failed to schedule: \(error)")
            }
        }
    }

    func updateAlarm(_ alarm: AlarmKit.Alarm, with userInput: AlarmForm) {
        Task {
            try? alarmManager.cancel(id: alarm.id)
            scheduleAlarm(with: userInput)
        }
    }
    
    func unscheduleAlarm(with alarmID: UUID) {
        try? alarmManager.cancel(id: alarmID)
        Task { @MainActor in alarmsMap[alarmID] = nil }
    }
    
    private func observeAlarms() {
        Task {
            for await incomingAlarms in alarmManager.alarmUpdates {
                await updateAlarmState(with: incomingAlarms)
            }
        }
    }
    
    @MainActor
    private func updateAlarmState(with remoteAlarms: [Alarm]) {
        remoteAlarms.forEach { updated in
            alarmsMap[updated.id, default: (updated, "Alarm")].0 = updated
        }
        let knownIDs = Set(alarmsMap.keys)
        let incomingIDs = Set(remoteAlarms.map(\.id))
        knownIDs.subtracting(incomingIDs).forEach { alarmsMap[$0] = nil }
    }
    
    private func requestAuthorization() async -> Bool {
        if alarmManager.authorizationState == .notDetermined {
            do {
                let state = try await alarmManager.requestAuthorization()
                return state == .authorized
            } catch {
                return false
            }
        }
        return alarmManager.authorizationState == .authorized
    }
}
