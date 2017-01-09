//
//  Bin.swift
//  tars
//
//  Created by Andrew Hill on 12/18/16.
//  Copyright © 2016 Andrew Hill. All rights reserved.
//

import Foundation
import RealmSwift

open class Bin: Object {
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
//  lhs.count = count
//  lhs.value = value
//  return lhs
  return Bin(value: value, count: count, histId: "")
}
