//
//  AlarmCardView.swift
//  Alarme!
//
//  Created by Gisella Jayata on 27/03/26.
//

import SwiftUI
import AlarmKit

struct AlarmCardView: View {
    @Environment(ViewModel.self) private var viewModel
    var alarm: AlarmKit.Alarm
    @State private var isEnabled = true
    
    var activeDays: Set<Locale.Weekday> {
        guard let schedule = alarm.schedule else { return [] }
        
        if case .relative(let relative) = schedule,
           case .weekly(let days) = relative.repeats {
            return Set(days)
        }
        return []
    }
    
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                if let alertingTime = alarm.alertingTime {
                    Text(alertingTime.formatted(.dateTime.hour().minute()))
                        .font(.system(size: 32, weight: .regular, design: .rounded))
                } else {
                    Text("--:--")
                }
                
                HStack(spacing: 4) {
                    ForEach(Locale.autoupdatingCurrent.orderedWeekdays, id: \.self) { weekday in
                        let isSelected = activeDays.contains(weekday)
                        
                        Text(String(weekday.rawValue.prefix(1)).localizedUppercase)
                            .font(.system(size: 10, weight: isSelected ? .black : .regular))
                            .foregroundColor(isSelected ? .black : .gray.opacity(0.4))
                    }
                }
            }
            Spacer()
            Toggle("", isOn: $isEnabled)
                .tint(Color("OrangeAlarme"))
                .labelsHidden()
        }
        .padding(.vertical, 20)
        .padding(.horizontal, 25)
        .background(Color("YellowAlarme"))
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .contextMenu {
            Button("Delete", role: .destructive) {
                viewModel.unscheduleAlarm(with: alarm.id)
            }
        }
    }
}
