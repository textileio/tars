//
//  Tars.swift
//  tars
//
//  Created by Andrew Hill on 12/6/16.
//  Copyright © 2016 Andrew Hill. All rights reserved.
//

import Foundation
import RealmSwift

open class Tars {
  
  // IDs for naming/storage
  private let streamingId: String = "1"
  private let rollupHrId: String = "3600"
  private let rollupDayId: String = "86400"
  
  // Interval definitions, for when to trigger a rollup
  private let hrInterval: Double = 3600 // seconds
  private let dayInterval: Double = 86400
  
  // simple triggers
  private var pointTally: Int = 0
  private var hourTally: Int = 0
  
  // status parameters (realm object)
  private var hrLast: Double = 0
  private var dayLast: Double = 0
  
  public var updateFrequency: Double = 3600 // how often to spit out cluster updates, default 1hr
  public var updateLast: Double = 0
  
  private var streamKmax: Int = 5
  private var hrKmax: Int = 6
  private var dayKmax: Int = 50
  public var totalDays: Int = 0
  
  private var lastX: Double = DBL_MAX
  private var lastY: Double = DBL_MAX
  private var lastRecord: Double = 0
  
  // each of our different cluster sets
  public var StreamingClusters: AddC
//  public var RollupHrClusters: AddC
//  public var RollupDayClusters: AddC
  
  public var updates: Array<ClusterResult> = []
  
  // for converting date to time string
  private let formatter = ISO8601DateFormatter()
  
  private let realm: Realm!
  
  public init(realm: Realm) {
    self.hrLast = 0
    self.dayLast = 0
    self.realm = realm
    self.StreamingClusters = AddC(realm: realm, kmax: self.streamKmax)
  }
  
  public func clearAll(){
    // Clear old clusters
    self.StreamingClusters.clearAll()
    try! self.realm.write {
      self.realm.delete(realm.objects(ParametersBackup.self))
    }
    self.hrLast       = 0
    self.dayLast      = 0
    self.lastX        = DBL_MAX
    self.lastY        = DBL_MAX
    self.lastRecord   = 0
    self.updateLast   = 0
    self.totalDays    = 0
    self.save()
  }
  
  public func save() {
    try! self.realm.write {
      let status = ParametersBackup()
      status.hrLast       = self.hrLast
      status.dayLast      = self.dayLast
      status.lastX        = self.lastX
      status.lastY        = self.lastY
      status.lastRecord   = self.lastRecord
      status.updateLast   = self.updateLast
      status.totalDays    = self.totalDays
      realm.add(status, update: true)
    }
  }

  public func reload() {
    // set proper clocks
    if let status = self.realm.objects(ParametersBackup.self).first {
      if status.hrLast != 0 && status.dayLast != 0 {
        self.hrLast       = status.hrLast
        self.dayLast      = status.dayLast
        self.lastX        = status.lastX
        self.lastY        = status.lastY
        self.lastRecord   = status.lastRecord
        self.updateLast   = status.updateLast
        self.totalDays    = status.totalDays
      }
      self.incrementKmax()
    }
  }
  
  public func blend(x: Double, y: Double, datetime: Date) {
    /*
     * Check if the last point seen was in a reasonable time frame and
     * within a reasonable distance.
     * If true, assume the person was in that earlier location the entire
     * time difference. Add buffer points to the clustering for that location
     */
    let timeDiff = (datetime.timeIntervalSince1970 - self.lastRecord) / 60.0
    var additions: Array<Cluster> = []
    if self.lastX < DBL_MAX {
      let distance = Haversine(x1: self.lastX, y1: self.lastY, x2: x, y2: y)
      // are the points reasonably close...
      if distance < 20 {
        // did the points happen within 15 minutes and 4 hours (arb)
        if timeDiff < 120 && timeDiff > 5 {
          let count = Int(timeDiff) // one for every 30 seconds
          // adds a bunch more records of that last point where we dwelled
          let cluster = Cluster(x: self.lastX, y: self.lastY, datetime: datetime)
          cluster.count = count
          additions.append(cluster)
        }
      }
    }
    if additions.count > 0 {
      _ = self.StreamingClusters.batch(points: additions)
    }
  }
  
  open func incrementKmax() {
    var new = 5
    if self.totalDays > 90 {
      new = 29 + Int(self.totalDays / 180)
    } else if self.totalDays > 30 { // first 3 months
      new = 26 + Int(self.totalDays / 10)
    } else if self.totalDays > 5 { // up to a month
      new = 20 + Int(self.totalDays / 5)
    } else { // first short week
      new = 5 + Int(self.totalDays) * 3
    }
    self.StreamingClusters.kmax = new
  }
  
  open func update(x: Double, y: Double, datetime: Date, motionType: Int) -> (Double, String) {
    /*
     * Accepts a SetPoint, runs it through the Streaming AddC cluster
     * and then cascades the results up through the other clusters when necessary
     * Returns an array of ClusterUpdates that can be sent to the server
     */
    self.updates = []
    
    let interval = datetime.timeIntervalSince1970
    
    let group_id = self.formatter.string(from: datetime)
    
    if interval > self.dayLast + self.dayInterval {
      self.totalDays += 1
      self.incrementKmax()
      self.dayLast = interval
    }
    
    // don't need as long as loction manager is sending data while at rest
    // self.blend(x: x, y: y, datetime: datetime)
    self.lastRecord = datetime.timeIntervalSince1970
    
    if interval > self.updateFrequency + self.updateLast {
      if self.pointTally >= 1  {
        // Score the locations for labeling
        let homeScores = self.homeScores()
        let homeBest = homeScores.max()
        let homeIndex = homeScores.index(of: homeBest!)
        
        let workScores = self.workScores()
        let workThreshold = workScores.max()! * 0.1
        let workIndices = workScores.map{ $0 > workThreshold}
        
        // upload our latest AddC cluster centroids
        var idx = 0
        for rollup in self.StreamingClusters.limit() {
          if idx == homeIndex {
            let tag = Tag(text: "home", score: homeBest!)
            try! self.realm.write {
              rollup.tags.append(tag)
            }
          }
          if workIndices[idx] == true {
            let tag = Tag(text: "work", score: workScores[idx])
            try! self.realm.write {
              rollup.tags.append(tag)
            }
          }
          let result = ClusterResult(cluster: rollup, externalId: self.rollupHrId, group_id: group_id)
          self.updates.append(result)
          idx += 1
        }
        self.pointTally = 0
      }
      self.updateLast = interval
    }
    
    var result: (Double, String) = (0.0, "")
    if motionType == 0 {
      result = self.StreamingClusters.add(x: x, y: y, datetime: datetime)
      self.pointTally+=1
      self.lastX = x
      self.lastY = y
    } else if motionType == 1 {
      // only clusters points from walking if they are within 50m of the last Static point
      if Haversine(x1: x, y1: y, x2: self.lastX, y2: self.lastY) < 50 {
        result = self.StreamingClusters.add(x: x, y: y, datetime: datetime)
        self.pointTally+=1
      }
    }
    
    self.save()
    return result
  }
  
  public func globalDensityWeekly(at: Date) -> Double {
    /* calculates the most dense cluster given at a time, at */
    let interval = at.timeIntervalSince1970
    let calendar = Calendar.current
    let startOfWeek = calendar.date(from: calendar.dateComponents([.yearForWeekOfYear, .weekOfYear], from: at))?.timeIntervalSince1970
    let p = interval - startOfWeek!
    return self.globalDensityWeekly(p)
  }
  
  public func globalDensityWeekly(_ p: Double) -> Double {
    /* calculates the global density across all known clusters at a time, at */
    var globalDensity = 0.0
    var count = 0.1
    for cluster in self.StreamingClusters.clusters {
      if let h = cluster.timeOfWeekHist {
        globalDensity += h.density(p)
        count += 1
      }
    }
    return globalDensity / count 
  }
  
  public func mostDenseWeekly(at: Date) -> Cluster? {
    /* calculates the most dense cluster given at a time, at */
    let interval = at.timeIntervalSince1970
    let calendar = Calendar.current
    let startOfWeek = calendar.date(from: calendar.dateComponents([.yearForWeekOfYear, .weekOfYear], from: at))?.timeIntervalSince1970
    let x = interval - startOfWeek!
    return self.mostDenseWeekly(x)
  }
  
  public func mostDenseWeekly(_ x: Double) -> Cluster? {
    /* calculates the most dense cluster given at a time, at */
    var x = x
    var g = 0.0
    var days = 0
    var densityMax = 0.0
    var result: Cluster = self.StreamingClusters.clusters.first!
    while g == 0.0 && days < 7 {
      g = self.globalDensityWeekly(x)
      var tries = 0
      while g == 0.0 && tries < 12 { // shift up to 1 hour earlier if no data found
        g = self.globalDensityWeekly(x - 300*Double(tries))
        tries += 1
      }
      for cluster in self.StreamingClusters.clusters {
        if let h = cluster.timeOfWeekHist {
          let density = h.gpdf(g: g, x: x)
          if density > densityMax {
            densityMax = density
            result = cluster
          }
        }
      }
      days += 1
      x -= (3600 * 24) // remove a day
      if x < 0 {
        x = x + 7 * 24 * 3600 
      }
    }
    if densityMax == 0 {
      return nil
    }
    return result
  }
  
  public func printLocationPrediction(_ iSec: Double = 300) {
    /* prints the predicted future over 1 week across iSec interval (default 5 minutes) */
    let week = 3600 * 24 * 7.0
    let days = ["sun", "mon", "tue", "wed", "thu", "fri", "sat"]
    for i in 0..<Int(floor(week/iSec)) {
      let now = Double(i) * iSec
      let day = floor(now / (3600*24))
      let hour = floor((now - (day*3600*24)) / 3600)
      let minute = floor((now - (day*(3600*24)) - (hour * (3600))) / 60)
      if let c = self.mostDenseWeekly(now) {
        var label = ""
        if let tag = c.tags.first {
          label = tag.text
        }
        print(days[Int(day)] + "," + String(Int(hour)) + ":" + String(Int(minute)), ",", c.y, ",", c.x, ",", label)
      }
//      else {
//        print(days[Int(day)] + "-" + String(Int(hour)) + ":" + String(Int(minute)), ",,,")
//      }
    }
  }
}
