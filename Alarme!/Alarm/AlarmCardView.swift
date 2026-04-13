//
//  AlarmCardView.swift
//  Alarme!
//
//  Created by Gisella Jayata on 27/03/26.
//

import SwiftUI

struct AlarmCardView: View {
    @Environment(ViewModel.self) private var viewModel
    let alarm: AppAlarmRecord

    private var isAlarmScheduled: Binding<Bool> {
        Binding(
            get: {
                alarm.isActive
            },
            set: { isEnabled in
                viewModel.setAlarmActive(isEnabled, for: alarm)
            }
        )
    }

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(alarm.alertingTime.formatted(.dateTime.hour().minute()))
                    .font(.system(size: 32, weight: .regular, design: .rounded))
                
                HStack(spacing: 4) {
                    ForEach(Locale.autoupdatingCurrent.orderedWeekdays, id: \.self) { weekday in
                        let isSelected = alarm.selectedDays.contains(weekday)
                        
                        Text(String(weekday.rawValue.prefix(1)).localizedUppercase)
                            .font(.system(size: 10, weight: isSelected ? .black : .regular))
                            .foregroundColor(isSelected ? .black : .gray.opacity(0.35))
                    }
                }
            }
            Spacer()
            Toggle("", isOn: isAlarmScheduled)
                .tint(Color("OrangeAlarme"))
                .labelsHidden()
        }
        .padding(.vertical, 20)
        .padding(.horizontal, 25)
        .background(Color("YellowAlarme"))
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .contextMenu {
            Button("Delete", role: .destructive) {
                viewModel.deleteAlarm(with: alarm.id)
            }
        }
    }
}
