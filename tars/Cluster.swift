//
//  Cluster.swift
//  tars
//
//  Created by Andrew Hill on 12/18/16.
//  Copyright © 2016 Andrew Hill. All rights reserved.
//


import Foundation
import RealmSwift


open class Cluster: Object {
  dynamic public var id: String = ""
  dynamic public var count: Int = 0
  dynamic public var size: Double = 0.0
  dynamic public var x: Double = 0.0
  dynamic public var y: Double = 0.0
  dynamic public var valid: Bool = false
  dynamic public var neighId: String = ""
  dynamic public var neighDist: Double = DBL_MAX
  dynamic public var histogram: StreamHist? = nil
  
  convenience public init(x: Double, y: Double, sod: Double) {
    self.init()
    self.x = x
    self.y = y
    self.valid = true
    self.neighId = self.id
    self.neighDist = DBL_MAX
    self.id = UUID().uuidString
    self.histogram = StreamHist(maxbins: 144, weighted: false, locationId: self.id)
    self.histogram?.update(n: sod)
  }
  
  override open static func primaryKey() -> String? {
    return "id"
  }
  
  override open var hashValue: Int {
    get {
      return self.id.hashValue
    }
  }
  
  public func update(x: Double, y: Double, d: Double) {
    self.x = x
    self.y = y
    self.histogram?.update(n: d)
    if !self.valid {self.valid = true}
  }
}

public func ==(lhs: Cluster, rhs: Cluster) -> Bool {
  return lhs.id == rhs.id }
public func !=(lhs: Cluster, rhs: Cluster) -> Bool {
  return !(lhs.id == rhs.id)
}

//func interact(u: Cluster, v: Cluster) -> Cluster {
//  return Cluster(
//    x: (u.x + v.x) / 2.0,
//    y: (u.y + v.y) / 2.0
//  )
//}

