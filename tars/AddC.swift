//
//  AddC.swift
//  tars
//

import Foundation
import ObjectiveC

open class AddC {

  public var kmax: Int
  var npoints: Int = 0
  var fastpair: FastPair
  
  public init(kmax: Int = 100) {
    self.kmax = kmax
    self.fastpair = FastPair(min_points: 3)
  }
  
  public func reload(cts: Array<Cluster>) {
    for (i, cluster) in cts.enumerated() {
      if i < self.kmax {
        self.fastpair.add(rhs: cluster)
        self.npoints += cluster.count
      } else {
        self.add(pt: cluster)
      }
    }
    self.npoints += 1
  }

  public var count: Int {
    return self.fastpair.count
  }
  
  public func mergeClusters(pt1: Cluster, pt2: Cluster) {
    if (pt1.x != pt2.x || pt1.y != pt2.y ) {
      let x = ((pt1.x * pt1.size) + (pt2.x * pt2.size)) / (pt1.size + pt2.size)
      let y = ((pt1.y * pt1.size) + (pt2.y * pt2.size)) / (pt1.size + pt2.size)
      pt1.x = x
      pt1.y = y
    }
    pt1.count += pt2.count
    pt1.size += pt2.size
    self.fastpair.update_point(old: pt1, new: pt1)
  }
  
  public func addClusters(pt1: Cluster, pt2: Cluster) {
    let size = pt1.size + Double(Kernel().gaussian(pt1: pt1, pt2: pt2))
    
    if (pt1.x != pt2.x || pt1.y != pt2.y ) {
      let x = pt1.x + (pt2.x - pt1.x) / size
      let y = pt1.y + (pt2.y - pt1.y) / size
      pt1.x = x
      pt1.y = y
    }
    
    pt1.size = size
    pt1.count += 1
    self.fastpair.update_point(old: pt1, new: pt1)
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
    var result: (Double, String)  = (0.0, "")
    if self.fastpair.count > 0 {
      result = self.step_one(cluster: pt)
    } else {
      result = (0.0, pt.id)
    }
    self.step_two()
    self.step_three(cluster: pt)
    self.npoints += 1 + pt.count
    return result
  }
  
  public func batch (points: Array<Cluster>) {
    // No checks, no nothing... just batch processing, pure and simple
    for point in points {
      self.add(pt: point)
    }
  }
  
  public func batch (points: Array<(Double,Double)>) {
    // No checks, no nothing... just batch processing, pure and simple
    for point in points {
      self.add(pt: Cluster(x: point.0, y: point.1))
    }
  }

  func step_three(cluster: Cluster) {
    // Step 3: Set redundant Cluster equal to new point
    self.fastpair.add(rhs: cluster)
  }

  func step_two() {
    // Step 2: Merge the two closest Clusters
    if self.fastpair.count >= self.kmax && self.fastpair.count > 1 {
      let ab = fastpair.closest_pair()
      self.fastpair.subtract(rhs: ab[1])
      self.mergeClusters(pt1: ab[0], pt2: ab[1])
    }
  }

  func step_one(cluster: Cluster) -> (Double, String) {
    // Step 1: Move the closest Cluster towards the point
    // Single pass through list of neighbor points... this could also
    // be sped up with a spatial index, though harder to do with
    // kernel-induced distances
    // Alternatively, if it was possible to insert the new data point
    // _before_ querying for the closest pair (`step_two`), then we
    // could do it that way...
    let closest: (Double, Cluster)
    
    if self.fastpair.count == 1 {
      let other = self.fastpair.points[0]
      closest = (Haversine(p1: cluster, p2: other) , other)
    } else {
      closest = self.fastpair.sdist(p: cluster).sorted {
        ($0.0 ) <= ($1.0 )
        }[0]
    }
    self.addClusters(pt1: closest.1 as Cluster, pt2: cluster)
    return (closest.0, closest.1.id)
  }

  public func trim(p:Double = 0.01) -> Array<Cluster> {
    // Return only clusters over threshold.//
    let sub = self.fastpair.points.filter { $0.size > 0.0 }.map { s in s.size }
    let t = sub.reduce(0, +) / Double(sub.count) * p
    return self.fastpair.points.filter { $0.size > t }
  }

  public var clusters: Array<Cluster> {
    return self.fastpair.points
  }
}
