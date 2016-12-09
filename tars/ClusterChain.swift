//
//  ClusterChain.swift
//  tars
//
//  Created by Andrew Hill on 12/6/16.
//  Copyright © 2016 Andrew Hill. All rights reserved.
//

import Foundation
import RealmSwift

//public class SetCluster: Object {
//  /*
//   A container for storing working clusters. Used to restore them on reload
//   */
//  
//  dynamic var cluster: Cluster?
//  dynamic var intervalId: Double = 0
//  
//  convenience public init(intervalId: Double, cluster: Cluster) {
//    self.init()
//    self.intervalId = intervalId
//    self.cluster = cluster
//  }
//}
//
//public class SetClusterUpdate: Object {
//  /* A container for sending the updates to the Server job */
//  dynamic var cluster: Cluster?
//  dynamic var interval: Double = 0
//  dynamic var group_id: String = ""
//}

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

public class ClusterBackup: Object {
  public dynamic var count: Int = 0
  public dynamic var size: Double = 0.0
  public dynamic var x: Double = 0.0
  public dynamic var y: Double = 0.0
  public dynamic var neighId: String = ""
  public dynamic var neighDist: Double = DBL_MAX
  public dynamic var externalId: String = ""
  
  convenience public init(cluster: Cluster, externalId: String) {
    self.init()
    self.count      = cluster.count
    self.size       = cluster.size
    self.x          = cluster.x
    self.y          = cluster.y
    self.neighId    = cluster.neighId
    self.neighDist  = cluster.neighDist
    self.externalId = externalId
  }
  
  public func get() -> Cluster {
    let cluster = Cluster(x: self.x, y: self.y)
    cluster.size       = self.size
    cluster.neighId    = self.neighId
    cluster.neighDist  = self.neighDist
    return cluster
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
  
  convenience public init(cluster: Cluster, externalId: String, group_id: String) {
    self.init()
    self.count      = cluster.count
    self.size       = cluster.size
    self.x          = cluster.x
    self.y          = cluster.y
    self.neighId    = cluster.neighId
    self.neighDist  = cluster.neighDist
    self.externalId = externalId
    self.group_id = group_id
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
  public let pointInterval: Double = 60
  
  // simple triggers
  private var pointTally: Int = 0
  private var hourTally: Int = 0
  
  // status parameters (realm object)
  public var hrLast: Double = 0
  public var dayLast: Double = 0
  public var pointLast: Double = 0
  
  private var streamKmax: Int = 5
  private var hrKmax: Int = 6
  private var dayKmax: Int = 50
  public var totalDays: Int = 0
  
  private var lastX: Double = DBL_MAX
  private var lastY: Double = DBL_MAX
  private var lastRecord: Double = 0
  
  
  // each of our different cluster sets
  public var StreamingClusters: AddC
  public var RollupHrClusters: AddC
  public var RollupDayClusters: AddC
  
  // for converting date to time string
  private let formatter = ISO8601DateFormatter()
  
  public init() {
    self.hrLast = 0
    self.dayLast = 0
    self.StreamingClusters = AddC(kmax: self.streamKmax)
    self.RollupHrClusters = AddC(kmax: self.hrKmax)
    self.RollupDayClusters = AddC(kmax: self.dayKmax)
  }
  
  public func clearAll(){
//    Realm.Configuration.defaultConfiguration.deleteRealmIfMigrationNeeded = true
    let realm = try! Realm()
    // Clear old clusters
    try! realm.write {
      realm.delete(realm.objects(ClusterBackup.self))
      realm.delete(realm.objects(ParametersBackup.self))
    }
  }
  
  open func setRealmForUser(userId: String) {
    var config = Realm.Configuration()
    config.fileURL = config.fileURL!.deletingLastPathComponent().appendingPathComponent("\(userId).realm")
    Realm.Configuration.defaultConfiguration = config
  }
  
  public func euclidean (x1: Double, y1: Double, x2: Double, y2: Double) -> Double {
    let xDist: Double = pow(x2 - x1, 2)
    let yDist: Double = pow(y2 - y1, 2)
    var d = 0.0
    if xDist > 0 || yDist > 0 {
      if xDist > 0 && yDist > 0 {
        d = sqrt((xDist) + (yDist))
      } else if (xDist > 0) {
        d = sqrt(xDist)
      } else {
        d = sqrt(yDist)
      }
    }
    return d
  }
  
  public func blend(x: Double, y: Double, datetime: Date) {
    /*
     * Check if the last point seen was in a reasonable time frame and
     * within a reasonable distance.
     * If true, assume the person was in that earlier location the entire
     * time difference. Add buffer points to the clustering for that location
     */
    let timeDiff = (datetime.timeIntervalSince1970 - self.lastRecord) / 60.0
    
    if self.lastX < DBL_MAX {
      let distance = euclidean(x1: self.lastX, y1: self.lastY, x2: x, y2: y)
      // are the points reasonably close...
      if distance < 0.0005 {
        // did the points happen within 15 minutes and 4 hours (arb)
        if timeDiff < 120 && timeDiff > 5 {
          let count = Int(timeDiff * 2) // one for every 30 seconds
          // adds a bunch more records of that last point where we dwelled
          self.StreamingClusters.add(x: self.lastX, y: self.lastY, count: count)
        }
      }
    }
  }
  
  public func save() {
    /*
     * As clusters are generated, they need to be stored so if the app gets backgrounded
     * they can be loaded again when the next point shows up.
     */
    
    // Get or create a blank Cluster group for local storage
    let realm = try! Realm()
    
    // Clear old clusters
    try! realm.write {
      realm.delete(realm.objects(ClusterBackup.self))
    }
    
    for cluster in self.StreamingClusters.clusters {
      // save current cluster to realm
      let backup = ClusterBackup(cluster: cluster, externalId: self.streamingId)
      try! realm.write {
        realm.add(backup)
      }
    }
    for cluster in self.RollupHrClusters.clusters {
      // save current cluster to realm
      let backup = ClusterBackup(cluster: cluster, externalId: self.rollupHrId)
      try! realm.write {
        realm.add(backup)
      }
    }
    for cluster in self.RollupDayClusters.clusters {
      // save current cluster to realm
      let backup = ClusterBackup(cluster: cluster, externalId: self.rollupDayId)
      try! realm.write {
        realm.add(backup)
      }
    }
    
    try! realm.write {
      let status = ParametersBackup()
      status.hrLast       = self.hrLast
      status.dayLast      = self.dayLast
      status.lastX        = self.lastX
      status.lastY        = self.lastY
      status.lastRecord   = self.lastRecord
      status.totalDays    = self.totalDays
      realm.add(status, update: true)
    }
  }
  
  public func reload() {
    /*
     * When the app starts or is brough back to foreground, this can be run
     * to pull up the clusters where they were left off.
     * I'm going to try to push this down the AddC level to uncomplicate it a bit
     */
    
    let realm = try! Realm()
    let setClusters = realm.objects(ClusterBackup.self)
    
    var streamClusters = [Cluster]()
    var hrClusters = [Cluster]()
    var dayClusters = [Cluster]()
    
    var npoints = 0
    for cluster in setClusters {
      if cluster.externalId == self.streamingId {
        // assign a new id, so we can store and forget
        streamClusters.append(cluster.get())
        npoints += cluster.count
      }
      
      if cluster.externalId == self.rollupHrId {
        // assign a new id, so we can store and forget
        hrClusters.append(cluster.get())
      }
      
      if cluster.externalId == self.rollupDayId {
        // assign a new id, so we can store and forget
        dayClusters.append(cluster.get())
      }
    }
    
    if streamClusters.count > 0 {
      self.incrementKmax()
      self.StreamingClusters.reload(cts: streamClusters)
    }
    if hrClusters.count > 0 {
      self.RollupHrClusters.reload(cts: hrClusters)
    }
    if dayClusters.count > 0 {
      self.RollupDayClusters.reload(cts: dayClusters)
    }
    
    print("Reloaded hourly clusters", hrClusters.count, self.RollupHrClusters.clusters.count)
    print("Reloaded daily clusters", dayClusters.count, self.RollupDayClusters.clusters.count)
    
    // set proper clocks
    if let status = realm.objects(ParametersBackup.self).first {
      if status.hrLast != 0 && status.dayLast != 0 {
        
        self.hrLast       = status.hrLast
        self.dayLast      = status.dayLast
        self.lastX        = status.lastX
        self.lastY        = status.lastY
        self.lastRecord   = status.lastRecord
        self.totalDays    = status.totalDays
      }
    }
  }

  open func incrementKmax() {
    let new = 5 + // base of 5
              self.totalDays * 1 + // plus 1 for every day
              min(5 , max(0,self.totalDays - 5)) * 4 + // plus 2 for every day less than 5 days
              min(10 , max(0,self.totalDays - 10)) * 2 // plus 2 for every day less than 10 days
    self.StreamingClusters.kmax = new
  }
  
  open func addPoint(x: Double, y: Double, motionType: Int) {
    if motionType == 1 {
      self.StreamingClusters.add(x: x, y: y)
      self.pointTally+=1
      self.lastX = x
      self.lastY = y
    }
  }
  
  open func update(x: Double, y: Double, datetime: Date, motionType: Int) -> Array<ClusterResult> {
    /*
     * Accepts a SetPoint, runs it through the Streaming AddC cluster
     * and then cascades the results up through the other clusters when necessary
     * Returns an array of ClusterUpdates that can be sent to the server
     */
    
    var syncUpdates: Array<ClusterResult> = []
    
//    self.incrementKmax(n: self.StreamingClusters.npoints)
    
    let interval = datetime.timeIntervalSince1970
    
    if interval > self.dayLast + self.dayInterval {
      self.totalDays += 1
      self.incrementKmax()
      self.dayLast = interval
    }
    
    self.blend(x: x, y: y, datetime: datetime)
    
    let group_id = self.formatter.string(from: datetime)
    
    self.lastRecord = datetime.timeIntervalSince1970
    
    if interval > self.hrLast + self.hrInterval {
      self.hourTally += 1
      if self.pointTally >= 1  {
        // upload our latest AddC cluster centroids
        for rollup in self.StreamingClusters.clusters.filter({ $0.count>0 }) {
          let result = ClusterResult(cluster: rollup, externalId: self.rollupHrId, group_id: group_id)
          syncUpdates.append(result)
        }
        self.pointTally = 0
        self.hrLast = interval
      }
    }
    if interval > self.pointLast + self.pointInterval {
      self.addPoint(x: x, y: y, motionType: motionType)
      self.pointLast = interval
    }
    
    return syncUpdates
  }

  
  public func updateOrig(x: Double, y: Double, datetime: Date, motionType: Int) -> Array<ClusterResult> {
    /*
     * Accepts a SetPoint, runs it through the Streaming AddC cluster
     * and then cascades the results up through the other clusters when necessary
     * Returns an array of ClusterUpdates that can be sent to the server
     */
    
    var syncUpdates: Array<ClusterResult> = []
    
    self.blend(x: x, y: y, datetime: datetime)
    
    let interval = datetime.timeIntervalSince1970
    let group_id = self.formatter.string(from: datetime)
    
    self.lastRecord = datetime.timeIntervalSince1970
    
    if interval > self.hrLast + self.hrInterval {
      // get the top clusters from our streaming data
      for c in self.StreamingClusters.trim(p: 0.5) {
        // add to our longterm clusters
        self.RollupHrClusters.add(pt: c)
        self.hourTally += 1
      }
      // reset our streaming clusters
      self.StreamingClusters = AddC(kmax: self.streamKmax)
      
      if self.pointTally >= 1  {
        // upload our latest AddC cluster centroids
        for rollup in self.RollupHrClusters.clusters.filter({ $0.count > 0 }) {
          let result = ClusterResult(cluster: rollup, externalId: self.rollupHrId, group_id: group_id)
          syncUpdates.append(result)
        }
        
        self.pointTally = 0
        self.hrLast = interval
      }
    }
    
    if interval > self.dayLast + self.dayInterval {
      // get the top clusters from our streaming data
      for c in self.RollupHrClusters.trim(p: 0.5) {
        // add to our longterm clusters
        self.RollupDayClusters.add(pt: c)
      }
      
      if self.hourTally >= 1  {
        // upload our latest AddC cluster centroids
        for rollup in self.RollupDayClusters.clusters.filter({ $0.count > 0 }) {
          let result = ClusterResult(cluster: rollup, externalId: self.rollupDayId, group_id: group_id)
          syncUpdates.append(result)
        }
        self.hourTally = 0
        // We will rollup every RollupInterval,
        // even if a Cluster Sync didn't happen this rollup
        self.dayLast = interval
      }
      
      // Reset our hourly clusters
      self.RollupHrClusters = AddC(kmax: self.hrKmax)
    }
    
    if motionType == 1 {
      self.StreamingClusters.add(x: x, y: y)
      self.pointTally+=1
      self.lastX = x
      self.lastY = y
    }
    
    return syncUpdates
  }

}
