//
//  File.swift
//  tars
//
//  Created by Andrew Hill on 12/19/16.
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
  public dynamic var kmax: Int = 0
  
  public dynamic var updateLast: Double = 0
  
  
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
    self.value  = bin.value
    self.count  = bin.count
  }
}

open class TagResult: Object {
  dynamic public var text: String = ""
  dynamic public var score: Double = 0.0
  convenience public init(tag: Tag) {
    self.init()
    self.text = tag.text
    self.score = tag.score
  }
}

public class ClusterResult: Object {
  public dynamic var count: Int = 0
  public dynamic var mass: Double = 0.0
  public dynamic var x: Double = 0.0
  public dynamic var y: Double = 0.0
  public dynamic var lastUpdate: Double = 0.0
  public dynamic var neighId: String = ""
  public dynamic var neighDist: Double = DBL_MAX
  public dynamic var externalId: String = ""
  public dynamic var group_id: String = ""
  public dynamic var orig_id: String = ""
  public dynamic var histMax: Double = DBL_MIN
  public dynamic var histMin: Double = DBL_MAX
  public dynamic var label: String = ""
  public let bins = List<BinResult>()
  public var tags = List<TagResult>()
  
  convenience public init(cluster: Cluster, externalId: String, group_id: String) {
    self.init()
    self.orig_id    = cluster.id
    self.count      = cluster.count
    self.mass       = cluster.mass
    self.x          = cluster.x
    self.y          = cluster.y
    self.lastUpdate = cluster.lastUpdate
    self.neighId    = cluster.neighId
    self.neighDist  = cluster.neighDist
    self.histMin    = cluster.histMin
    self.histMax    = cluster.histMax
    
    self.externalId = externalId
    self.group_id   = group_id
    
    for bin in (cluster.timeOfWeekHist?.bins)! {
      self.bins.append(BinResult(bin: bin))
    }
    for tag in cluster.tags {
      self.tags.append(TagResult(tag: tag))
    }
  }
}
