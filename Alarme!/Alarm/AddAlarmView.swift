import SwiftUI
import AlarmKit

struct AddAlarmView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(ViewModel.self) private var viewModel
    
    let alarmToEdit: AlarmKit.Alarm?
    @State private var userInput = AlarmForm()
    
    init(alarmToEdit: AlarmKit.Alarm? = nil) {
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
                .padding(.top, 65)
                
                HStack() {
                    Picker("Hour", selection: Binding(
                        get: { Calendar.current.component(.hour, from: userInput.selectedDate) },
                        set: { newHour in
                            var components = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: userInput.selectedDate)
                            components.hour = newHour
                            userInput.selectedDate = Calendar.current.date(from: components) ?? Date()
                        }
                    )) {
                        ForEach(0..<24, id: \.self) { hour in
                            Text(String(format: "%02d", hour)).font(.system(size: 35))
                        }
                    }
                    .pickerStyle(.wheel)
                    .frame(maxWidth: .infinity)
                    
                    Picker("Minute", selection: Binding(
                        get: { Calendar.current.component(.minute, from: userInput.selectedDate) },
                        set: { newMin in
                            var components = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: userInput.selectedDate)
                            components.minute = newMin
                            userInput.selectedDate = Calendar.current.date(from: components) ?? Date()
                        }
                    )){
                        ForEach(0..<60, id: \.self) { min in
                            Text(String(format: "%02d", min)).font(.system(size: 35))
                        }
                    }
                    .pickerStyle(.wheel)
                    .frame(maxWidth: .infinity)
                }
                .frame(height: 300)
                .padding(.horizontal, 20)
                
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
                                .foregroundColor(isSelected ? .white : .black)
                                .frame(width: 40, height: 40)
                                .background(isSelected ? Color("OrangeAlarme") : Color("YellowAlarme"))
                                .clipShape(Circle())
                        }
                    }
                }
                
                VStack(spacing: 20) {
                    
                    HStack {
                        Text("Max Duration")
                        Spacer()
                        Picker("", selection: $userInput.durationMinutes) {
                            Text("5 min").tag(5)
                            Text("10 min").tag(10)
                            Text("15 min").tag(15)
                        }
                        .tint(.gray)
                    }
                }
                .padding(.horizontal, 40)
                .font(.system(size: 18))
                
                Spacer()
                
                Button("Cancel") { dismiss() }
                    .foregroundColor(.white)
                    .padding(.vertical, 15)
                    .padding(.horizontal, 40)
                    .background(Color(.red))
                    .clipShape(Capsule())
                    .padding(.bottom, 30)
            }
        }
    }
}

extension AlarmForm {
    init(from alarm: AlarmKit.Alarm) {
        self.init()
        
        if let alertingTime = alarm.alertingTime {
            self.selectedDate = alertingTime
        }
        
        if let schedule = alarm.schedule,
           case .relative(let relative) = schedule,
           case .weekly(let days) = relative.repeats {
            self.selectedDays = Set(days)
        }
        
        if let postAlert = alarm.countdownDuration?.postAlert {
            self.durationMinutes = Int(postAlert / 60)
        }
    }
}

struct CircularPicker: View {
    let range: Range<Int>
    @Binding var selection: Int
    let alignment: HorizontalAlignment
    
    @State private var dragOffset: CGFloat = 0
    
    // Adjusted constants for a better fit
    private let listHeight: CGFloat = 400
    private let radius: CGFloat = 350
    private let spacing: CGFloat = 50 // Space between numbers

    var body: some View {
        ZStack {
            // The Curved Edge (Visual only)
            Circle()
                .stroke(Color("OrangeAlarme"), lineWidth: 1.5)
                .background(Circle().fill(Color("YellowAlarme").opacity(0.3)))
                .frame(width: radius * 2, height: radius * 2)
                // Position the circle center off-screen to create the arc
                .offset(x: alignment == .leading ? -radius * 0.85 : radius * 0.85)

            // The Numbers along the curve
            ForEach(Array(range), id: \.self) { value in
                let index = CGFloat(value)
                let currentSelection = CGFloat(selection) - (dragOffset / spacing)
                let diff = index - currentSelection
                
                // Only render numbers close to the center for performance
                if abs(diff) < 5 {
                    Text(String(format: "%02d", value))
                        .font(.system(size: 45, weight: .bold))
                        .foregroundColor(.black)
                        // This math places them on the arc
                        .offset(x: alignment == .leading ? -radius * 0.78 : radius * 0.78)
                        .rotationEffect(.degrees(Double(diff * 18))) // Curve intensity
                        .opacity(1.0 - abs(Double(diff) * 0.3)) // Fade out top/bottom
                }
            }
        }
        .frame(height: listHeight)
        .contentShape(Rectangle()) // Makes the whole side touchable
        .gesture(
            DragGesture()
                .onChanged { value in
                    dragOffset = value.translation.height
                }
                .onEnded { value in
                    let velocity = value.predictedEndTranslation.height
                    let totalDrag = value.translation.height + (velocity / 2)
                    let itemsMoved = Int(round(totalDrag / spacing))
                    
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                        selection = (selection - itemsMoved) % range.count
                        if selection < 0 { selection += range.count }
                        dragOffset = 0
                    }
                    UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                }
        )
    }
}
