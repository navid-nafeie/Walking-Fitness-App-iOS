
//Step Tracker
//Shaheen & Navid Nafeie


import Foundation
import CoreMotion

class StepTracker {
    
    private let pedometer = CMPedometer()
    
    // Now sending: steps, miles, calories
    var onStepUpdate: ((Int, Double, Double) -> Void)?
    
    func startTracking() {
        if CMPedometer.isStepCountingAvailable() {
            pedometer.startUpdates(from: Date()) { data, error in
                if let data = data {
                    DispatchQueue.main.async {
                        let steps = data.numberOfSteps.intValue
                        
                        // Estimate distance from steps
                        let stepLengthMeters = 0.762
                        let meters = Double(steps) * stepLengthMeters
                        let miles = meters * 0.000621371
                        
                        // Estimate calories
                        let calories = Double(steps) * 0.04
                        
                        self.onStepUpdate?(steps, miles, calories)
                    }
                }
            }
        }
    }
    
    func stopTracking() {
        pedometer.stopUpdates()
    }
}
