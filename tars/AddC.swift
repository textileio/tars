//
//  AddC.swift
//  tars
//

import Foundation
import ObjectiveC
import RealmSwift

open class AddC {

  public var kmax: Int
  var npoints: Int = 0
//  var fastpair: FastPair
  
  public init(kmax: Int = 100) {
    self.kmax = kmax
  }
  
  public var count: Int {
    let realm = try! Realm()
    return realm.objects(Cluster.self).count
  }
  
  public var clusters: Results<Cluster> {
    let realm = try! Realm()
    return realm.objects(Cluster.self)
  }
  
  func remove(_ cluster: Cluster) {
    self.unlinkNeighbors(cluster.id)
    let realm = try! Realm()
    try! realm.write {
      realm.delete(cluster)
    }
  }
  
  public func add(x: Double, y: Double, count: Int = 0) -> (Double, String) {
    let cluster = Cluster(x: x, y: y)
    cluster.count = count
    return self.add(pt: cluster)
  }
  
  public func add(pt: (Double,Double), count: Int = 0) -> (Double, String) {
    let cluster = Cluster(x: pt.0, y: pt.1)
    cluster.count = count
    return self.add(pt: cluster)
  }
  
  public func add(pt: Cluster) -> (Double, String) {
    var result: (Double, String) = (DBL_MAX, "") 
    if self.count == 0 {
      result = (0.0, pt.id)
    }
    
    result = self.step_one(cluster: pt)
    self.step_two()
    self.step_three(cluster: pt)
    self.npoints += 1 + pt.count
    return result
  }
  
  func step_one(cluster: Cluster) -> (Double, String) {
    let realm = try! Realm()
    let clusters = realm.objects(Cluster.self)
    
    var minDist = DBL_MAX
    var neighbor: Cluster = cluster
    for oldie in clusters {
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
      let realm = try! Realm()
      let sortedClusters = realm.objects(Cluster.self).sorted(byProperty: "neighDist")
      if sortedClusters.count > 1 {
        let a = sortedClusters[0]
        var b: Cluster?
        for i in 1..<sortedClusters.count{
          if sortedClusters[i].id == a.neighId {
            b = sortedClusters[i]
          }
        }
//        if let g = b {
          self.mergeClusters(pt1: a, pt2: b!)
          self.remove(b!)
//        }
      }
    }
  }
  
  func step_three(cluster: Cluster) {
    let realm = try! Realm()
    // Step 3: Set redundant Cluster equal to new point
    try! realm.write {
      realm.add(cluster)
    }
    self.calculateNeighbors()
  }
  
  public func batch (points: Array<Cluster>) {
    // No checks, no nothing... just batch processing, pure and simple
    for point in points {
      _ = self.add(pt: point)
    }
  }
  
  public func batch (points: Array<(Double,Double)>) {
    // No checks, no nothing... just batch processing, pure and simple
    for point in points {
      _ = self.add(pt: Cluster(x: point.0, y: point.1))
    }
  }
  
  public func trim(p:Double = 0.01) -> Array<Cluster> {
    // Return only clusters over threshold.//
    let realm = try! Realm()
    let predicate = NSPredicate(format: "count > %d", 0)
    print(predicate)
    let all = Array(realm.objects(Cluster.self).filter(predicate))
    print(all.count)
    let sub = all.map { s in s.size }
    print(sub.count)
    let t = sub.reduce(0, +) / Double(sub.count) * p
    print(t)
    return all.filter { $0.size > t }
  }
  
  public func unlinkNeighbors(_ id: String) {
    let predicate = NSPredicate(format: "neighId = %@", id)
    let realm = try! Realm()
    try! realm.write {
      let all = realm.objects(Cluster.self).filter(predicate)
      all.setValue("", forKey: "neighId")
      all.setValue(DBL_MAX, forKey: "neighDist")
    }
  }
  
  func calculateNeighbors(){
    let realm = try! Realm()
    let all = realm.objects(Cluster.self)
    let orphans = realm.objects(Cluster.self).filter("neighId = ''")
    try! realm.write {
      for orphan in orphans {
        var minDist = DBL_MAX
        var neighId = ""
        for cluster in all {
          if cluster.id != orphan.id {
            let distance = Haversine(p1: cluster, p2: orphan)
            if distance < minDist {
              minDist = distance
              neighId = cluster.id
            }
            if distance < cluster.neighDist {
              cluster.neighDist = distance
              cluster.neighId = orphan.id
            }
          }
        }
        orphan.neighDist = minDist
        orphan.neighId = neighId
      }
    }
  }
  
  public func mergeClusters(pt1: Cluster, pt2: Cluster) {
    var nx = pt1.x
    var ny = pt1.y
    if (pt1.x != pt2.x || pt1.y != pt2.y ) {
      let x = ((pt1.x * pt1.size) + (pt2.x * pt2.size)) / (pt1.size + pt2.size)
      let y = ((pt1.y * pt1.size) + (pt2.y * pt2.size)) / (pt1.size + pt2.size)
      nx = x
      ny = y
    }
    
    let realm = try! Realm()
    try! realm.write {
      pt1.x = nx
      pt1.y = ny
      pt1.count += pt2.count
      pt1.size += pt2.size
    }
    self.unlinkNeighbors(pt1.id)
    self.calculateNeighbors()
  }
  
  public func addClusters(pt1: Cluster, pt2: Cluster) {
    let size = pt1.size + Double(Kernel().gaussian(pt1: pt1, pt2: pt2))
    
    var nx = pt1.x
    var ny = pt1.y
    if (pt1.x != pt2.x || pt1.y != pt2.y ) {
      let x = pt1.x + (pt2.x - pt1.x) / size
      let y = pt1.y + (pt2.y - pt1.y) / size
      nx = x
      ny = y
    }
    
    let realm = try! Realm()
    try! realm.write {
      pt1.x = nx
      pt1.y = ny
      pt1.size = size
      pt1.count += 1
    }
    self.unlinkNeighbors(pt1.id)
    self.calculateNeighbors()
  }
}
