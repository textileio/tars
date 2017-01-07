//
//  AddC.swift
//  tars
//

import Foundation
import RealmSwift

open class AddC {
  
  public var kmax: Int
  public var total: Int = 0
  
//  public var clusters: Results<Cluster>
  private let realm: Realm!
  
  public init(realm: Realm, kmax: Int = 5) {
    self.realm = realm 
    self.kmax = kmax
    for cluster in self.clusters {
      self.total += cluster.count
    }
  }
  
  public var clusters: Results<Cluster> {
    return self.realm.objects(Cluster.self)
  }
  
  public var count: Int {
    return self.clusters.count
  }
  
  public func add(x: Double, y: Double, datetime: Date, count: Int = 1) -> (Double, String) {
    return self._add(x: x, y: y, datetime: datetime, count: count)
  }
  
  public func add(pt: (Double,Double), datetime: Date, count: Int = 1) -> (Double, String) {
    return self._add(x: pt.0, y: pt.1, datetime: datetime, count: count)
  }
  
  private func _add(x: Double, y: Double, datetime: Date, count: Int = 1) -> (Double, String) {//
    self.total += count
    let result = self.step_one(x: x, y: y, datetime: datetime, count: count)
    self.step_two()
    self.step_three(x: x, y: y, datetime: datetime, count: count)
    return result
  }
  
  func step_one(x: Double, y: Double, datetime: Date, count: Int) -> (Double, String) {
    var minDist = DBL_MAX
    var id = ""
    if let firstN: Cluster = self.clusters.first {
      var neighbor = firstN
      for oldie in self.clusters {
          let distance = Haversine(x1: x, y1: y, x2: oldie.x, y2: oldie.y)
          if distance < minDist {
            neighbor = oldie
            minDist = distance
          }
      }
      self.addClusters(pt1: neighbor as Cluster, x: x, y: y, datetime: datetime, count: count)
      id = neighbor.id
    }
    return (minDist, id)
  }
  
  func step_two() {
    // Step 2: Merge the two closest Clusters
    if self.count >= self.kmax {
      if let a = clusters.sorted(byProperty: "neighDist").first {
        for g in clusters.sorted(byProperty: "neighDist") {
          if g.id == a.neighId {
            self.mergeClusters(pt1: a, pt2: g)
            return
          }
        }
      }
    }
  }
  
  func step_three(x: Double, y: Double, datetime: Date, count: Int) {
    try! self.realm.write {
      let cluster = Cluster(x: x, y: y, datetime: datetime)
      cluster.count = count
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
  
  public func trim(p:Double = 0.01) -> Results<Cluster> {
    // Return only clusters over threshold.//
    let t = self.realm.objects(Cluster.self).average(ofProperty: "mass") ?? 0.0
    let predicate2 = NSPredicate(format: "mass > %f", t * (1.0-p))
    return self.realm.objects(Cluster.self).filter(predicate2)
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
    let base = log(Double(self.total))
    let rootbase = sqrt(base)
    if self.total > 100 && pt1.mass > rootbase && pt2.mass > rootbase {
      try! self.realm.write {
        // the greater gravity steals some mass from the lesser
        print("merge", pt1.mass,  pt2.mass, rootbase)
        if pt1.mass > pt2.mass {
          pt1.mass += pt2.mass * 0.5
          pt2.mass = pt2.mass * 0.5
        } else {
          pt2.mass += pt1.mass * 0.5
          pt1.mass = pt1.mass * 0.5
        }
      }
      self.kmax+=1
    } else {
      var nx = pt1.x
      var ny = pt1.y
      if (pt1.x != pt2.x || pt1.y != pt2.y ) {
        let x = ((pt1.x * pt1.mass) + (pt2.x * pt2.mass)) / (pt1.mass + pt2.mass)
        let y = ((pt1.y * pt1.mass) + (pt2.y * pt2.mass)) / (pt1.mass + pt2.mass)
        nx = x
        ny = y
      }
      try! self.realm.write {
        pt1.x = nx
        pt1.y = ny
        pt1.count += pt2.count
        pt1.mass += pt2.mass
        if pt2.tags.count > pt1.tags.count {
          pt1.tags.removeAll()
          pt1.tags.append(contentsOf: pt2.tags)
          pt2.tags.removeAll()
        }
        // merge histograms
        pt1.timeOfWeekHist?.merge(pt2.timeOfWeekHist!)
//        if pt2.timeOfWeekHist != nil {
        if pt1.timeOfWeekHist?.bins != nil {
          pt2.timeOfWeekHist!.bins.removeAll()
          self.realm.delete(pt2.timeOfWeekHist!.deletes)
          self.realm.delete(pt2.timeOfWeekHist!.bins)
        }
        self.realm.delete(pt1.timeOfWeekHist!.deletes)
        pt1.lastUpdate = Date().timeIntervalSince1970
      }
      self.remove(pt2)
      self.unlinkNeighbors(pt1.id)
    }
  }
  
  public func addClusters(pt1: Cluster, x: Double, y: Double, datetime: Date, count: Int) {
    let mass = pt1.mass + Double(Kernel().gaussian(x1: pt1.x, y1: pt1.y, x2: x, y2: y))
    var nx = pt1.x
    var ny = pt1.y
    if (pt1.x != x || pt1.y != y ) {
      nx = pt1.x + (x - pt1.x) / mass
      ny = pt1.y + (y - pt1.y) / mass
    }
    try! self.realm.write {
      pt1.x = nx
      pt1.y = ny
      pt1.mass = mass
      pt1.lastUpdate = max(pt1.lastUpdate, datetime.timeIntervalSince1970)
    }
    self.unlinkNeighbors(pt1.id)
    self.calculateNeighbors()
  }
  
  public func clearAll(){
    // Clear old clusters
    for cluster in self.clusters {
      self.remove(cluster)
    }
  }
  
  func remove(_ cluster: Cluster) {
    self.unlinkNeighbors(cluster.id)
    try! self.realm.write {
      if cluster.timeOfWeekHist != nil {
        if cluster.timeOfWeekHist?.bins != nil {
          self.realm.delete(cluster.timeOfWeekHist!.deletes)
          self.realm.delete(cluster.timeOfWeekHist!.bins)
          self.realm.delete(cluster.timeOfWeekHist!)
        }
      }
      self.realm.delete(cluster.tags)
//      if let hist = cluster.timeOfWeekHist {
//        for bin in hist.bins {
//          self.realm.delete(bin)
//        }
//        self.realm.delete(hist.bins)
//        self.realm.delete(hist)
//      }
//      for t in cluster.tags {
//        self.realm.delete(t)
//      }
      self.realm.delete(cluster.tags)
      self.realm.delete(cluster)
    }
  }
}
