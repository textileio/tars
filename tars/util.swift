//
//  util.swift
//  tars
//
//  Created by Andrew Hill on 12/1/16.
//  Copyright © 2016 Andrew Hill. All rights reserved.
//

import Foundation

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
    return exp(-(pow(Double(Euclidean(p1: pt1, p2: pt2)), 2)/2*pow(Double(sigma), 2)))
  }
  func gaussian (x1: Double, y1: Double, x2: Double, y2: Double, sigma: Int = 1) -> Double {
    return exp(-(pow(Double(Euclidean(x1: x1, y1: y1, x2: x2, y2: y2)), 2)/2*pow(Double(sigma), 2)))
  }
}

func Haversine(p1: Cluster, p2: Cluster) -> Double {
  return Haversine(x1: p1.x, y1: p1.y, x2: p2.x, y2: p2.y)
}

func Haversine(x1: Double, y1: Double, x2: Double, y2: Double) -> Double {
  let DEG_TO_RAD = 0.017453292519943295769236907684886
  let EARTH_RADIUS_IN_METERS = 6372797.560856
  
  let latitudeArc  = (y1 - y2) * DEG_TO_RAD
  let longitudeArc = (x1 - x2) * DEG_TO_RAD
  var latitudeH = sin(latitudeArc * 0.5)
  latitudeH *= latitudeH
  var lontitudeH = sin(longitudeArc * 0.5)
  lontitudeH *= lontitudeH
  let tmp = cos(y1*DEG_TO_RAD) * cos(y2*DEG_TO_RAD)
  return EARTH_RADIUS_IN_METERS * 2.0 * asin(sqrt(latitudeH + tmp*lontitudeH))
}

public func Euclidean (p1: Cluster, p2: Cluster) -> Double {
  return Euclidean(x1: p1.x, y1: p1.y, x2: p2.x, y2: p2.y)
}
public func Euclidean(x1: Double, y1: Double, x2: Double, y2: Double) -> Double {
  let xDist: Double = pow(x2 - x1, 2)
  let yDist: Double = pow(y2 - y1, 2)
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

func getSecondOfWeek(_ datetime: Date) -> Double {
  let interval = datetime.timeIntervalSince1970
  let calendar = Calendar.current
  let startOfWeek = calendar.date(from: calendar.dateComponents([.yearForWeekOfYear, .weekOfYear], from: datetime))?.timeIntervalSince1970
  return interval - startOfWeek!
}

