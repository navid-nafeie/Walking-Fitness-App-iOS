//
//  ViewController.swift
//  stopwatch
//
//  Created by Shaheen Nafeie & Navid Nafeie
//

import UIKit
import UserNotifications

class ViewController: UIViewController, UNUserNotificationCenterDelegate {

    @IBOutlet weak var labelTime: UILabel! //Display for the current running timer
    @IBOutlet weak var startAndStop: UIButton! //Start/Stop Button
    @IBOutlet weak var reset: UIButton! //reset button
    @IBOutlet weak var walkTable: UITableView! //previous walks table
    
    @IBOutlet weak var longestWalk: UILabel! //shows the longest walk
    @IBOutlet weak var barProgress: UIProgressView! //progress bar UI
    @IBOutlet weak var shortestWalk: UILabel! //shows the shortest walk
    @IBOutlet weak var totalTime: UILabel! //shows the total time
    @IBOutlet weak var walkcount: UILabel!
    @IBOutlet weak var avgwalks: UILabel!
    
    
    
    @IBOutlet weak var stepLabel: UILabel!
    //@IBOutlet weak var stepLabel: UILabel!
    @IBOutlet weak var mile: UILabel!
    @IBOutlet weak var caloriesLabel: UILabel!
    
    var countTimer: Bool = false
    var startVar:Date?
    var stopVar:Date?
    var currentWalkStart: Date? //Tracks the current walk
    var scheduledTimer: Timer!
    let goal : TimeInterval = 1800 // progress bar is set to 30 minutes
    
    let userDefaults = UserDefaults.standard
    

    
    let START = "startTime"
    let STOP = "stopTime"
    let COUNT = "countTime"
    
  
    
    struct WalkData: Codable{
        let myDuration: TimeInterval
        let myDate: Date
    }
    
    var walks: [WalkData] = []
    
    let stepTracker = StepTracker()
    let milestones = [1000, 3000, 5000, 7500]
    var notifiedMilestones: Set<Int> = []
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        loadWalks() //Load saved walks from the storage
        
        //Restore state of timer
        startVar = userDefaults.object(forKey: START) as? Date
        stopVar = userDefaults.object(forKey: STOP) as? Date
        countTimer = userDefaults.bool(forKey: COUNT)
        
        walkTable.dataSource = self //setup for table
        walkTable.delegate = self
        
        
        //Resume the timer if the app was previously running
        if countTimer{
            startTimer()
        }
        else{
            stopTimer()
            if let start = startVar{ //restore the displayed time if paused
                
                if let stop = stopVar{
                    let time = calculateResetTime(start: start, stop: stop)
                    let difference = Date().timeIntervalSince(time)
                    timeSet(Int(difference))
                }
            }
        }
        
        updateUI()
        setupSteps()
        
        
    }
    
    func setupSteps() {
        stepLabel.text = "Steps: 0"
        mile.text = "Miles: 0.00"
        caloriesLabel.text = "Calories: 0"

        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { granted, _ in
            if granted { print("Notifications allowed") }
        }

        UNUserNotificationCenter.current().delegate = self

        stepTracker.onStepUpdate = { [weak self] steps, miles, calories in
            guard let self = self else { return }

            DispatchQueue.main.async {
                self.stepLabel.text = "Steps: \(steps)"
                self.mile.text = "Miles: \(String(format: "%.2f", miles))"
                self.caloriesLabel.text = "Calories: \(Int(calories))"

                for m in self.milestones where steps >= m && !self.notifiedMilestones.contains(m) {
                    self.sendNotification("You hit \(m) steps 🔥")
                    self.notifiedMilestones.insert(m)
                }
            }
        }

        stepTracker.startTracking()
    }
    
    func updateUI(){
        walkcount.text =  "Walks: \(walks.count)"
        avgwalks.text = "Avg: \(timeFormatter(averageWalks()))"
        
        totalTime.text = "Total: \(timeFormatter(totalWalkTime()))"
        
        longestWalk.text = walks.isEmpty //handle empty state
              ? "Longest: --"
              : "Longest: \(timeFormatter(longestOfWalks()))"
          
          shortestWalk.text = walks.isEmpty
              ? "Shortest: --"
              : "Shortest: \(timeFormatter(shortestOfWalks()))"
        
        //barProgress.setProgress(0, animated: false)
    }
    
    func sendNotification(_ msg: String) {
        let content = UNMutableNotificationContent()
        content.title = "Walking App"
        content.body = msg

        let req = UNNotificationRequest(identifier: UUID().uuidString,
                                        content: content,
                                        trigger: nil)

        UNUserNotificationCenter.current().add(req)
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                willPresent notification: UNNotification,
                                withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler([.banner, .sound])
    }
    
    // Formatting date for table display
    func formatForDate(_ date: Date) -> String{
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }


    @IBAction func startStopWAction(_ sender: Any) {
        
        if countTimer{
            
            if let start = startVar{
                let myDuration = Date().timeIntervalSince(start)
                addWalkData(myDuration: myDuration) // save walk
                
                
            }
            initStop(date: Date())
            stopTimer()
            currentWalkStart = nil //reset progress for tracking
            barProgress.setProgress(0, animated: false)
        }
        else{
            
            currentWalkStart = Date()
            barProgress.setProgress(0, animated: false)
            
            if let stop = stopVar{
                let resetTime = calculateResetTime(start: startVar!, stop: stop)
                initStop(date: nil)
                initStart(date: resetTime)
            }
            else{
                initStart(date: Date())
            }
            startTimer()
        }
    }
    
    func calculateResetTime(start: Date, stop: Date) -> Date{
        
        let difference = start.timeIntervalSince(stop)
        return Date().addingTimeInterval(difference)
    }
    
    func stopTimer(){
        
        if scheduledTimer != nil{
            scheduledTimer.invalidate()
        }
        initCount(false)
        startAndStop.setTitle("START", for: .normal)
        startAndStop.setTitleColor(UIColor.systemGreen, for: .normal)
        
    }
    
    func startTimer(){
        scheduledTimer = Timer.scheduledTimer(timeInterval: 0.1, target: self, selector:
                        #selector(refresh), userInfo: nil, repeats: true)
        initCount(true)
        startAndStop.setTitle("STOP", for: .normal)
        startAndStop.setTitleColor(UIColor.red, for: .normal)
        
    }
    
    @objc func refresh(){
        if let start = startVar{
            let difference = Date().timeIntervalSince(start)
            timeSet(Int(difference))
            
            //Update the progress bar based on current walk
            if let start = currentWalkStart {
                let walkDuration = Date().timeIntervalSince(start)
                let myProgress = min(walkDuration / goal, 1.0)
                barProgress.setProgress(Float(myProgress), animated: true)
            }
        }
        else{
            stopTimer()
            currentWalkStart = nil
            timeSet(0)
        }
        
        
    }
    
    func timeSet(_ val: Int){
        
        let itsTime = timeTimeTime(val)
        let stringForTime = timeToString(hours: itsTime.0, minutes: itsTime.1, seconds: itsTime.2)
        labelTime.text = stringForTime
    }
    
    func timeTimeTime(_ ms: Int) -> (Int, Int, Int){
        
        let hours = ms / 3600
        let minutes = (ms % 3600) / 60
        let seconds = (ms % 3600) % 60
        return (hours, minutes, seconds)
    }
    
    
    func timeFormatter(_ totalSeconds: TimeInterval) ->String{
        let theTotal = Int(totalSeconds)
        
        let hours = theTotal / 3600
        let minutes = (theTotal % 3600) / 60
        let seconds = (theTotal % 3600) % 60
        
        return String(format: "%02d:%02d:%02d", hours, minutes, seconds)
        
        
    }
    
    
    func timeToString(hours: Int, minutes: Int, seconds: Int) -> String{
        
        var stringForTime = ""
        stringForTime = stringForTime + String(format: "%02d", hours)
        stringForTime = stringForTime + ":"
        
        stringForTime = stringForTime + String(format: "%02d", minutes)
        stringForTime = stringForTime + ":"
        
        stringForTime = stringForTime + String(format: "%02d", seconds)
        
        return stringForTime
    }
    
    
    @IBAction func resetWAction(_ sender: Any) {
        
        initStop(date: nil)
        initStart(date: nil)
        labelTime.text = timeToString(hours: 0, minutes: 0, seconds: 0)
        stopTimer()
        barProgress.setProgress(0, animated: false)
        currentWalkStart = nil
    }
    
    func initStart(date: Date?){
        startVar = date
        userDefaults.set(date, forKey: START)
    }
    
    func initStop(date: Date?){
        stopVar = date
        userDefaults.set(date, forKey: STOP)
    }
    
    func initCount(_ val: Bool){
        countTimer = val
        userDefaults.set(countTimer, forKey: COUNT)
    }
    
    
    func addWalkData(myDuration: TimeInterval){
        let aNewWalk = WalkData(myDuration : myDuration, myDate: Date())
        walks.append(aNewWalk)
        
        if walks.count > 50{
            walks.removeFirst() //Keep max 50 entries
        }
        
        saveWalks()
        
        print("Walk Added: \(timeFormatter(myDuration))")
        print("Total Walks : \(walks.count)")
        print("Average: \(timeFormatter(averageWalks()))")
        
        updateUI()
        walkTable.reloadData()
    }

    func averageWalks() -> TimeInterval{
        guard !walks.isEmpty else {return 0}
        
        let myTotal = walks.reduce(0) { $0 + $1.myDuration}
        return myTotal / Double(walks.count)
    }
    
    func totalWalkTime() -> TimeInterval {
        return walks.reduce(0) { $0 + $1.myDuration }
    }
    
    func longestOfWalks() -> TimeInterval{
        return walks.max(by: {$0.myDuration < $1.myDuration})?.myDuration ?? 0
    }
    
    func shortestOfWalks() -> TimeInterval{
        return walks.min(by: {$0.myDuration < $1.myDuration})?.myDuration ?? 0
    }
}

extension ViewController: UITableViewDataSource, UITableViewDelegate {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return walks.count
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let myCell = tableView.dequeueReusableCell(withIdentifier: "walkCell", for: indexPath)
        
        let myWalk = walks[indexPath.row]
        
        //myCell.textLabel?.text = "Walk \(indexPath.row + 1)"
        //myCell.detailTextLabel?.text = timeFormatter(myWalk.myDuration)
        
        myCell.textLabel?.text = formatForDate(myWalk.myDate)
        myCell.detailTextLabel?.text = timeFormatter(myWalk.myDuration)
        
        return myCell
        
        
    }
    //Delete entries on table
    func tableView(_ tableView: UITableView, commit editingStyle: UITableViewCell.EditingStyle, forRowAt indexPath: IndexPath){
        
        if editingStyle == .delete {
            walks.remove(at: indexPath.row)
            saveWalks()
            updateUI()
            tableView.deleteRows(at: [indexPath], with: .automatic)
        }
    }
    
    func saveWalks() {
        if let encoded = try? JSONEncoder().encode(walks) {
            userDefaults.set(encoded, forKey: "walks")
        }
    }

    func loadWalks() {
        if let data = userDefaults.data(forKey: "walks"),
           let decoded = try? JSONDecoder().decode([WalkData].self, from: data) {
            walks = decoded
        }
    }
    
}
