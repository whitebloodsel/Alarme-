import SwiftUI
import AlarmKit

struct AlarmView: View {
    @Environment(ViewModel.self) private var viewModel
    @State private var showAddSheet = false
    @State private var selectedAlarm: AlarmKit.Alarm?
    
    var body: some View {
        ZStack {
            Color("BackgroundColor").ignoresSafeArea()
            
            VStack(spacing: 0) {
                Image("ill_happy_upside")
                    .resizable()
                    .scaledToFit()
                    .ignoresSafeArea(edges: .top)
                
                HStack {
                    Text("Alarm")
                        .font(.system(size: 40, weight: .regular, design: .rounded))
                    Spacer()
                    Button(action: { showAddSheet = true }) {
                        Image(systemName: "plus.circle.fill")
                            .foregroundColor(Color("OrangeAlarme"))
                            .font(.system(size: 45))
                    }
                }
                .padding(.horizontal, 40)
                .padding(.bottom, 20)
                
                ScrollView {
                    VStack(spacing: 15) {
                        if viewModel.hasUpcomingAlerts {
                            let alarms = Array(viewModel.alarmsMap.values)
                            ForEach(alarms, id: \.0.id) { alarmData in
                                Button {
                                    selectedAlarm = alarmData.0
                                } label: {
                                    AlarmCardView(alarm: alarmData.0)
                                }
                                .buttonStyle(.plain)
                            }
                        } else {
                            Text("No Alarms Set")
                                .foregroundColor(.gray)
                                .padding(.top, 130)
                        }
                    }
                    .padding(.horizontal, 30)
                }
            }
            .onAppear { viewModel.fetchAlarms() }
            
            .sheet(isPresented: $showAddSheet) {
                AddAlarmView()
                    .environment(viewModel)
            }
            
            .sheet(item: $selectedAlarm) { alarm in
                AddAlarmView(alarmToEdit: alarm)
                    .environment(viewModel)
            }
        }
    }
}

#Preview {
    AlarmView()
        .environment(ViewModel())
}
