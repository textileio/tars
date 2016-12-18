//
//  util.swift
//  tars
//
//  Created by Andrew Hill on 12/1/16.
//  Copyright © 2016 Andrew Hill. All rights reserved.
//

import Foundation
import GLKit

// BEGIN STREAMHIST UTILS //


func ewma(old: Int, new: Int, alpha: Double) -> Int {
  return Int(Double(new)*(1 - alpha) + Double(old)*alpha)
}

func _estimate_alpha(_ N: Double) -> Double {
  return 2.0 / (N + 1)
}

func _find_z(a: Double, b: Double, c: Double) -> Double? {
  let candidate_roots = roots(a: a, b: b, c: c)
  for candidate_root in candidate_roots {
    if candidate_root >= 0 && candidate_root <= 1{
      return candidate_root
    }
  }
  return nil
}

func roots(a: Double, b: Double, c: Double) -> Array<Double> {
  // Super simple quadratic solver.
  var d = pow(b,2.0) - (4.0 * a * c)
  if d >= 0 {
    d = sqrt(d)
    let x1 = (-b + d)/(2.0*a)
    let x2 = (-b - d)/(2.0*a)
    return [x1, x2]
  }
  return []
}

func linspace(start: Double, stop: Double, num: Int) -> Array<Double> {
  let itr = (stop - start) / Double(num)
  var result: Array<Double> = []
  var curr = start
  result.append(start)
  while curr < stop {
    curr += itr
    result.append(curr)
  }
  return result
}

// BEGIN ADDC UTILS //

class Kernel {
  func gaussian (pt1: Cluster, pt2: Cluster, sigma: Int = 1) -> Double {
    return exp(-(Double(Haversine(p1: pt1, p2: pt2))/2*pow(Double(sigma), 2)))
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
  return c * 6371 //earth raius in km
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
