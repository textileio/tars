//
//  AddC.swift
//  tars
//

import Foundation
import ObjectiveC



//class Kernal { // Every Miller should have a Cat
//
//}
//private var kernalKey: UInt8 = 0
//extension Centroid {
//  struct Kernal {
//    var size: CGFloat? = 0.0
//    var count: Int = 1
//
////    init(size: CGFloat, count: Int) {
////      self.size = size
////      self.count = count
////    }
//  }
////  var kernal: Kernal = {
////      return Kernal()
////  }()
//}



//kernel = lambda self, a, b: gaussian(a, b)






public class AddC {

  var kmax: Int
  var npoints: Int = 0
  var fastpair: FastPair
  public init(kmax: Int = 100) {
    self.kmax = kmax
    self.fastpair = FastPair(min_points: kmax)
  }

  public var count: Int {
    return self.fastpair.count
  }

  public func mergeCentroids(pt1: Centroid, pt2: Centroid) -> Centroid {
    let x = ((pt1.x * pt1.size) + (pt2.x * pt2.size)) / (pt1.size + pt2.size)
    let y = ((pt1.y * pt1.size) + (pt2.y * pt2.size)) / (pt1.size + pt2.size)
    
    let pt = Centroid(x: x, y: y)
    pt.size = pt1.size + pt2.size
    pt.count = pt1.count + pt2.count

//    pt1.x = x
//    pt1.y = y
//    pt1.size = pt1.size + pt2.size
//    pt1.count = pt1.count + pt2.count
    return pt
  }

  public func addCentroids(pt1: Centroid, pt2: Centroid) -> Centroid {
//    let size = pt1.size + Double(Kernel().gaussian(pt1: pt1, pt2: pt2))
    let x = pt1.x + (pt2.x - pt1.x) / Double(pt1.count+1)
    let y = pt1.y + (pt2.y - pt1.y) / Double(pt1.count+1)
//    let id = min(pt1.id, pt2.id)
    let pt = Centroid(x: x, y: y)
    pt.size = pt1.size
    pt.count = pt1.count
//    pt.id = pt1.id
//    pt1.size = size
//    pt1.x = x
//    pt1.y = y
//    pt.id = id // the oldest ids will evolve in the system
    return pt
  }
  
  public func add(x: Double, y: Double) {
    self.add(pt: Centroid(x: x, y: y))
  }
  
  public func add(pt: (Double,Double)) {
    self.add(pt: Centroid(x: pt.0, y: pt.1))
  }
  
  public func add(pt: Centroid) {
    self.step_one(centroid: pt)
    self.step_two()
    self.step_three(centroid: pt)
    self.npoints += 1
  }
  
//  public static func + (lhs: AddC, rhs: Centroid) -> AddC {
//    lhs.add(pt: rhs)
//    return lhs
//  }
//  public static func += ( lhs: inout AddC, rhs: Centroid) -> AddC { return lhs + rhs }

  public func batch (points: Array<Centroid>) {
    // No checks, no nothing... just batch processing, pure and simple
    for point in points {
      self.add(pt: point)
    }
  }
  
  
//  public static func + (lhs: AddC, rhs: (Double,Double)) -> AddC {
//    lhs.add(pt: Centroid(x: rhs.0, y: rhs.1))
//    return lhs
//  }
//  public static func += ( lhs: inout AddC, rhs: (Double,Double)) -> AddC { return lhs + rhs }
  
  public func batch (points: Array<(Double,Double)>) {
    // No checks, no nothing... just batch processing, pure and simple
    for point in points {
      self.add(pt: Centroid(x: point.0, y: point.1))
    }
  }

  func step_three(centroid: Centroid) {
    // Step 3: Set redundant centroid equal to new point
    self.fastpair.add(rhs: centroid)
      //= self.fastpair + centroid
  }

  func step_two() {
    // Step 2: Merge the two closest centroids
    if self.fastpair.count >= self.kmax && self.fastpair.count > 1 {
      let ab = fastpair.closest_pair()
//      self.fastpair = self.fastpair - ab[1]
      self.fastpair.subtract(rhs: ab[1])
      if (ab[0].x != ab[1].x || ab[0].y != ab[1].y ) {
        let new = self.mergeCentroids(pt1: ab[0], pt2: ab[1])
        self.fastpair.update_point(old: ab[0], new: new)
      } else {
        ab[0].size = ab[0].size + ab[1].size
        ab[0].count = ab[0].count + ab[1].count
      }
    }
  }

  func step_one(centroid: Centroid) {
    // Step 1: Move the closest centroid towards the point
    if self.fastpair.count > 0 {
      // Single pass through list of neighbor points... this could also
      // be sped up with a spatial index, though harder to do with
      // kernel-induced distances
      // Alternatively, if it was possible to insert the new data point
      // _before_ querying for the closest pair (`step_two`), then we
      // could do it that way...
      let old: Centroid
      
      if self.fastpair.count == 1 {
        old = self.fastpair.points[0]
      } else {
        old = self.fastpair.sdist(p: centroid).sorted {
          ($0.0 ) <= ($1.0 )
          }[0].1 as Centroid
      }
      if (old.x != centroid.x || old.y != centroid.y ) {
        let new = self.addCentroids(pt1: old, pt2: centroid)
        self.fastpair.update_point(old: old, new: new)
      } 
    }
  }

  public func trim(p:Double = 0.01) -> Array<Centroid> {
    // Return only clusters over threshold.//
    let sub = self.fastpair.points.filter { $0.size > 0.0 }.map { s in s.size }
    let t = sub.reduce(0, +) / Double(sub.count) * p
    return self.fastpair.points.filter { $0.size > t }
  }

  public var centroids: Array<Centroid> {
    return self.fastpair.points
  }
}
