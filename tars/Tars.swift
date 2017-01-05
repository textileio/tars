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
  
  public var updateFrequency: Double = 3600 * 24 // how often to spit out cluster updates, default 1hr
  public var updateLast: Double = 0
  
  public var totalDays: Int = 0
  
  private var lastX: Double = DBL_MAX
  private var lastY: Double = DBL_MAX
  private var lastRecord: Double = 0
  public var updates: Bool = false
  
  // each of our different cluster sets
  public var addc: AddC
  
  public let realm: Realm!
  
  public init(realm: Realm) {
    self.hrLast = 0
    self.dayLast = 0
    self.realm = realm
    self.addc = AddC(realm: realm)
  }
  
  private var formatter: ISO8601DateFormatter {
    // for converting date to time string
    return ISO8601DateFormatter()
  }
  
  public func clearAll(){
    // Clear old clusters
    self.addc.clearAll()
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
      status.kmax         = self.addc.kmax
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
      self.addc.kmax = status.kmax
    }
  }
  
  public func blend(x: Double, y: Double, datetime: Date) {
    // no longer called since the location manager should handle...
    /*
     * Check if the last point seen was in a reasonable time frame and
     * within a reasonable distance.
     * If true, assume the person was in that earlier location the entire
     * time difference. Add buffer points to the clustering for that location
     */
    let timeDiff = (datetime.timeIntervalSince1970 - self.lastRecord) / 60.0
    if self.lastX < DBL_MAX {
      let distance = Haversine(x1: self.lastX, y1: self.lastY, x2: x, y2: y)
      // are the points reasonably close...
      if distance < 20 {
        // did the points happen within 15 minutes and 4 hours (arb)
        if timeDiff < 120 && timeDiff > 5 {
          let count = Int(timeDiff) // one for every 30 seconds
          // adds a bunch more records of that last point where we dwelled
          _ = self.addc.add(x: self.lastX, y: self.lastY, datetime: datetime, count: count)
        }
      }
    }
  }
  
  open func getCurrent() -> Array<ClusterResult>{
    // update labels on clusters
    self.labelClusters()
    // upload our latest AddC cluster centroids
    let group_id = self.formatter.string(from: Date())
    var current: Array<ClusterResult> = []
    for (idx, rollup) in self.addc.clusters.enumerated() {
      if rollup.count > 0 {
        let result = ClusterResult(cluster: self.addc.clusters[idx], externalId: self.rollupHrId, group_id: group_id)
        current.append(result)
      }
    }
    return current
  }
  
  open func update(x: Double, y: Double, datetime: Date, motionType: Int) -> (Double, String) {
    /*
     * Accepts a SetPoint, runs it through the Streaming AddC cluster
     * and then cascades the results up through the other clusters when necessary
     * Returns an array of ClusterUpdates that can be sent to the server
     */
    let interval = datetime.timeIntervalSince1970
    
    // don't need as long as loction manager is sending data while at rest
    self.lastRecord = datetime.timeIntervalSince1970
    
    var result: (Double, String) = (0.0, "")
    if motionType == 0 {
      result = self.addc.add(x: x, y: y, datetime: datetime)
      self.pointTally+=1
      self.lastX = x
      self.lastY = y
    } else if motionType == 1 {
      // only clusters points from walking if they are within 50m of the last Static point
      if Haversine(x1: x, y1: y, x2: self.lastX, y2: self.lastY) < 50 {
        result = self.addc.add(x: x, y: y, datetime: datetime)
        self.pointTally+=1
      }
    } else {
      self.blend(x: x, y: y, datetime: datetime)
    }
    
    if interval > self.updateFrequency + self.updateLast && self.pointTally >= 100  {
      // Score the locations for labeling
      self.updates = true
      self.pointTally = 0
      self.updateLast = interval
    }
    self.save()
    return result
  }
  
}
