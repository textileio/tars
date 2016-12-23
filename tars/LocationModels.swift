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

public extension Cluster {
  func homeScore() -> Double {
    var score = 0.0
    for day in 0..<7 { // sun-sat
      for hour in 0..<5 { //12am - 4am
        let t = Double(day * 24 * 3600) + Double(hour * 3600)
        score += (self.timeOfWeekHist?.pdf(t))!
        score += (self.timeOfWeekHist?.pdf(t + 1800))!
      }
    }
    return score
  }
  func workScore() -> Double {
    var score = 0.0
    for day in 1..<6 { // mon-fri
      for hour in 10..<16 { // 10am - 3pm
        let t = Double(day * 24 * 3600) + Double(hour * 3600)
        score += (self.timeOfWeekHist?.pdf(t))!
        score += (self.timeOfWeekHist?.pdf(t + 1800))!
      }
    }
    return score
  }
}
