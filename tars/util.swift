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


func _compute_density(p: Double, bin_i: Bin, bin_i1: Bin) -> Double {
  /*Finding the density starting from the sum.
   
   s = p + (1/2 + r - r^2/2)*i + r^2/2*i1
   r = (x - m) / (m1 - m)
   s_dx = i - (i1 - i) * (x - m) / (m1 - m)
   */
  let b_diff = p - bin_i.value
  let p_diff = bin_i1.value - bin_i.value
  //  if p_diff == 0 {
  //    return 0.0
  //  }
  let bp_ratio = b_diff / p_diff
  
  let inner = Double(bin_i1.count - bin_i.count) * bp_ratio
  return (Double(bin_i.count) + inner) * (1.0 / p_diff)
}

func _compute_quantile(x: Double, bin_i: Bin, bin_i1: Bin, prev_sum: Double) -> Double {
  let d = x - prev_sum
  let a = bin_i1.count - bin_i.count
  var u = -1.0
  if a == 0 {
    let offset = d / (Double(bin_i.count + bin_i1.count) / 2.0)
    u = bin_i.value + (offset * (bin_i1.value - bin_i.value))
  } else {
    let b = 2.0 * Double(bin_i.count)
    let c = -2.0 * d
    let z = _find_z(a: Double(a), b: b, c: c)
    u = (bin_i.value + (bin_i1.value - bin_i.value) * z!)
  }
  return u
}

func _compute_sum(x: Double, bin_i: Bin, bin_i1: Bin, prev_sum: Double) -> Double{
  let b_diff = x - bin_i.value
  let p_diff = bin_i1.value - bin_i.value
  let bp_ratio = b_diff / p_diff
  
  let i1Term = 0.5 * pow(bp_ratio, 2.0)
  let iTerm = bp_ratio - i1Term
  
  let first = prev_sum + Double(bin_i.count) * iTerm
  let ss = first + Double(bin_i1.count) * i1Term
  return ss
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

func bin_sums(bins: Array<Bin>, less: Double?) -> Array<Double> {
  let max = bins.count
  var results: Array<Double> = []
  for i in 0..<max {
    let a = bins[i]
    if i + 1 < bins.count {
      let b = bins[i+1]
      if less == nil || b.value <= less! {
        results.append((Double(a.count) + Double(b.count))/2)
      }
    }
  }
  return results
}

func bin_diff(bins: Array<Bin>, weighted: Bool = false) -> Array<Double> {
  let max = bins.count
  var results: Array<Double> = []
  for i in 0..<max {
    let a = bins[i]
    if i + 1 < bins.count {
      let b = bins[i+1]
      results.append(diff(a: a, b: b, weighted: weighted))
    }
  }
  return results
}

public var _E = 2.718281828459045 // should replace with swift builtin

func diff(a: Bin, b: Bin, weighted: Bool) -> Double {
  var diff = b.value - a.value
  if weighted {
    diff *= log(_E + min(Double(a.count), Double(b.count)))
  }
  return diff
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
