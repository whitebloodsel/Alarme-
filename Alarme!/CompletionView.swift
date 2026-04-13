//
//  CompletionView.swift
//  Alarme!
//
//  Created by Gisella Jayata on 26/03/26.
//

import SwiftUI

struct CompletionView: View {
    
    @Binding var flowState: AlarmFlowState
    @State var showSecondImg = false
    var body: some View {
        
        ZStack {
            Color("BackgroundColor").ignoresSafeArea()
            VStack {
                
                Image("ill_sun")
                    .ignoresSafeArea()
                    .shadow(color: Color.black.opacity(0.2), radius: 7, x: 0, y: 10)
                
                Text("Good Morning!")
                    .font(.system(size: 40, design: .rounded))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 80)
                    .padding(.bottom, 20)
                    .tracking(-0.5)
                    .lineSpacing(-1)
                
                ZStack {
                    Image("ill_happy_ball")
                        .resizable()
                        .scaledToFit()
                        .scaleEffect(1.8)
                        .padding(.top, 110)
                    
                    Image("ill_hands_ball")
                        .resizable()
                        .scaledToFit()
                        .scaleEffect(1.5)
                        .opacity(showSecondImg ? 1 : 0)
                        .offset(y: showSecondImg ? -120 : 0)
                     
                    Button("Start Day") {
                        flowState = .none
                    }
                    .font(.system(size: 20, weight: .semibold, design: .rounded))
                    .foregroundColor(Color.white)
                    .padding(20)
                    .background(Color("OrangeAlarme"))
                    .clipShape(.capsule)
                    .multilineTextAlignment(.center)
                    .padding(.top, 330)
                    .shadow(color: Color.black.opacity(0.2), radius: 5, x: 0, y: 3)
                }
            }
        }
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                withAnimation(.spring(response: 0.6, dampingFraction: 0.7)) {
                    showSecondImg = true
                }
            }
        }
    }
}

#Preview {
    CompletionView(flowState: .constant(.none))
}
