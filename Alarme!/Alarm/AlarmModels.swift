//
//  AlarmModels.swift
//  Alarme!
//
//  Created by Gisella Jayata on 27/03/26.
//

import AlarmKit
import SwiftUI

struct EmptyAlarmData: AlarmMetadata, Codable, Sendable {}

struct AppAlarmRecord: Identifiable, Codable, Hashable {
    var id: UUID
    var hour: Int
    var minute: Int
    var weekdayRawValues: [String]
    var targetSpawns: Int
    var selectedSound: String
    var isActive: Bool

    init(id: UUID = UUID(), form: AlarmForm, isActive: Bool) {
        self.id = id
        self.hour = Calendar.current.component(.hour, from: form.selectedDate)
        self.minute = Calendar.current.component(.minute, from: form.selectedDate)
        self.weekdayRawValues = Locale.autoupdatingCurrent.orderedWeekdays
            .filter { form.selectedDays.contains($0) }
            .map(\.rawValue)
        self.targetSpawns = form.targetSpawns
        self.selectedSound = form.selectedSound
        self.isActive = isActive
    }

    init(alarm: AlarmKit.Alarm, targetSpawns: Int, isActive: Bool = true) {
        self.init(
            id: alarm.id,
            form: AlarmForm(from: alarm, targetSpawns: targetSpawns),
            isActive: isActive
        )
    }

    var selectedDate: Date {
        var components = Calendar.current.dateComponents([.year, .month, .day], from: .now)
        components.hour = hour
        components.minute = minute
        return Calendar.current.date(from: components) ?? .now
    }

    var selectedDays: Set<Locale.Weekday> {
        Set(weekdayRawValues.compactMap(Locale.Weekday.init(rawValue:)))
    }

    var alertingTime: Date {
        selectedDate
    }

    var form: AlarmForm {
        AlarmForm(
            selectedDate: selectedDate,
            selectedDays: selectedDays,
            targetSpawns: targetSpawns,
            selectedSound: selectedSound
        )
    }
}

extension Alarm {
    var alertingTime: Date? {
        guard let schedule else { return nil }
        
        switch schedule {
        case .fixed(let date):
            return date
        case .relative(let relative):
            var components = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: Date())
            components.hour = relative.time.hour
            components.minute = relative.time.minute
            return Calendar.current.date(from: components)
        @unknown default:
            return nil
        }
    }
}

extension Locale {
    var orderedWeekdays: [Locale.Weekday] {
        let days: [Locale.Weekday] = [.sunday, .monday, .tuesday, .wednesday, .thursday, .friday, .saturday]
        if let firstDayIdx = days.firstIndex(of: firstDayOfWeek), firstDayIdx != 0 {
            return Array(days[firstDayIdx...] + days[0..<firstDayIdx])
        }
        return days
    }
}

struct AlarmForm {
    var selectedDate = Date.now
    var selectedDays = Set<Locale.Weekday>()
    var targetSpawns: Int = 3
    var selectedSound: String = "Default"
    
    var schedule: Alarm.Schedule? {
            let dateComponents = Calendar.current.dateComponents([.hour, .minute], from: selectedDate)
            guard let hour = dateComponents.hour, let minute = dateComponents.minute else { return nil }
            
            let time = Alarm.Schedule.Relative.Time(hour: hour, minute: minute)
            
            let chronologicalDays = Locale.autoupdatingCurrent.orderedWeekdays.filter { selectedDays.contains($0) }
            
            return .relative(.init(
                time: time,
                repeats: selectedDays.isEmpty ? .never : .weekly(chronologicalDays) 
            ))
        }
    
    func isSelected(day: Locale.Weekday) -> Bool {
        selectedDays.contains(day)
    }
}

extension AlarmForm {
    init(from alarm: AlarmKit.Alarm, targetSpawns: Int = 3) {
        self.init()

        if let alertingTime = alarm.alertingTime {
            selectedDate = alertingTime
        }

        if let schedule = alarm.schedule,
           case .relative(let relative) = schedule,
           case .weekly(let days) = relative.repeats {
            selectedDays = Set(days)
        }

        self.targetSpawns = targetSpawns
    }

    init(from record: AppAlarmRecord) {
        self = record.form
    }
}
