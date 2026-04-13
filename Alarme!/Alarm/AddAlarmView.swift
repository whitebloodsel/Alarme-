import SwiftUI
import AlarmKit
import UIKit

struct AddAlarmView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(ViewModel.self) private var viewModel
    
    let alarmToEdit: AppAlarmRecord?
    @State private var userInput = AlarmForm()
    
    init(alarmToEdit: AppAlarmRecord? = nil) {
        self.alarmToEdit = alarmToEdit
        
        if let alarm = alarmToEdit {
            _userInput = State(initialValue: AlarmForm(from: alarm))
        } else {
            _userInput = State(initialValue: AlarmForm())
        }
    }
    
    var body: some View {
        ZStack {
            Color("BackgroundColor").ignoresSafeArea()
            
            VStack(spacing: 30) {
                
                HStack {
                    Button(action: {
                        dismiss()
                    }) {
                        Image(systemName: "xmark")
                            .font(.title2.bold())
                            .foregroundColor(Color.gray)
                            .padding(15)
                            .background(Color.gray.opacity(0.15))
                            .clipShape(Circle())
                    }
                    
                    Spacer()
                    
                    Button(action: {
                        if let alarm = alarmToEdit {
                            viewModel.updateAlarm(alarm, with: userInput)
                        } else {
                            viewModel.scheduleAlarm(with: userInput)
                        }
                        dismiss()
                    }) {
                        Image(systemName: "checkmark")
                            .font(.title2.bold())
                            .foregroundColor(.white)
                            .padding(15)
                            .background(Color("OrangeAlarme"))
                            .clipShape(Circle())
                    }
                    
                }
                .padding(.top, 55)
                .padding(.bottom, 30)
                .padding(.horizontal, 30)
                
                HStack(spacing: 12) {
                    CircularPicker(base: 24, value: Binding(
                        get: { Calendar.current.component(.hour, from: userInput.selectedDate) },
                        set: { newHour in
                            var components = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: userInput.selectedDate)
                            components.hour = newHour
                            userInput.selectedDate = Calendar.current.date(from: components) ?? Date()
                        }
                    ), mirror: false) { val in
                        Text(String(format: "%02d", val))
                            .font(.system(size: 35, design: .rounded))
                    }
                    .frame(maxWidth: .infinity)
                    
                    CircularPicker(base: 60, value: Binding(
                        get: { Calendar.current.component(.minute, from: userInput.selectedDate) },
                        set: { newMin in
                            var components = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: userInput.selectedDate)
                            components.minute = newMin
                            userInput.selectedDate = Calendar.current.date(from: components) ?? Date()
                        }
                    ), mirror: true) { val in
                        Text(String(format: "%02d", val))
                            .font(.system(size: 35, design: .rounded))
                    }
                    .frame(maxWidth: .infinity)
                }
                .frame(height: 300)
                .padding(.horizontal, 20)
                .padding(.bottom, 30)
                
                HStack(spacing: 10) {
                    ForEach(Locale.autoupdatingCurrent.orderedWeekdays, id: \.self) { weekday in
                        let isSelected = userInput.isSelected(day: weekday)
                        Button(action: {
                            if isSelected {
                                userInput.selectedDays.remove(weekday)
                            } else {
                                userInput.selectedDays.insert(weekday)
                            }
                        }) {
                            Text(String(weekday.rawValue.prefix(1)).localizedUppercase)
                                .font(.system(size: 16, weight: .bold))
                                .foregroundColor(isSelected ? .white : Color.gray)
                                .frame(width: 40, height: 40)
                                .background(isSelected ? Color("OrangeAlarme") :                         Color.gray.opacity(0.15))
                                .clipShape(Circle())
                        }
                    }
                }
                
                HStack() {
                    Text("Characters to find")
                        .font(.system(size: 18, weight: .medium))
                    
                    Spacer()
                    
                    Picker("Difficulty", selection: $userInput.targetSpawns) {
                        Text("1").tag(1 as Int)
                        Text("2").tag(2 as Int)
                        Text("3").tag(3 as Int)
                        Text("4").tag(4 as Int)
                        Text("5").tag(5 as Int)
                    }
                    .pickerStyle(.menu)
                    .tint(.gray)
                }
                .padding(.top, 10)
                .padding(.horizontal, 35)
                
                
                Spacer()
                
                if let alarm = alarmToEdit {
                    Button(action: {
                        viewModel.deleteAlarm(with: alarm.id)
                        dismiss()
                    }) {
                        Text("Delete")
                            .foregroundColor(.white)
                            .fontWeight(.medium)
                            .padding(.vertical, 15)
                            .padding(.horizontal, 40)
                            .background(Color.red.opacity(0.9))
                            .clipShape(Capsule())
                    }
                    .padding(.bottom, 30)
                }
            }
        }
    }
}

struct WheelPickerConfig {
    var activeTint: Color = .black
    var radius: CGFloat = 160
}

struct CircularPicker<Label: View>: View {
    let base: Int
    @Binding var value: Int
    var config = WheelPickerConfig()
    var mirror: Bool
    let label: (Int) -> Label
    
    @State private var scrollID: Int?
    
    var ticks: [Int] {
        stride(from: -50, through: base + 50, by: 1).map { $0 }
    }
    
    var body: some View {
        GeometryReader { proxy in

            let parentWidth = proxy.size.width
            
            ZStack(alignment: .center) {
                
                Image("ill_time_picker")
                    .resizable()
                    .scaledToFill()
                    .scaleEffect(1.2)
                    .position(x: mirror ? parentWidth : 0, y: 150)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                
                ScrollView(.vertical, showsIndicators: false) {
                    LazyVStack(spacing: 0) {
                        ForEach(ticks, id: \.self) { tickValue in
                            TickView(value: tickValue, base: base, config: config, mirror: mirror, label: label)
                                .frame(height: 55)
                                .id(tickValue)
                        }
                    }
                    .scrollTargetLayout()
                }
                .scrollPosition(id: $scrollID, anchor: .center)
                .scrollTargetBehavior(.viewAligned)
                .frame(width: parentWidth, height: 300)
                
                .onChange(of: scrollID) { oldID, newID in
                    if let newID = newID {
                        let continuousValue = (newID % base + base) % base
                        if value != continuousValue {
                            value = continuousValue
                        }
                    }
                }
                .onAppear {
                    scrollID = value
                }
            }
        }
        .frame(height: 300)
    }
}

struct TickView<Label: View>: View {
    let value: Int
    let base: Int
    let config: WheelPickerConfig
    let mirror: Bool
    let label: (Int) -> Label
    
    var body: some View {
        GeometryReader { proxy in
            let parentWidth = proxy.size.width
            let midY = proxy.frame(in: .scrollView).midY
            
            let centerDistance = midY - 150.0
            
            let matchingRadius: CGFloat = 120.0
            
            let safeY = min(abs(centerDistance), matchingRadius)
            let xOffset = sqrt(pow(matchingRadius, 2) - pow(safeY, 2))
            
            let xPosition = mirror ? (parentWidth - xOffset) : xOffset
            
            let continuousValue = (value % base + base) % base
            let isCentered = abs(centerDistance) < 25
            
            ZStack(alignment: .center) {
                label(continuousValue)
                    .foregroundColor(config.activeTint)
                    .fontWeight(isCentered ? .bold : .regular)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .position(x: xPosition, y: proxy.size.height / 2)
            .opacity(1.0 - Double(abs(centerDistance) / 140.0))
        }
    }
}
