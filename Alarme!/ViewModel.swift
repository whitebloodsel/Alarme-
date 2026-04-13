import AlarmKit
import SwiftUI
import Foundation
import ActivityKit

struct GameAlarmData: Codable, Sendable, AlarmMetadata {
    var targetSpawns: Int
}

@Observable class ViewModel {
    typealias AlarmsMap = [UUID: Alarm]

    var alarmsMap = AlarmsMap()
    var storedAlarms = [AppAlarmRecord]() {
        didSet { persistStoredAlarms() }
    }

    @ObservationIgnored private let alarmManager = AlarmManager.shared
    @ObservationIgnored private let alarmsStorageKey = "storedAppAlarms"

    var hasUpcomingAlerts: Bool {
        !storedAlarms.isEmpty
    }

    var alarmRecords: [AppAlarmRecord] {
        storedAlarms.sorted {
            if $0.hour == $1.hour {
                return $0.minute < $1.minute
            }
            return $0.hour < $1.hour
        }
    }

    init() {
        loadStoredAlarms()
        observeAlarms()
    }

    func fetchAlarms() {
        Task {
            do {
                let remoteAlarms = try alarmManager.alarms
                await MainActor.run {
                    updateAlarmState(with: remoteAlarms)
                }
            } catch {
                print("Error: \(error)")
            }
        }
    }

    func scheduleAlarm(with userInput: AlarmForm) {
        let record = AppAlarmRecord(form: userInput, isActive: true)
        upsertStoredAlarm(record)

        Task {
            await scheduleStoredAlarm(record)
        }
    }

    func updateAlarm(_ record: AppAlarmRecord, with userInput: AlarmForm) {
        let updatedRecord = AppAlarmRecord(id: record.id, form: userInput, isActive: record.isActive)
        upsertStoredAlarm(updatedRecord)

        if updatedRecord.isActive {
            try? alarmManager.cancel(id: updatedRecord.id)
            alarmsMap[updatedRecord.id] = nil

            Task {
                await scheduleStoredAlarm(updatedRecord)
            }
        }
    }

    func setAlarmActive(_ isActive: Bool, for record: AppAlarmRecord) {
        guard var storedRecord = storedAlarm(with: record.id) else { return }

        storedRecord.isActive = isActive
        upsertStoredAlarm(storedRecord)

        if isActive {
            Task {
                await scheduleStoredAlarm(storedRecord)
            }
        } else {
            try? alarmManager.cancel(id: record.id)
            alarmsMap[record.id] = nil
        }
    }

    func unscheduleAlarm(with alarmID: UUID) {
        guard let record = storedAlarm(with: alarmID) else { return }
        setAlarmActive(false, for: record)
    }

    func deleteAlarm(with alarmID: UUID) {
        try? alarmManager.cancel(id: alarmID)
        alarmsMap[alarmID] = nil
        storedAlarms.removeAll { $0.id == alarmID }
        UserDefaults.standard.removeObject(forKey: alarmID.uuidString)
    }

    private func observeAlarms() {
        Task {
            for await incomingAlarms in alarmManager.alarmUpdates {
                await MainActor.run {
                    updateAlarmState(with: incomingAlarms)
                }
            }
        }
    }

    @MainActor
    private func updateAlarmState(with remoteAlarms: [Alarm]) {
        alarmsMap = Dictionary(uniqueKeysWithValues: remoteAlarms.map { ($0.id, $0) })

        let remoteIDs = Set(remoteAlarms.map(\.id))

        for alarm in remoteAlarms {
            let savedTargetSpawns = storedAlarm(with: alarm.id)?.targetSpawns
                ?? UserDefaults.standard.integer(forKey: alarm.id.uuidString)
            let targetSpawns = savedTargetSpawns > 0 ? savedTargetSpawns : 3

            upsertStoredAlarm(
                AppAlarmRecord(alarm: alarm, targetSpawns: targetSpawns, isActive: true)
            )
        }

        for index in storedAlarms.indices {
            storedAlarms[index].isActive = remoteIDs.contains(storedAlarms[index].id)
        }
    }

    private func scheduleStoredAlarm(_ record: AppAlarmRecord) async {
        guard await requestAuthorization() else {
            await MainActor.run {
                setStoredAlarmActive(false, for: record.id)
            }
            return
        }

        let alertContent = AlarmPresentation.Alert(
            title: "Wake Up",
            secondaryButton: AlarmButton(
                text: "Open Alarme!",
                textColor: .black,
                systemImageName: "gamecontroller"
            ),
            secondaryButtonBehavior: .custom
        )

        let attributes = AlarmAttributes<GameAlarmData>(
            presentation: AlarmPresentation(alert: alertContent, countdown: nil),
            metadata: GameAlarmData(targetSpawns: record.targetSpawns),
            tintColor: Color("OrangeAlarme")
        )

        guard let schedule = record.form.schedule else {
            await MainActor.run {
                setStoredAlarmActive(false, for: record.id)
            }
            return
        }

        let configuration = AlarmManager.AlarmConfiguration<GameAlarmData>(
            countdownDuration: nil,
            schedule: schedule,
            attributes: attributes,
            stopIntent: StopIntent(alarmID: record.id.uuidString),
            secondaryIntent: OpenAlarmAppIntent(
                alarmID: record.id.uuidString,
                targetSpawns: record.targetSpawns
            ),
            sound: .default
        )

        do {
            let alarm = try await alarmManager.schedule(id: record.id, configuration: configuration)
            UserDefaults.standard.set(record.targetSpawns, forKey: record.id.uuidString)

            await MainActor.run {
                alarmsMap[record.id] = alarm
                setStoredAlarmActive(true, for: record.id)
            }
        } catch {
            print("Failed to schedule: \(error)")

            await MainActor.run {
                setStoredAlarmActive(false, for: record.id)
            }
        }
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

    private func loadStoredAlarms() {
        guard
            let data = UserDefaults.standard.data(forKey: alarmsStorageKey),
            let decoded = try? JSONDecoder().decode([AppAlarmRecord].self, from: data)
        else {
            return
        }

        storedAlarms = decoded
    }

    private func persistStoredAlarms() {
        guard let data = try? JSONEncoder().encode(storedAlarms) else { return }
        UserDefaults.standard.set(data, forKey: alarmsStorageKey)
    }

    private func storedAlarm(with id: UUID) -> AppAlarmRecord? {
        storedAlarms.first { $0.id == id }
    }

    private func upsertStoredAlarm(_ record: AppAlarmRecord) {
        if let index = storedAlarms.firstIndex(where: { $0.id == record.id }) {
            storedAlarms[index] = record
        } else {
            storedAlarms.append(record)
        }
    }

    private func setStoredAlarmActive(_ isActive: Bool, for id: UUID) {
        guard let index = storedAlarms.firstIndex(where: { $0.id == id }) else { return }
        storedAlarms[index].isActive = isActive
    }
}
