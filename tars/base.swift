import Foundation
import ObjectMapper
import RealmSwift
import GLKit

open class Cluster: Object {
  dynamic public var id: String = ""
  dynamic public var count: Int = 0
  dynamic public var size: Double = 0.0
  dynamic public var x: Double = 0.0
  dynamic public var y: Double = 0.0
  dynamic public var valid: Bool = false
  dynamic public var neighId: String = ""
  dynamic public var neighDist: Double = DBL_MAX
  
  override open static func primaryKey() -> String? {
    return "id"
  }
  
  override open var hashValue: Int {
    get {
      return self.id.hashValue
    }
  }
  
//  required convenience public init?(map: Map) {
//    self.init()
//    neighDist = (try? map.value("neighDist")) ?? DBL_MAX
//    neighId = (try? map.value("neighbor_id")) ?? ""
//    id = (try? map.value("id")) ?? UUID().uuidString
//    valid = true
//  }
  
  convenience public init(x: Double, y: Double) {
    self.init()
    self.x = x
    self.y = y
    self.valid = true
    self.neighId = self.id
    self.neighDist = DBL_MAX
    self.id = UUID().uuidString
  }
  
  public func update(x: Double, y: Double) {
    self.x = x
    self.y = y
    if !self.valid {self.valid = true}
  }
  
//  public func mapping(map: Map) {
//    id        <- map["orig_id"]
//    x         <- map["x"]// potentially convert this to geojson format
//    y         <- map["y"]
//    count     <- map["count"]
//    size      <- map["size"]
//    neighId   <- map["neighbor_id"]
//    neighDist <- map["neighbor_distance"]
//  }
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

func Haversine(p1: Cluster, p2: Cluster) -> Double {
  return Haversine(x1: p1.x, y1: p1.y, x2: p2.x, y2: p2.y)
}

func Haversine(x1: Double, y1: Double, x2: Double, y2: Double) -> Double {
  let x1 = Double(GLKMathDegreesToRadians(Float(x1)))
  let y1 = Double(GLKMathDegreesToRadians(Float(y1)))
  let x2 = Double(GLKMathDegreesToRadians(Float(x2)))
  let y2 = Double(GLKMathDegreesToRadians(Float(y2)))
  
  let dlon = x2 - x1
  let dlat = y2 - y1
  
  let a = pow(sin(dlat/2),2.0) + cos(y1) * cos(y2) * pow(sin(dlon/2),2.0)
  let c = 2 * asin(sqrt(a))
  return c * 63710000 //earth raius in meters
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
