import SwiftUI
import RealityKit
import ARKit
import AlarmKit
import AVFoundation

struct ARGameView: View {
    @Binding var flowState: AlarmFlowState
    
    @State private var charactersFound = 0
    @State private var showInstructions = false
    
    let maxSpawns: Int
    
    var body: some View {
        
        ZStack {
            ARViewContainer(charactersFound: $charactersFound, maxSpawns: maxSpawns)
                .ignoresSafeArea()
            
            
            VStack {
                HStack(alignment: .center) {
                    
                    counterSticker
                    
                    Spacer()
                    
                    Button(action: {
                        withAnimation(.spring()) { showInstructions.toggle() }
                    }) {
                        Image(systemName: "info.circle.fill")
                            .font(.system(size: 30))
                            .foregroundColor(Color("OrangeAlarme"))
                            .background(Circle().fill(Color("BackgroundColor")))
                            .popover(isPresented: $showInstructions, attachmentAnchor: .rect(.bounds), arrowEdge: .top) {
                                VStack(alignment: .leading, spacing: 10) {
                                    Text("Look around your room!")
                                        .font(.subheadline)
                                        .foregroundStyle(Color.black)
                                }
                                .padding(.horizontal, 20)
                                .presentationCompactAdaptation(.popover)
                            }
                    }
                   
                    
                    
                }
                .padding(.horizontal, 40)
                .padding(.top, 25)
                .padding(.trailing, -13)
                
                Spacer()
            }
        }
        .animation(.default, value: charactersFound)
        .onChange(of: charactersFound) { oldValue, newValue in
            if newValue >= maxSpawns {
                handleGameCompletion()
            }
        }
    }
        
    private var counterSticker: some View {
        ZStack(alignment: .leading) {
            Text("\(charactersFound) / \(maxSpawns)")
                .font(.system(size: 22, weight: .bold, design: .rounded))
                .foregroundColor(.black.opacity(0.8))
                .padding(.vertical, 10)
                .padding(.leading, 50)
                .padding(.trailing, 25)
                .background(Color("BackgroundColor"))
                .clipShape(Capsule())
                .shadow(color: .black.opacity(0.1), radius: 4, x: 0, y: 2)
            
            Image("ill_floating_ball_happy")
                .resizable()
                .scaledToFit()
                .frame(width: 55, height: 55)
                .background(Circle().fill(Color("YellowAlarme")))
                .overlay(Circle().stroke(Color.black.opacity(0.05), lineWidth: 1))
                .offset(x: -15)
                .shadow(color: .black.opacity(0.15), radius: 4, x: 2, y: 2)
        }
    }
    
   
    
    
    private func handleGameCompletion() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
            if let uuid = UUID(uuidString: FlowManager.shared.activeAlarmID) {
                try? AlarmManager.shared.stop(id: uuid)
            }
            flowState = .completion
        }
    }
}

#Preview {
    ARGameView(flowState: .constant(.none), maxSpawns: 3)
}

struct ARViewContainer: UIViewRepresentable {
    @Binding var charactersFound: Int
    let maxSpawns: Int
    
    func makeUIView(context: Context) -> ARView {
        let arView = ARView(frame: .zero)
        
        let config = ARWorldTrackingConfiguration()
        arView.session.run(config)
        
        let tapGesture = UITapGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.handleTap(_:)))
        arView.addGestureRecognizer(tapGesture)
        
        context.coordinator.arView = arView
        
        context.coordinator.spawnCharacter()
        
        return arView
    }
    
    func updateUIView(_ uiView: ARView, context: Context) {}
    
    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }
    
    class Coordinator: NSObject {
        var parent: ARViewContainer
        weak var arView: ARView?
        var currentCharacterAnchor: AnchorEntity?
        var audioPlayer: AVAudioPlayer?
        
        init(_ parent: ARViewContainer) {
            self.parent = parent
        }
        
        func playSqueak() {
            try? AVAudioSession.sharedInstance().setCategory(.ambient, options: .mixWithOthers)
            try? AVAudioSession.sharedInstance().setActive(true)
            
            guard let url = Bundle.main.url(forResource: "squeak", withExtension: "mp3") else { return }
            audioPlayer = try? AVAudioPlayer(contentsOf: url)
            audioPlayer?.play()
            
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        }
        
        @objc func handleTap(_ recognizer: UITapGestureRecognizer) {
            guard let arView = arView else { return }
            if parent.charactersFound >= parent.maxSpawns { return }
            
            let tapLocation = recognizer.location(in: arView)
            
            if let hitEntity = arView.entity(at: tapLocation) as? ModelEntity {
                hitEntity.components[CollisionComponent.self] = nil
                
                let isLastCharacter = (parent.charactersFound + 1) == parent.maxSpawns
                parent.charactersFound += 1
                playSqueak()

                if isLastCharacter {
                    if let happyTexture = try? TextureResource.load(named: "ill_floating_ball_happy") {
                        var happyMaterial = UnlitMaterial()
                        happyMaterial.color = .init(tint: .white, texture: .init(happyTexture))
                        happyMaterial.blending = .transparent(opacity: 1.0)
                        hitEntity.model?.materials = [happyMaterial]
                    }

                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                        self.currentCharacterAnchor?.removeFromParent()
                    }
                    
                } else {
                    var startleTransform = hitEntity.transform
                    startleTransform.scale = SIMD3<Float>(1.4, 1.4, 1.4)
                    hitEntity.move(to: startleTransform, relativeTo: hitEntity.parent, duration: 0.1, timingFunction: .easeOut)
                    
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                        let escapeAngle = Float.random(in: 0...(2 * .pi))
                        var runTransform = hitEntity.transform
                        runTransform.translation += SIMD3<Float>(cos(escapeAngle) * 1.5, 0.5, sin(escapeAngle) * 1.5)
                        runTransform.scale = .zero
                        
                        hitEntity.move(to: runTransform, relativeTo: hitEntity.parent, duration: 0.4, timingFunction: .easeIn)
                        
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) {
                            self.currentCharacterAnchor?.removeFromParent()
                            self.spawnCharacter()
                        }
                    }
                }
                
                UIImpactFeedbackGenerator(style: isLastCharacter ? .heavy : .medium).impactOccurred()
            }
        }
        
        func spawnCharacter() {
            guard let arView = arView else { return }
            
            let randomAngle = Float.random(in: 0...(2 * .pi))
            
            let distance: Float = Float.random(in: 1.0...2.5)
            
            let x = cos(randomAngle) * distance
            let z = sin(randomAngle) * distance
            
            let y = Float.random(in: -0.8...2.0)
            
            let position = SIMD3<Float>(x, y, z)
            
            let planeMesh = MeshResource.generatePlane(width: 0.35, height: 0.35)
            
            var material = UnlitMaterial()
            if let textureResource = try? TextureResource.load(named: "ill_floating_ball") {
                let materialTexture = MaterialParameters.Texture(textureResource)
                material.color = UnlitMaterial.BaseColor(tint: .white, texture: materialTexture)
            } else {
                material.color = UnlitMaterial.BaseColor(tint: .yellow)
            }
            material.blending = .transparent(opacity: 1.0)
            
            let characterEntity = ModelEntity(mesh: planeMesh, materials: [material])
            characterEntity.generateCollisionShapes(recursive: true)
            
            let billboard = BillboardComponent()
            characterEntity.components.set(billboard)
            
            let worldAnchor = AnchorEntity(world: position)
            
            characterEntity.scale = .zero
            worldAnchor.addChild(characterEntity)
            arView.scene.addAnchor(worldAnchor)
            
            var spawnTransform = characterEntity.transform
            spawnTransform.scale = SIMD3<Float>(1, 1, 1)
            characterEntity.move(to: spawnTransform, relativeTo: worldAnchor, duration: 0.4, timingFunction: .easeOut)
            
            self.currentCharacterAnchor = worldAnchor
        }
    }
}
