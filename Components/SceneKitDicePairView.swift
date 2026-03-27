import SceneKit
import SwiftUI
import UIKit

/// Пара объёмных кубиков: при тряске подпрыгивают и вращаются; после остановки поворачиваются к грани с выпавшим значением.
struct SceneKitDicePairView: UIViewRepresentable {
    var isRolling: Bool
    /// 0…1 сила тряски (анимация «удар о землю» / взлёт к экрану)
    var shakeAmount: CGFloat
    var faceA: Int
    var faceB: Int

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeUIView(context: Context) -> SCNView {
        let v = SCNView()
        v.backgroundColor = .clear
        v.scene = context.coordinator.buildScene()
        v.antialiasingMode = .multisampling4X
        v.isPlaying = true
        return v
    }

    func updateUIView(_ uiView: SCNView, context: Context) {
        context.coordinator.apply(isRolling: isRolling, shake: shakeAmount, a: faceA, b: faceB)
    }

    final class Coordinator {
        var die1: SCNNode!
        var die2: SCNNode!
        private var t: Float = 0
        private var lastA = 1
        private var lastB = 1

        func buildScene() -> SCNScene {
            let scene = SCNScene()

            let camNode = SCNNode()
            camNode.camera = SCNCamera()
            camNode.camera?.zFar = 120
            camNode.position = SCNVector3(0, 1.85, 5.2)
            camNode.look(at: SCNVector3(0, 0.35, 0))
            scene.rootNode.addChildNode(camNode)

            let key = SCNNode()
            key.light = SCNLight()
            key.light?.type = .directional
            key.light?.intensity = 820
            key.light?.castsShadow = true
            key.eulerAngles = SCNVector3(-0.55, 0.65, 0)
            scene.rootNode.addChildNode(key)

            let fill = SCNNode()
            fill.light = SCNLight()
            fill.light?.type = .ambient
            fill.light?.color = UIColor(white: 0.42, alpha: 1)
            scene.rootNode.addChildNode(fill)

            die1 = makeDie()
            die1.position = SCNVector3(-1.05, 0, 0)
            scene.rootNode.addChildNode(die1)

            die2 = makeDie()
            die2.position = SCNVector3(1.05, 0, 0)
            scene.rootNode.addChildNode(die2)

            let ground = SCNNode(geometry: SCNPlane(width: 14, height: 8))
            ground.geometry?.firstMaterial?.diffuse.contents = UIColor(white: 0.12, alpha: 1)
            ground.geometry?.firstMaterial?.lightingModel = .constant
            ground.eulerAngles = SCNVector3(-Float.pi / 2, 0, 0)
            ground.position = SCNVector3(0, -0.52, 0)
            scene.rootNode.addChildNode(ground)

            return scene
        }

        private func makeDie() -> SCNNode {
            let box = SCNBox(width: 1.05, height: 1.05, length: 1.05, chamferRadius: 0.18)
            let mat = SCNMaterial()
            mat.diffuse.contents = UIColor(white: 0.96, alpha: 1)
            mat.specular.contents = UIColor.white
            mat.shininess = 0.65
            mat.locksAmbientWithDiffuse = true
            box.materials = Array(repeating: mat, count: 6)
            let node = SCNNode(geometry: box)
            return node
        }

        func apply(isRolling: Bool, shake: CGFloat, a: Int, b: Int) {
            t += 0.055
            let s = Float(min(max(shake, 0), 1))
            let active = isRolling || s > 0.08

            if active {
                die1.eulerAngles = SCNVector3(t * 5.2 * (0.4 + s), t * 4.8, t * 3.4 * s)
                die2.eulerAngles = SCNVector3(-t * 4.5 * s, t * 5.5, t * 4.1)
                let hop = 0.55 * s * sin(t * 6)
                die1.position = SCNVector3(-1.05, hop, -0.15 * s)
                die2.position = SCNVector3(1.05, hop * 0.92, -0.12 * s)
            } else {
                if a != lastA || b != lastB {
                    lastA = a
                    lastB = b
                    SCNTransaction.begin()
                    SCNTransaction.animationDuration = 0.52
                    SCNTransaction.animationTimingFunction = CAMediaTimingFunction(name: .easeOut)
                    die1.eulerAngles = eulerForTop(face: a, salt: 0.11)
                    die2.eulerAngles = eulerForTop(face: b, salt: 0.37)
                    die1.position = SCNVector3(-1.05, 0, 0)
                    die2.position = SCNVector3(1.05, 0, 0)
                    SCNTransaction.commit()
                }
            }
        }

        /// Подбираем поворот так, чтобы сверху оказалась «грань» с нужным числом (визуально различимые стороны).
        private func eulerForTop(face: Int, salt: Float) -> SCNVector3 {
            let v = max(1, min(6, face))
            let e = salt
            switch v {
            case 1: return SCNVector3(e * 0.2, Float.pi * 0.02 + e, e * 0.15)
            case 2: return SCNVector3(Float.pi / 2 + e * 0.1, e * 0.3, e)
            case 3: return SCNVector3(e, Float.pi / 2 + e * 0.05, e * 0.2)
            case 4: return SCNVector3(e * 0.15, -Float.pi / 2 + e * 0.08, e * 0.1)
            case 5: return SCNVector3(-Float.pi / 2 + e * 0.12, e * 0.25, e * 0.18)
            default: return SCNVector3(Float.pi + e * 0.08, e * 0.1, e * 0.12)
            }
        }
    }
}
