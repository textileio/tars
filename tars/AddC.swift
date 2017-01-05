//
//  AddC.swift
//  tars
//

import Foundation
import RealmSwift

open class AddC {
  
  public var kmax: Int
  public var total: Int = 0
  public var fraction: Double = 0.01 // used for kmax growth
  
//  public var clusters: Results<Cluster>
  private let realm: Realm!
  
  public init(realm: Realm, kmax: Int = 10) {
    self.realm = realm 
    self.kmax = kmax
    for cluster in self.clusters {
      self.total += cluster.count
    }
  }
  
  public func clearAll(){
    // Clear old clusters
    for cluster in self.clusters {
      self.remove(cluster)
    }
  }
  
  public var clusters: Results<Cluster> {
    return self.realm.objects(Cluster.self)
  }
  
  public var count: Int {
    return self.clusters.count
  }
  
  func remove(_ cluster: Cluster) {
    self.unlinkNeighbors(cluster.id)
    // cluster.tags List
    // cluster.timeOfWeekHist: StreamHist
    // cluster.timeOfWeekHist.bins: List
    try! self.realm.write {
      if let hist = cluster.timeOfWeekHist {
        for b in hist.bins {
          self.realm.delete(b)
        }
        self.realm.delete(hist.bins)
        self.realm.delete(hist)
      }
      for t in cluster.tags {
        self.realm.delete(t)
      }
      self.realm.delete(cluster.tags)
      self.realm.delete(cluster)
    }
  }
  
  public func add(x: Double, y: Double, datetime: Date, count: Int = 0) -> (Double, String) {
    let cluster = Cluster(x: x, y: y, datetime: datetime)
    cluster.count = count
    return self.add(pt: cluster)
  }
  
  public func add(pt: (Double,Double), datetime: Date, count: Int = 0) -> (Double, String) {
    let cluster = Cluster(x: pt.0, y: pt.1, datetime: datetime)
    cluster.count = count
    return self.add(pt: cluster)
  }
  
  public func add(pt: Cluster) -> (Double, String) {
    var result: (Double, String) = (DBL_MAX, "")
    //R try! self.realm.write {
      result = self._add(pt: pt)
    //}
    if self.count == 0 {
      result = (0.0, pt.id)
    }
    return result
  }
  
  private func _add(pt: Cluster) -> (Double, String) {//
    self.total += max(pt.count, 1)
    let result = self.step_one(cluster: pt)
    self.step_two()
    self.step_three(cluster: pt)
    return result
  }
  
  func step_one(cluster: Cluster) -> (Double, String) {
    
    var minDist = DBL_MAX
    var neighbor: Cluster = cluster
    for oldie in self.clusters {
      if oldie.id != cluster.id {
        let distance = Haversine(p1: cluster, p2: oldie)
        if distance < minDist {
          neighbor = oldie
          minDist = distance
        }
      }
    }
    self.addClusters(pt1: neighbor as Cluster, pt2: cluster)
    return (minDist, neighbor.id)
  }
  
  func step_two() {
    // Step 2: Merge the two closest Clusters
    if self.count >= self.kmax && self.count > 1 {
//      let sortedClusters = clusters.sorted(byProperty: "neighDist")
//      if sortedClusters.count > 1 {
      if let a = clusters.sorted(byProperty: "neighDist").first {
        var b: Cluster?
        for g in clusters.sorted(byProperty: "neighDist") {
          if g.id == a.neighId {
            b = g
          }
        }
        self.mergeClusters(pt1: a, pt2: b!)
        self.remove(b!)
      }
    }
  }
  
  func step_three(cluster: Cluster) {
//    try! self.realm.write {
//      self.realm.add(cluster)
//    }
    try! self.realm.write {
      if let hist = cluster.timeOfWeekHist {
        for b in hist.bins {
          self.realm.add(b)
        }
        self.realm.add(hist)
      }
      for t in cluster.tags {
        self.realm.add(t)
      }
      self.realm.add(cluster)
    }
    
    self.calculateNeighbors()
  }
  
  public func batch (points: Array<Cluster>) -> Array<(Double, String)> {
    // No checks, no nothing... just batch processing, pure and simple
    var results: Array<(Double, String)> = []
    // R try! self.realm.write {
      for point in points {
        results.append(self._add(pt: point))
      }
    // }
    return results
  }
  
  public func trim(p:Double = 0.01) -> Results<Cluster> {
    // Return only clusters over threshold.//
    let predicate = NSPredicate(format: "count > %d", 0)
    let all = Array(self.realm.objects(Cluster.self).filter(predicate))
    let sub = all.map { s in s.size }
    let t = sub.reduce(0, +) / Double(sub.count) * p
    let predicate2 = NSPredicate(format: "size > %d", t)
    return self.realm.objects(Cluster.self).filter(predicate2)
//    return all.filter { $0.size > t }
    
//    var predicate = NSPredicate(format: "size > %d", 0.0 )
//    if let t: Double = self.realm.objects(Cluster.self).average(ofProperty: "size") {
//      predicate = NSPredicate(format: "size > %d", Double(t * p) )
//    }
//    return self.realm.objects(Cluster.self).filter(predicate)
  }
  
  
  public func limit(_ p: Int = 0) -> Results<Cluster> {
    // Return only clusters over threshold.//
    let predicate = NSPredicate(format: "count > %d", 0)
    return self.realm.objects(Cluster.self).filter(predicate)
  }
  
  public func unlinkNeighbors(_ id: String) {
    let predicate = NSPredicate(format: "neighId = %@", id)
    try! self.realm.write {
      let all = self.realm.objects(Cluster.self).filter(predicate)
      all.setValue("", forKey: "neighId")
      all.setValue(DBL_MAX, forKey: "neighDist")
    }
  }
  
  func calculateNeighbors(){
    for orphan in self.realm.objects(Cluster.self).filter("neighId = ''") {
      var minDist = DBL_MAX
      var neighId = ""
      for cluster in self.clusters {
        if cluster.id != orphan.id {
          let distance = Haversine(p1: cluster, p2: orphan)
          if distance < minDist {
            minDist = distance
            neighId = cluster.id
          }
          if distance < cluster.neighDist {
            try! self.realm.write {
              cluster.neighDist = distance
              cluster.neighId = orphan.id
            }
          }
        }
      }
      
      try! self.realm.write {
        orphan.neighDist = minDist
        orphan.neighId = neighId
      }
    }
  }
  
  public func mergeClusters(pt1: Cluster, pt2: Cluster) {
    if pt1.count > Int(Double(self.total) * self.fraction) && pt2.count > Int(Double(self.total) * self.fraction) {
      /* this basically says, if we are trying to merge significant clusters, don't. instead make room for more clusters. */
      self.kmax += 1
    } else {
      var nx = pt1.x
      var ny = pt1.y
      if (pt1.x != pt2.x || pt1.y != pt2.y ) {
        let x = ((pt1.x * pt1.size) + (pt2.x * pt2.size)) / (pt1.size + pt2.size)
        let y = ((pt1.y * pt1.size) + (pt2.y * pt2.size)) / (pt1.size + pt2.size)
        nx = x
        ny = y
      }
      try! self.realm.write {
        pt1.x = nx
        pt1.y = ny
        pt1.count += pt2.count
        pt1.size += pt2.size
        if pt2.tags.count > pt1.tags.count {
          pt1.tags.removeAll()
          pt1.tags.append(contentsOf: pt2.tags)
          pt2.tags.removeAll()
        }
        // merge histograms
        if pt2.count > 2 || pt1.ready(pt2.lastUpdate) {
          pt1.timeOfWeekHist?.merge(pt2.timeOfWeekHist!)
          pt2.timeOfWeekHist!.bins.removeAll()
          pt1.lastUpdate = max(pt1.lastUpdate, pt2.lastUpdate)
        }
      }
      
      self.unlinkNeighbors(pt1.id)
    }
//    self.calculateNeighbors()
  }
  
  public func addClusters(pt1: Cluster, pt2: Cluster) {
//    if pt1.count > Int(Double(self.total) * 0.1) { // don't bother shifting behemoths 
      let size = pt1.size + Double(Kernel().gaussian(pt1: pt1, pt2: pt2))
      
      var nx = pt1.x
      var ny = pt1.y
      if (pt1.x != pt2.x || pt1.y != pt2.y ) {
        let x = pt1.x + (pt2.x - pt1.x) / size
        let y = pt1.y + (pt2.y - pt1.y) / size
        nx = x
        ny = y
      }
      try! self.realm.write {
        pt1.x = nx
        pt1.y = ny
        pt1.size = size
        pt1.count += 1
        pt1.lastUpdate = max(pt1.lastUpdate, pt2.lastUpdate)
      }
      self.unlinkNeighbors(pt1.id)
      self.calculateNeighbors()
    }
//  }
}
