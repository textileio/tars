//
//  LocationModels.swift
//  tars
//
//  Created by Andrew Hill on 12/23/16.
//  Copyright © 2016 Andrew Hill. All rights reserved.
//

import Foundation


//protocol LocationModels {
//  func someMethod()  // here is the method declaration
//  
//}

public extension Tars {
  
  public func homeScore(_ c: Cluster) -> Double {
    var score = 0.0
    for day in 0..<7 { // sun-sat
      for hour in 0..<5 { //12am - 4am
        let t = Double(day * 24 * 3600) + Double(hour * 3600)
        let g = self.globalDensityWeekly(t)
        if g != 0.0 {
          if let hist = c.timeOfWeekHist {
            score += hist.gpdf(g: g, x: t)
            score += hist.gpdf(g: g, x: t+1800.0)
          }
        }
      }
    }
    return score
  }
  
  public func homeScores() -> [Double] {
    var scores = [Double]()
    for c in self.StreamingClusters.clusters {
      scores.append(self.homeScore(c))
    }
    return scores
  }
  
  public func workScore(_ c: Cluster) -> Double {
    var score = 0.0
    for day in 1..<6 { // mon-fri
      for hour in 10..<16 { // 10am - 3pm
        let t = Double(day * 24 * 3600) + Double(hour * 3600)
        let g = self.globalDensityWeekly(t)
        if g != 0.0 {
          if let hist = c.timeOfWeekHist {
            score += hist.gpdf(g: g, x: t)
            score += hist.gpdf(g: g, x: t+1800.0)
          }
        }
      }
    }
    return score
  }
  
  public func workScores() -> [Double] {
    var scores = [Double]()
    for c in self.StreamingClusters.clusters {
      scores.append(self.workScore(c))
    }
    return scores
  }
}
