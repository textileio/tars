import Foundation
import ObjectMapper
import RealmSwift


public protocol ProtoCentroid {
  var count: Int {get set}
  var size: Double {get set}
  var x: Double {get set}
  var y: Double {get set}
}


public class Cluster: Object, Mappable, ProtoCentroid {
  public var id: String = UUID().uuidString
  public var count: Int = 0
  public var size: Double = 0.0
  public var x: Double = 0.0
  public var y: Double = 0.0
  public var valid: Bool = false
  public var neighId: String = ""
  public var neighDist: Double = DBL_MAX
  
//  public init(x: Double, y: Double) {
//    self.x = x
//    self.y = y
//  }
  
  override public var hashValue: Int {
    get {
      return self.id.hashValue
    }
  }
  
  required convenience public init?(map: Map) {
    self.init()
  }
  
  convenience public init(x: Double, y: Double) {
    self.init()
    self.x = x
    self.y = y
    self.valid = true
    self.neighId = self.id
    self.neighDist = DBL_MAX
  }
  
  public func update(x: Double, y: Double) {
    self.x = x
    self.y = y
    if !self.valid {self.valid = true}
  }
  
  public func mapping(map: Map) {
    id      <- map["id"]
    x       <- map["x"] // potentially convert this to geojson format
    y       <- map["y"]
    count   <- map["count"]
    size    <- map["size"]
  }
}

public func ==(lhs: Cluster, rhs: Cluster) -> Bool {
  return lhs.id == rhs.id }
public func !=(lhs: Cluster, rhs: Cluster) -> Bool {
  return !(lhs.id == rhs.id)
}

class Kernel {
  func gaussian (pt1: Cluster, pt2: Cluster, sigma: Int = 1) -> Double {
    return exp(-(Double(Euclidean(p1: pt1, p2: pt2))/2*pow(Double(sigma), 2)))
  }
}

public func Euclidean (p1: Cluster, p2: Cluster) -> Double {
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

func interact(u: Cluster, v: Cluster) -> Cluster {
  return Cluster(
    x: (u.x + v.x) / 2.0,
    y: (u.y + v.y) / 2.0
  )
}

class Neighbor {
  var neigh: Cluster
  var dist: Double
  init (neigh: Cluster, dist: Double = Double(DBL_MAX)) {
    self.neigh = neigh
    self.dist = dist
  }
}




//public func PointClusterSet(n: Int = 100, means: Array<(Float, Float)>, sd: Float = 0.05)  -> Array<(Double,Double)> {
//  // used for creating random point sets
//  var result: Array<(Double,Double)> = []
//  for mean in means {
//    for _ in 1...n {
//      let x = Float(nextGaussian()) * sd + mean.0
//      let y = Float(nextGaussian()) * sd + mean.1
//      result.append((Double(x), Double(y)))
//    }
//    for _ in 1...(n/4) {
//      result.append((Double(arc4random_uniform(UInt32(1000)))/1000.0, Double(arc4random_uniform(UInt32(1000)))/1000.0))
//    }
//  }
//  return result
//}



//public func ClusterSet(n: Int = 100, means: Array<(Float, Float)>, sd: Float = 0.05)  -> Array<Centroid> {
//  // used for creating random point sets
//  var result: Array<Centroid> = []
//  for mean in means {
//    for _ in 1...n {
//      let x = Float(nextGaussian()) * sd + mean.0
//      let y = Float(nextGaussian()) * sd + mean.1
//      result.append(Centroid(x: Double(x), y: Double(y)))
//    }
//    for _ in 1...(n/4) {
//      result.append(Centroid(x: Double(arc4random_uniform(UInt32(1000)))/1000.0, y: Double(arc4random_uniform(UInt32(1000)))/1000.0))
//    }
//  }
//  return result
//}


// =================================

//
//
//public func CentroidSet(n: Int = 50, d: Int = 2)  -> Array<Centroid> {
//  // used for creating random point sets
//  var result: Array<Centroid> = []
//  for _ in 1...n {
//    let rand_x = Double(arc4random_uniform(UInt32(1000)))/1000.0
//    let rand_y = Double(arc4random_uniform(UInt32(1000)))/1000.0
//    result.append(Centroid(x: rand_x, y: rand_y))
//  }
//  return result
//}

// ===================================

//
//
//public class Centroid : ProtoCentroid, Hashable {
//  public var count: Int = 1
//  public var size: Double = 0.0
//  public var x: Double
//  public var y: Double
//  public var centroid: (Double,Double)
//  public var id: String
//
//  init(x: Double, y: Double ) {
//    // not sure where the extra count number is coming from. e.g 50 points creates a sum total of 99 count after clustering. I think removing 1 here each time works. Now 50 creates 49...
//    self.x = x
//    self.y = y
//    self.centroid = (x, y)
//    self.id = UUID().uuidString
//  }
//
//  public var hashValue: Int {
//    get {
//      return self.id.hashValue
//    }
//  }
//  public var getHash: Int {
//    return self.id.hashValue
//    //    return unsafeBitCast(self.centroid.0.hashValue << 32 ^ self.centroid.1.hashValue, to: Int.self)
//  }
//}

//public func ==(lhs: Centroid, rhs: Centroid) -> Bool {
//  return lhs.id == rhs.id }
//public func !=(lhs: Centroid, rhs: Centroid) -> Bool {
//  return !(lhs.id == rhs.id)
//}


//===================================================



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
