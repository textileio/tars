//
//  util.swift
//  tars
//
//  Created by Andrew Hill on 12/1/16.
//  Copyright © 2016 Andrew Hill. All rights reserved.
//

import Foundation

public func FakeRandomPointArray(n: Int = 50, d: Int = 2)  -> Array<(Double, Double)> {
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

public func FakeClusterPointArray(n: Int = 100, means: Array<(Double, Double)>, sd: Double = 0.05)  -> Array<(Double, Double)> {
  // used for creating random point sets
  var result: Array<(Double, Double)> = []
  for mean in means {
    for _ in 1...n {
      let x = Double(nextGaussian()) * sd + mean.0
      let y = Double(nextGaussian()) * sd + mean.1
      result.append((x, y))
    }
    for _ in 1...(n/2) {
      result.append((
        Double(arc4random()) / Double(UINT32_MAX),
        Double(arc4random()) / Double(UINT32_MAX))
      )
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
