//
//  TestUtils.swift
//  tars
//
//  Created by Andrew Hill on 12/17/16.
//  Copyright © 2016 Andrew Hill. All rights reserved.
//

import Foundation
import XCTest
import SwiftyJSON

public class Uniform {
  // a and b are endpoints, that is
  // values will be distributed uniformly between points a and b
  var a: Double
  var b: Double
  
  public init(_ a: Double, _ b: Double) {
    self.a = a
    self.b = b
  }
  
  public func Quantile(_ p: Double) -> Double {
    if p>=0 && p<=1{
      return p*(b-a)+a
    }
    return Double.nan
  }
  
  // single continuous Random value
  public func Random() -> Double {
    return self.Quantile(Double(drand48()))
  }
  
  // array of discrete Random values
  public func Random(_ n: Int) -> [Double] {
    var results: [Double] = []
    for _ in 0..<n {
      results.append(self.Random())
    }
    return results
  }
}

public class Normal {
  // mean and variance
  var m: Double
  var v: Double
  let pi = M_PI
  
  public init(_ m: Double, _ v: Double) {
    self.m = m
    self.v = v
  }
  
  public func Quantile(_ p: Double) -> Double {
    return self.m + pow(self.v*2,0.5)*self.erfinv(2*p - 1)
  }
  // single continuous Random value
  public func Random() -> Double {
    return self.Quantile(Double(drand48()))
  }
  // array of discrete Random values
  public func Random(_ n: Int) -> [Double] {
    var results: [Double] = []
    for _ in 0..<n {
      results.append(self.Random())
    }
    return results
  }
  
  public func erfinv(_ y: Double) -> Double {
    let center = 0.7
    let a = [ 0.886226899, -1.645349621,  0.914624893, -0.140543331]
    let b = [-2.118377725,  1.442710462, -0.329097515,  0.012229801]
    let c = [-1.970840454, -1.624906493,  3.429567803,  1.641345311]
    let d = [ 3.543889200,  1.637067800]
    if abs(y) <= center {
      let z = pow(y,2)
      let num = (((a[3]*z + a[2])*z + a[1])*z) + a[0]
      let den = ((((b[3]*z + b[2])*z + b[1])*z + b[0])*z + 1.0)
      var x = y*num/den
      x = x - (erf(x) - y)/(2.0/sqrt(M_PI)*exp(-x*x))
      x = x - (erf(x) - y)/(2.0/sqrt(M_PI)*exp(-x*x))
      return x
    } else if abs(y) > center && abs(y) < 1.0 {
      let z = pow(-log((1.0-abs(y))/2),0.5)
      let num = ((c[3]*z + c[2])*z + c[1])*z + c[0]
      let den = (d[1]*z + d[0])*z + 1
      // should use the sign public static function instead of pow(pow(y,2),0.5)
      var x = y/pow(pow(y,2),0.5)*num/den
      x = x - (erf(x) - y)/(2.0/sqrt(M_PI)*exp(-x*x))
      x = x - (erf(x) - y)/(2.0/sqrt(M_PI)*exp(-x*x))
      return x
    } else if abs(y) == 1 {
      return y*Double(Int.max)
    } else {
      // this should throw an error instead
      return Double.nan
    }
  }
}

func make_normal(_ size: Int) -> Array<Double> {
  let n = Normal(0, 1.0)
  return Array(0..<size).map{ t in n.Random() }
}

func make_uniform(_ size: Int) -> Array<Double> {
  let u = Uniform(0.0, 1.0)
  return Array(0..<size).map{ t in u.Random() }
  //  return Array(0..<size).map{ t in Double(Float(arc4random()) / Float(UINT32_MAX)) * 2 - 1 }
}

func about(_ v1: Int, _ v2: Int, _ epsilon: Double) -> Bool{
  return about(Double(v1), Double(v2), epsilon)
}

func about(_ v1: Double, _ v2: Double, _ epsilon: Double) -> Bool{
  return abs(v1 - v2) <= epsilon
}

func FakeRandomPointArray(n: Int = 50, d: Int = 2)  -> Array<(Double, Double)> {
  // used for creating random point sets
  var result = [(Double, Double)]()
  for _ in 1...n {
    result.append((
      Double(arc4random()) / Double(UINT32_MAX),
      Double(arc4random()) / Double(UINT32_MAX))
    )
  }
  return result
}

func FakeClusterPointArray(n: Int = 100, means: Array<(Double, Double)>, sd: Double = 0.0005, range: Double = 1.0)  -> Array<(Double, Double)> {
  // used for creating random point sets
  var result: Array<(Double, Double)> = []
  for mean in means {
    for _ in 1...(n/2) {
      let xy = make_normal(2)
      result.append((mean.0 + xy[0]*0.001, mean.1+xy[1]*0.001))
    }
    for _ in 1...(n/2) {
      let xy = make_uniform(2)
      result.append((xy[0] * (2 * range) - range, xy[1] * (2 * range) - range))
    }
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

func getTestPointsJSONInput(forTest test: XCTestCase, filename: String) -> JSON {
  let testBundle = Bundle(for: type(of: test))
  if let path = testBundle.path(forResource: filename, ofType: "json") {
    do {
      let data = try Data(contentsOf: URL(fileURLWithPath: path), options: .alwaysMapped)
      let result = JSON(data: data)
      if result != JSON.null {
        return result
      } else {
        print("Could not get json from file, make sure that file contains valid json.")
      }
    } catch let error {
      print(error.localizedDescription)
    }
  } else {
    print("Invalid filename/path.")
  }
  return JSON.null
}
