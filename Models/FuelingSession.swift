import Foundation

enum FuelingPhase: Equatable {
    case home
    case pickStation
    case pickColumn
    case configure
    case pumping(progress: Double)
    case done(totalRub: Decimal, liters: Double)
    case pistolWait(message: String)
}
