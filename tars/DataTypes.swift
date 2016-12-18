//
//  DataTypes.swift
//  tars
//
//  Created by Andrew Hill on 12/17/16.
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
func interact(u: Cluster, v: Cluster) -> Cluster {
  return Cluster(
    x: (u.x + v.x) / 2.0,
    y: (u.y + v.y) / 2.0
  )
}

public class Bin: Object {
  /*Histogram bin object.
   
   This class implements a simple (value, count) histogram bin pair with
   several added features such as the ability to merge two bins, comparison
   methods, && the ability to export && import from dictionaries . The Bin
   class should be used in conjunction with the StreamHist.
   */
  dynamic public var value: Double = 0
  dynamic public var count: Int = 1
  dynamic public var histId: String = ""
  
  convenience public init(value: Double, count: Int, histId: String){
    /*Create a Bin with a given mean && count.
     
     Parameters
     ----------
     value : float
     The mean of the bin.
     count : int (default=1)
     The number of points in this bin. It is assumed that there are
     `count` points surrounding `value`, of which `count/2` points are
     to the left && `count/2` points are to the right.
     */
    self.init()
    self.value = value
    self.count = count
    self.histId = histId
  }
  
  //  func from_dict(cls, d){
  //    /*Create a bin instance from a dictionary.
  //
  //     Parameters
  //     ----------
  //     d : dict
  //     The dictionary must at a minimum a `mean` or `value` key. In
  //     addition, it may contain a `count` key which contains the number
  //     of points in the bin.
  //     */
  //    value = d.get("mean", d.get("value", None), None)
  //    if value is None{
  //      raise ValueError("Dictionary must contain a mean or value key.")
  //    }
  //    return cls(value=value, count=d.get("count", 1))
  //  }
  
  //  public func get(_ index: Int) {
  //    /*Alternative method for getting the bin's mean && count.
  //
  //     Parameters
  //     ----------
  //     index : int
  //     The index must be either 0 or 1, where 0 gets the mean (value),
  //     && 1 gets the count.
  //     */
  //    if index == 0 {
  //      return self.value
  //    } elif index == 1{
  //      return self.count
  //    }
  //    raise IndexError("Invalid index (must be 0 or 1).")
  //  }
  public var string: String {
    /*Simple representation of a histogram bin.
     
     Returns
     -------
     Bin(value=`value`, count=`count`) where value && count are the bin's
     stored mean && count.
     */
    return"Bin(value=\(self.value),  count=\(self.count))"
  }
  
  func merge(_ rhs: Bin){
    /*Merge another bin into this one.
     
     Parameters
     ----------
     rhs : Bin
     The bin that will be merged into this bin.
     */
    let count = self.count + rhs.count // Summed heights
    var value = 0.0
    if count >= 0 {
      // Weighted average
      value = (self.value * Double(self.count) + rhs.value * Double(rhs.count)) / Double(count)
    } else {
      value = 0.0
    }
    self.count = count
    self.value = value
  }
  
  func merge(value: Double, count: Int){
    /*Merge another bin into this one.
     
     Parameters
     ----------
     rhs : Bin
     The bin that will be merged into this bin.
     */
    let newCount = self.count + count // Summed heights
    var newValue = 0.0
    if newCount >= 0 {
      // Weighted average
      newValue = (self.value * Double(self.count) + value * Double(count)) / Double(newCount)
    } else {
      newValue = 0.0
    }
    self.count = newCount
    self.value = newValue
  }
}

extension Array where Element: Bin {
  // maybe do fancy sutff here
  public func bisect (value: Double) -> Int {
    if let result = self.index(where: {$0.value >= value}) {
      return result
    } else {
      return self.count
    }
  }
  public func bisect_left(value: Double) -> Int {
    return self.index(where: {$0.value >= value})!
  }
  public func bisect_right(value: Double) -> Int {
    return self.index(where: {$0.value > value})!
  }
  public mutating func sortedInsert (_ new: Element){
    if self.count <= 1 {
      self.append(new)
    } else {
      var y = 0
      while y < self.count && self[y].value < new.value {
        y += 1
      }
      self.insert(new, at: y)
    }
  }
  public mutating func resort (at: Int){
    guard self.count > 1 else { return } // nothing to sort
    guard at < self.count - 1 else { return } // it's already max
    var y = at + 1
    var update = false
    while y < self.count && self[y].value < self[at].value {
      y += 1
      update = true
    }
    if update {
      // the old binswitcheroo
      let element = self.remove(at: at)
      self.insert(element, at: y - 1)
    }
  }
}

//extension Collection {
/// Finds such index N that predicate is true for all elements up to
/// but not including the index N, and is false for all elements
/// starting with index N.
/// Behavior is undefined if there is no such N.

//}

/*Tests for equality of two bins.*/
public func == (lhs: Bin, rhs: Bin) -> Bool {
  return lhs.value == rhs.value }
public func != (lhs: Bin, rhs: Bin) -> Bool {
  return !(lhs.value == rhs.value)
}
public func < (lhs: Bin, rhs: Bin) -> Bool {
  return !(lhs.value < rhs.value)
}
public func > (lhs: Bin, rhs: Bin) -> Bool {
  return !(lhs.value > rhs.value)
}
public func + (lhs: Bin, rhs: Bin) -> Bin {
  let count = lhs.count + rhs.count // Summed heights
  var value = 0.0
  if count >= 0 {
    // Weighted average
    value = (lhs.value * Double(lhs.count) + rhs.value * Double(rhs.count)) / Double(count)
  } else {
    value = 0.0
  }
  return Bin(value: value, count: count, histId: "")
}

