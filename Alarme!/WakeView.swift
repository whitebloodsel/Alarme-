//
//  WakeView.swift
//  Alarme!
//
//  Created by Gisella Jayata on 26/03/26.
//

import SwiftUI

struct WakeView: View {
    
    @Binding var flowState: AlarmFlowState
    @State var startSnoring = false
    
    var body: some View {
        ZStack {
            Color("BackgroundColor").ignoresSafeArea()
            
            VStack{
     
                Text("Wake The Sleepy Head...")
                    .font(.system(size: 40, design: .rounded))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 40)
                    .padding(.top, 50)
                    .tracking(-0.5)
                    .lineSpacing(-1)
                
          
                Image("ill_sleepy_ball")
                    .resizable()
                    .scaledToFit()
                    .scaleEffect(2)
                    .padding(.top, 200)
                    
            }
            
            Color.black
                .opacity(0.3).ignoresSafeArea()
            
            Group {
                Image("Z")
                    .position(x: 270, y: 450)
                    .opacity(startSnoring ? 1 : 0)
                    .animation(.easeInOut(duration: 3).delay(0), value: startSnoring)
                
                Image("Z-2")
                    .position(x: 310, y: 425)
                    .opacity(startSnoring ? 1 : 0)
                    .animation(.easeInOut(duration: 3).delay(1), value: startSnoring)
                
                Image("Z-3")
                    .position(x: 350, y: 400)
                    .opacity(startSnoring ? 1 : 0)
                    .animation(.easeInOut(duration: 3).delay(1.5), value: startSnoring)
            }
        }
        .onAppear {
            startSnoring = true
        }
        
        .task {
                    try? await Task.sleep(nanoseconds: 3_000_000_000)
                    
                    await MainActor.run {
                        withAnimation {
                            FlowManager.shared.state = .arGame
                        }
                    }
                }
    }
}

#Preview {
    WakeView(flowState: .constant(.none))
}
