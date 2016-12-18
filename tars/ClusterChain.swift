//
//  ClusterChain.swift
//  tars
//
//  Created by Andrew Hill on 12/6/16.
//  Copyright © 2016 Andrew Hill. All rights reserved.
//

import Foundation
import RealmSwift


public class ParametersBackup: Object {
  /*
   All the metadata about the user's ongoing clustering jobs
   */
  
  public dynamic var hrLast: Double = 0
  public dynamic var dayLast: Double = 0
  
  public dynamic var lastX: Double = DBL_MAX
  public dynamic var lastY: Double = DBL_MAX
  public dynamic var lastRecord: Double = 0
  
  public dynamic var totalDays: Int = 0
  
  /*
   A single primary key possible, since only one ever per user
   */
  public var userClusterStatus: String = "UserClusterStatus" // only 1 ever stored
  override public static func primaryKey() -> String? {
    return "userClusterStatus"
  }
}

public class BinResult: Object {
  public dynamic var value: Double = 0
  public dynamic var count: Int = 0
  convenience public init(bin: Bin) {
    self.init()
    self.value = bin.value
    self.count = bin.count
  }
}

public class ClusterResult: Object {
  public dynamic var count: Int = 0
  public dynamic var size: Double = 0.0
  public dynamic var x: Double = 0.0
  public dynamic var y: Double = 0.0
  public dynamic var neighId: String = ""
  public dynamic var neighDist: Double = DBL_MAX
  public dynamic var externalId: String = ""
  public dynamic var group_id: String = ""
  public dynamic var orig_id: String = ""
  public let bins = List<BinResult>()
  
  convenience public init(cluster: Cluster, externalId: String, group_id: String) {
    self.init()
    self.orig_id    = cluster.id
    self.count      = cluster.count
    self.size       = cluster.size
    self.x          = cluster.x
    self.y          = cluster.y
    self.neighId    = cluster.neighId
    self.neighDist  = cluster.neighDist
    self.externalId = externalId
    self.group_id = group_id
    for bin in (cluster.histogram?.bins)! {
      self.bins.append(BinResult(bin: bin))
    }
  }
}

open class ClusterChain {
  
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
  public var hrLast: Double = 0
  public var dayLast: Double = 0
  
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
      }
    }
  }
  
  public func blend(x: Double, y: Double, datetime: Date, sod: Double) {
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
          let cluster = Cluster(x: self.lastX, y: self.lastY, sod: sod)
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
      new = 24 + Int(self.totalDays / 180)
    } else if self.totalDays > 30 { // first 3 months
      new = 21 + Int(self.totalDays / 10)
    } else if self.totalDays > 5 { // up to a month
      new = 15 + Int(self.totalDays / 5)
    } else { // first short week
      new = 5 + Int(self.totalDays) * 2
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
    
    let calendar = Calendar.current
    let startOfToday = calendar.startOfDay(for: datetime).timeIntervalSince1970
    let sod = interval - startOfToday
    
    let group_id = self.formatter.string(from: datetime)
    
    var sync = false
    if interval > self.dayLast + self.dayInterval {
      self.totalDays += 1
      self.incrementKmax()
      self.dayLast = interval
      sync = true
    }
    
    self.blend(x: x, y: y, datetime: datetime, sod: sod)
    self.lastRecord = datetime.timeIntervalSince1970
    
    if sync {
      if self.pointTally >= 1  {
        // upload our latest AddC cluster centroids
        for rollup in self.StreamingClusters.clusters.filter({ $0.count>0 }) {
          let result = ClusterResult(cluster: rollup, externalId: self.rollupHrId, group_id: group_id)
          self.updates.append(result)
        }
        self.pointTally = 0
      }
    }
    
    var result: (Double, String) = (0.0, "")
    if motionType == 1 || motionType == 2 {
      result = self.StreamingClusters.add(x: x, y: y, sod: sod)
      self.pointTally+=1
      self.lastX = x
      self.lastY = y
    }
    self.save()
    return result
  }
}
