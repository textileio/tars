//
//  base.swift
//  tars
//

import Foundation

class Kernel {
  let dist = Distance()
  func gaussian (pt1: Centroid, pt2: Centroid, sigma: Int = 1) -> Double {
    return exp(-(Double(self.dist.euclidean(p1: pt1, p2: pt2))/2*pow(Double(sigma), 2)))
  }
}

public class Distance {
  public func euclidean (p1: Centroid, p2: Centroid) -> Double {
    let xDist: Double = pow(p2.x - p1.x, 2)
    let yDist: Double = pow(p2.y - p1.y, 2)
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
}

public func CentroidSet(n: Int = 50, d: Int = 2)  -> Array<Centroid> {
  // used for creating random point sets
  var result: Array<Centroid> = []
  for _ in 1...n {
    let rand_x = Double(arc4random_uniform(UInt32(1000)))/1000.0
    let rand_y = Double(arc4random_uniform(UInt32(1000)))/1000.0
    result.append(Centroid(x: rand_x, y: rand_y))
  }
  return result
}

private var nextNextGaussian: Double? = {
  srand48(Int(arc4random())) //initialize drand48 buffer at most once
  return nil
}()

func nextGaussian() -> Double {
  if let gaussian = nextNextGaussian {
    nextNextGaussian = nil
    return gaussian
  } else {
    var v1, v2, s: Double

    repeat {
      v1 = 2 * drand48() - 1
      v2 = 2 * drand48() - 1
      s = v1 * v1 + v2 * v2
    } while s >= 1 || s == 0

    let multiplier = sqrt(-2 * log(s)/s)
    nextNextGaussian = v2 * multiplier
    return v1 * multiplier
  }
}

public func ClusterSet(n: Int = 100, means: Array<(Float, Float)>, sd: Float = 0.05)  -> Array<Centroid> {
  // used for creating random point sets
  var result: Array<Centroid> = []
  for mean in means {
    for _ in 1...n {
      let x = Float(nextGaussian()) * sd + mean.0
      let y = Float(nextGaussian()) * sd + mean.1
      result.append(Centroid(x: Double(x), y: Double(y)))
    }
    for _ in 1...(n/4) {
      result.append(Centroid(x: Double(arc4random_uniform(UInt32(1000)))/1000.0, y: Double(arc4random_uniform(UInt32(1000)))/1000.0))
    }
  }
  return result
}

public func PointClusterSet(n: Int = 100, means: Array<(Float, Float)>, sd: Float = 0.05)  -> Array<(Double,Double)> {
  // used for creating random point sets
  var result: Array<(Double,Double)> = []
  for mean in means {
    for _ in 1...n {
      let x = Float(nextGaussian()) * sd + mean.0
      let y = Float(nextGaussian()) * sd + mean.1
      result.append((Double(x), Double(y)))
    }
    for _ in 1...(n/4) {
      result.append((Double(arc4random_uniform(UInt32(1000)))/1000.0, Double(arc4random_uniform(UInt32(1000)))/1000.0))
    }
  }
  return result
}


func interact(u: Centroid, v: Centroid) -> Centroid {
  return Centroid(
    x: (u.x + v.x) / 2.0,
    y: (u.y + v.y) / 2.0
  )
}

class Neighbor {
  var neigh: Centroid
  var dist: Double
  var orig: Centroid
  init (orig: Centroid, neigh: Centroid, dist: Double = Double(FLT_MAX)) {
    self.neigh = neigh
    self.dist = dist
    self.orig = orig
  }
}

public protocol ProtoCentroid {
  var count: Int {get set}
  var size: Double {get set}
  var x: Double {get set}
  var y: Double {get set}
}

public class Centroid : ProtoCentroid, Hashable {
  public var count: Int
  public var size: Double
  public var x: Double
  public var y: Double
  public var centroid: (Double,Double)
  public var id: String

  init(x: Double, y: Double ) {
    self.size = 0.0
    // not sure where the extra count number is coming from. e.g 50 points creates a sum total of 99 count after clustering. I think removing 1 here each time works. Now 50 creates 49...
    self.count = 0
    self.x = x
    self.y = y
    self.centroid = (x, y)
    self.id = UUID().uuidString
  }
  public var hashValue: Int {
    get {
      return self.id.hashValue
    }
  }
  public var getHash: Int {
    return self.id.hashValue 
//    return unsafeBitCast(self.centroid.0.hashValue << 32 ^ self.centroid.1.hashValue, to: Int.self)
  }
}

public func ==(lhs: Centroid, rhs: Centroid) -> Bool {
  return lhs.centroid.1 == rhs.centroid.1 && lhs.centroid.0 == rhs.centroid.0
}
public func !=(lhs: Centroid, rhs: Centroid) -> Bool {
  return !(lhs.centroid.1 == rhs.centroid.1 && lhs.centroid.0 == rhs.centroid.0)
}


//extension Centroid {
//
//  private struct AssociatedKey {
//    static var centroid:   UInt8 = 0
//    static var count: Int = 1
//    static var size: CGFloat = 0.0
//  }
//
//  var centroid: Centroid! {
//    get {
//      if let result:Centroid = objc_getAssociatedObject(self, &AssociatedKey.centroid) as! Centroid? {
////        print(result)
//        return result
//      } else {
//        let result = Centroid(size: 0, count: 1)
////        self.centroid = result
//        objc_setAssociatedObject(self, &AssociatedKey.centroid, result, objc_AssociationPolicy.OBJC_ASSOCIATION_RETAIN_NONATOMIC)
//        return result
//      }
//    }
//    set(newValue) {
//      if let result = newValue {
//
////        print(result)
//        objc_setAssociatedObject(self, &AssociatedKey.centroid, result, objc_AssociationPolicy.OBJC_ASSOCIATION_RETAIN_NONATOMIC)
//      }
//
//
//
////      objc_setAssociatedObject(self, &AssociatedObjectHandle, newValue, objc_AssociationPolicy(OBJC_ASSOCIATION_RETAIN_NONATOMIC))
//    }
//  }
//  mutating func newCount (count: Int) {
//    AssociatedKey.count = count
//  }
//  func getCount () -> Int {
//    return AssociatedKey.count
//  }
//  mutating func newSize (size: CGFloat) {
//    AssociatedKey.size = size
//  }
//  func getSize () -> CGFloat {
//    return AssociatedKey.size
//  }
//
//  public var size: CGFloat {
//    return AssociatedKey.size
//  }
//
//  public var count: Int {
//    return AssociatedKey.count
//  }
//}

//
//class Point {
//  var x : CGFloat
//  var y : CGFloat
//  var precision: Int = 12
//
//  init(point : Centroid) {
//    self.x = point.x
//    self.y = point.y
//  }
//
//  var hashValue : String {
//    get {
//      let base32: String = "0123456789bcdefghjkmnpqrstuvwxyz"
//      let lat = self.y;
//      let lon = self.x;
//
//      var idx = 0; // index into base32 map
//      var bit = 0; // each char holds 5 bits
//      var evenBit = true;
//      var geohash = "";
//
//      var latMin: CGFloat =  -90, latMax: CGFloat =  90;
//      var lonMin: CGFloat = -180, lonMax: CGFloat = 180;
//
//      while (geohash.characters.count < precision) {
//        if (evenBit) {
//          // bisect E-W longitude
//          let lonMid: CGFloat = (lonMin + lonMax) / 2;
//          if (lon >= lonMid) {
//            idx = idx*2 + 1;
//            lonMin = lonMid;
//          } else {
//            idx = idx*2;
//            lonMax = lonMid;
//          }
//        } else {
//          // bisect N-S latitude
//          let latMid = (latMin + latMax) / 2;
//          if (lat >= latMid) {
//            idx = idx*2 + 1;
//            latMin = latMid;
//          } else {
//            idx = idx*2;
//            latMax = latMid;
//          }
//        }
//        evenBit = !evenBit;
//        bit += 1
//        if (bit == 5) {
//          // 5 bits gives us a character: append it and start over
//          geohash += String(base32[base32.index(base32.startIndex, offsetBy: idx)])
//          bit = 0;
//          idx = 0;
//        }
//      }
//
//      return geohash;
//    }
//  }
//}
//
