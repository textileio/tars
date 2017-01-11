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
  public let streamingId: String = "1"
  public let rollupHrId: String = "3600"
  public let rollupDayId: String = "86400"
  
  // Interval definitions, for when to trigger a rollup
  public let hrInterval: Double = 3600 // seconds
  public let dayInterval: Double = 86400
  
  // simple triggers
  public var pointTally: Int = 0
  public var hourTally: Int = 0
  
  // status parameters (realm object)
  public var hrLast: Double = 0
  public var dayLast: Double = 0
  
  public var updateFrequency: Double = 3600 * 24 // how often to spit out cluster updates, default 1hr
  public var updateLast: Double = 0
  
  public var totalDays: Int = 0
  
  public var lastX: Double = DBL_MAX
  public var lastY: Double = DBL_MAX
  public var lastRecord: Double = 0
  public var updates: Bool = false
  
  // each of our different cluster sets
  public var addc: AddC
  
  public let realm: Realm!
  
  public init(realm: Realm, clusterCentroidType: AddC.CentroidType = .mean) {
    self.hrLast = 0
    self.dayLast = 0
    self.realm = realm
    self.addc = AddC(realm: realm, centroidType: clusterCentroidType)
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
  
}
