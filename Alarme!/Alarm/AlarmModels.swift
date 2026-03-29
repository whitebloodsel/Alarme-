//
//  AlarmModels.swift
//  Alarme!
//
//  Created by Gisella Jayata on 27/03/26.
//

import AlarmKit
import SwiftUI

struct EmptyAlarmData: AlarmMetadata, Codable, Sendable {}

extension AlarmButton {
    static var stopButton: Self {
        AlarmButton(text: "Stop Alarm", textColor: .white, systemImageName: "stop.circle.fill")
    }
    static var openAppButton: Self {
            AlarmButton(text: "Open Alarme!", textColor: .black, systemImageName: "arrow.up.right.circle.fill")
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
    var durationMinutes = 5
    var selectedSound: String = "Default"
    
    var schedule: Alarm.Schedule? {
        let dateComponents = Calendar.current.dateComponents([.hour, .minute], from: selectedDate)
        guard let hour = dateComponents.hour, let minute = dateComponents.minute else { return nil }
        
        let time = Alarm.Schedule.Relative.Time(hour: hour, minute: minute)
        return .relative(.init(
            time: time,
            repeats: selectedDays.isEmpty ? .never : .weekly(Array(selectedDays))
        ))
    }
    
    func isSelected(day: Locale.Weekday) -> Bool {
        selectedDays.contains(day)
    }
}
