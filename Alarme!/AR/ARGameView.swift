//
//  ARGameView.swift
//  Alarme!
//
//  Created by Gisella Jayata on 28/03/26.
//

import SwiftUI
import RealityKit
import ARKit

struct ARGameView: View {
    @State private var charactersFound = 0
    private let maxSpawns = 3
    
    var body: some View {
        ZStack {
            // 1. The AR Camera Background
            ARViewContainer(charactersFound: $charactersFound, maxSpawns: maxSpawns)
                .ignoresSafeArea()
            
            // 2. UI Overlays
            if charactersFound == 0 {
                VStack {
                    Text("Please move around\nand find the character.")
                        .multilineTextAlignment(.center)
                        .padding()
                        .background(.white.opacity(0.8))
                        .cornerRadius(15)
                        .padding(.top, 100)
                    Spacer()
                }
            }
            
            // 3. Victory Screen (Yellow Overlay)
            if charactersFound >= maxSpawns {
                Color("YellowAlarme").opacity(0.8)
                    .ignoresSafeArea()
                    .animation(.easeInOut(duration: 0.5), value: charactersFound)
                
                VStack {
                    Text("You woke up!")
                        .font(.largeTitle.bold())
                        .foregroundColor(.black)
                    
                    Text("Found all \(maxSpawns) characters.")
                        .font(.headline)
                        .foregroundColor(.black.opacity(0.7))
                }
            }
            
            // 4. Score Counter
            VStack {
                HStack {
                    Spacer()
                    Text("\(charactersFound) / \(maxSpawns)")
                        .font(.title2.bold())
                        .padding()
                        .background(.black.opacity(0.5))
                        .foregroundColor(.white)
                        .clipShape(Capsule())
                        .padding()
                }
                Spacer()
            }
        }
    }
}

#Preview {
    ARGameView()
}

struct ARViewContainer: UIViewRepresentable {
    @Binding var charactersFound: Int
    let maxSpawns: Int
    
    func makeUIView(context: Context) -> ARView {
        let arView = ARView(frame: .zero)
        
        // Basic World Tracking (No plane detection needed since it floats)
        let config = ARWorldTrackingConfiguration()
        arView.session.run(config)
        
        // Add tap gesture to catch the character
        let tapGesture = UITapGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.handleTap(_:)))
        arView.addGestureRecognizer(tapGesture)
        
        context.coordinator.arView = arView
        
        // Spawn the very first character
        context.coordinator.spawnCharacter()
        
        return arView
    }
    
    func updateUIView(_ uiView: ARView, context: Context) {}
    
    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }
    
    // MARK: - The Brains of the AR
    class Coordinator: NSObject {
        var parent: ARViewContainer
        weak var arView: ARView?
        var currentCharacterAnchor: AnchorEntity?
        
        init(_ parent: ARViewContainer) {
            self.parent = parent
        }
        
        @objc func handleTap(_ recognizer: UITapGestureRecognizer) {
            guard let arView = arView else { return }
            
            // Check if game is already over
            if parent.charactersFound >= parent.maxSpawns { return }
            
            // Find where the user tapped on the screen
            let tapLocation = recognizer.location(in: arView)
            
            // Check if they tapped our 3D Entity
            if let hitEntity = arView.entity(at: tapLocation) {
                // 1. Remove the old character
                currentCharacterAnchor?.removeFromParent()
                
                // 2. Increase Score
                parent.charactersFound += 1
                
                // 3. Vibrate phone for feedback
                UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
                
                // 4. Spawn a new one if game isn't over
                if parent.charactersFound < parent.maxSpawns {
                    spawnCharacter()
                }
            }
        }
        
        func spawnCharacter() {
            guard let arView = arView else { return }
            
            // 1. Math for a random 360 degree spot
            let randomAngle = Float.random(in: 0...(2 * .pi))
            let distance: Float = Float.random(in: 1.0...2.0) // 1 to 2 meters away
            
            let x = cos(randomAngle) * distance
            let z = sin(randomAngle) * distance
            let y = Float.random(in: -0.3...0.5) // Random height around eye level
            
            let position = SIMD3<Float>(x, y, z)
            
            // 2. Create the flat 2D plane for the character
            let planeMesh = MeshResource.generatePlane(width: 0.3, height: 0.3)
            
            // 🎨 SETTING YOUR CUSTOM IMAGE HERE:
            // Replace `.yellow` with your image by using:
            // var material = UnlitMaterial()
            // material.color = .init(texture: .init(try! TextureResource.load(named: "YourImageName")))
            var material = UnlitMaterial(color: .yellow)
            material.blending = .transparent(opacity: 1.0) // Keeps PNG backgrounds clear
            
            let characterEntity = ModelEntity(mesh: planeMesh, materials: [material])
            
            // Make sure we can tap it
            characterEntity.generateCollisionShapes(recursive: true)
            
            // 3. Anchor it in the world
            let anchor = AnchorEntity(world: position)
            anchor.addChild(characterEntity)
            
            // 4. IMPORTANT: Make the flat image face the user's starting point (0,0,0)
            anchor.look(at: .zero, from: position, relativeTo: nil)
            
            arView.scene.addAnchor(anchor)
            self.currentCharacterAnchor = anchor
        }
    }
}
