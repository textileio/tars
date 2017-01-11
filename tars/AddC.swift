//
//  AddC.swift
//  tars
//

import Foundation
import Accelerate
import RealmSwift

open class AddC {

  private let gMedianDescentStepsConstant: Double = 1
  private let gMedianDescentStepsRate: Double = 0.75
  private let gMedianTolerance: Double = 1e-8

  private let realm: Realm!

  public var kmax: Int
  public var total: Int = 0

  public enum CentroidType: String {
    case mean, median
  }
  public var centroidType: CentroidType

  public init(realm: Realm, kmax: Int = 5, centroidType: CentroidType = .mean) {
    self.realm = realm 
    self.kmax = kmax
    self.centroidType = centroidType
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
    /* Adds a new Point (x, y) to the clusters */
    self.total += count
    let result = self.step_one(x: x, y: y, datetime: datetime, count: count)
    self.step_two()
    self.step_three(x: x, y: y, datetime: datetime, count: count)
    return result
  }

  func step_one(x: Double, y: Double, datetime: Date, count: Int) -> (Double, String) {
    /* Nudges the nearest cluster a smidge closer to the new point */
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
      switch centroidType {
      case .mean:
        self.addClustersMean(pt1: neighbor as Cluster, x: x, y: y, datetime: datetime, count: count)
      case .median:
        self.addClustersMedian(pt1: neighbor as Cluster, x: x, y: y, datetime: datetime, count: count)
      }
      id = neighbor.id
    }
    return (minDist, id)
  }

  func step_two() {
    /* merges the two closest clusters, not counting the new point */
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
    /* create a new cluster from the new point and add it to the set */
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
    /* Return only clusters over threshold p.*/
    let t = self.realm.objects(Cluster.self).average(ofProperty: "mass") ?? 0.0
    let predicate2 = NSPredicate(format: "mass > %f", t * (1.0-p))
    return self.realm.objects(Cluster.self).filter(predicate2)
  }
  
  public func limit(_ count: Int = 0) -> Results<Cluster> {
    /* Remove clusters with less than or equal count to the provided count */
    let predicate = NSPredicate(format: "count > %d", count)
    return self.realm.objects(Cluster.self).filter(predicate)
  }
  
  public func unlinkNeighbors(_ id: String) {
    /* removes neighbor data from provided cluster */
    let predicate = NSPredicate(format: "neighId = %@", id)
    try! self.realm.write {
      let all = self.realm.objects(Cluster.self).filter(predicate)
      all.setValue("", forKey: "neighId")
      all.setValue(DBL_MAX, forKey: "neighDist")
    }
  }
  
  func calculateNeighbors(){
    /* find & record neighbors of all clusters that lack a neighbor id */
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
    /* used in Step 2, merges the smaller cluster to the larger. removes smaller from records */
    let base = log(Double(self.total))
    let rootbase = sqrt(base)
    if self.total > 100 && pt1.mass > rootbase && pt2.mass > rootbase {
      try! self.realm.write {
        // the greater gravity steals some mass from the lesser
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
      var nxr = pt1.xr
      var nyr = pt1.yr
      if (pt1.x != pt2.x || pt1.y != pt2.y) {
        let x = ((pt1.x * pt1.mass) + (pt2.x * pt2.mass)) / (pt1.mass + pt2.mass)
        let y = ((pt1.y * pt1.mass) + (pt2.y * pt2.mass)) / (pt1.mass + pt2.mass)
        nx = x
        ny = y
      }
      if (pt1.xr != pt2.xr || pt1.yr != pt2.yr) {
        let xr = ((pt1.xr * pt1.mass) + (pt2.xr * pt2.mass)) / (pt1.mass + pt2.mass)
        let yr = ((pt1.yr * pt1.mass) + (pt2.yr * pt2.mass)) / (pt1.mass + pt2.mass)
        nxr = xr
        nyr = yr
      }
      try! self.realm.write {
        pt1.x = nx
        pt1.y = ny
        pt1.xr = nxr
        pt1.yr = nyr
        pt1.count += pt2.count
        pt1.mass += pt2.mass
        if pt2.tags.count > pt1.tags.count {
          pt1.tags.removeAll()
          pt1.tags.append(contentsOf: pt2.tags)
          pt2.tags.removeAll()
        }
        // merge histograms
        pt1.timeOfWeekHist?.merge(pt2.timeOfWeekHist!)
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

  public func addClustersMean(pt1: Cluster, x: Double, y: Double, datetime: Date, count: Int) {
    /* nedges the cluster a smidge closer to the provided x,y location */
    let mass = pt1.mass + Double(Kernel().gaussian(x1: pt1.x, y1: pt1.y, x2: x, y2: y))
    var nx = pt1.x
    var ny = pt1.y
    if (pt1.x != x || pt1.y != y) {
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

  public func addClustersMedian(pt1: Cluster, x: Double, y: Double, datetime: Date, count: Int) {
    /* nedges the cluster a smidge closer to the provided x,y location */
    let mass = pt1.mass + Double(Kernel().gaussian(x1: pt1.x, y1: pt1.y, x2: x, y2: y))
    var nx = pt1.x
    var ny = pt1.y
    var nxr = pt1.xr
    var nyr = pt1.yr
    if (nx != x || ny != y) {
      let normxm = Haversine(x1: nxr, y1: nyr, x2: x, y2: y)
      if normxm > self.gMedianTolerance {
        // Stochastic gradient algorithm
        let poids = sqrt(2.0) * self.gMedianDescentStepsConstant * pow(mass, -self.gMedianDescentStepsRate) / normxm
        nxr += poids * (x - nxr)
        nyr += poids * (y - nyr)
      }
      nx += (nxr - nx) / mass
      ny += (nyr - ny) / mass
    }

    try! self.realm.write {
      pt1.x = nx
      pt1.y = ny
      pt1.xr = nxr
      pt1.yr = nyr
      pt1.mass = mass
      pt1.lastUpdate = max(pt1.lastUpdate, datetime.timeIntervalSince1970)
    }
    self.unlinkNeighbors(pt1.id)
    self.calculateNeighbors()
  }

  public func clearAll(){
    /* removes all clusters from realm */
    for cluster in self.clusters {
      self.remove(cluster)
    }
  }

  func remove(_ cluster: Cluster) {
    /* removes one cluster from realm */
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
      self.realm.delete(cluster)
    }
  }
}
