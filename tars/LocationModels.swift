//
//  LocationModels.swift
//  tars
//
//  Created by Andrew Hill on 12/23/16.
//  Copyright © 2016 Andrew Hill. All rights reserved.
//

import Foundation
import RealmSwift

public extension Tars {
  
  public func labelClusters() {
    let homeScores = self.homeScores()
    let homeBest = homeScores.max()
    let homeIndex = homeScores.index(of: homeBest!)
    
    let workScores = self.workScores()
    let workThreshold = workScores.max()! * 0.1
    let workIndices = workScores.map{ $0 > workThreshold}
    
    // upload our latest AddC cluster centroids
    for (idx, rollup) in self.addc.clusters.enumerated() {
      if rollup.count > 0 {
        try! self.realm.write {
          for tag in self.addc.clusters[idx].tags {
            self.realm.delete(tag)
            self.addc.clusters[idx].tags.removeAll()
          }
          if idx == homeIndex {
            let tag = Tag(text: "home", score: homeBest!)
            self.addc.clusters[idx].tags.append(tag)
          }
          if workIndices[idx] == true {
            let tag = Tag(text: "work", score: workScores[idx])
            self.addc.clusters[idx].tags.append(tag)
          }
        }
      }
    }
  }
  
  public func globalDensityWeekly(at: Date) -> Double {
    /* calculates the most dense cluster given at a time, at */
    let interval = at.timeIntervalSince1970
    let calendar = Calendar.current
    let startOfWeek = calendar.date(from: calendar.dateComponents([.yearForWeekOfYear, .weekOfYear], from: at))?.timeIntervalSince1970
    let p = interval - startOfWeek!
    return self.globalDensityWeekly(p)
  }
  
  public func globalDensityWeekly(_ p: Double) -> Double {
    /* calculates the global density across all known clusters at a time, at */
    var globalDensity = 0.0
    var count = 0.1
    for cluster in self.addc.clusters {
      if let h = cluster.timeOfWeekHist {
        globalDensity += h.density(p)
        count += 1
      }
    }
    return globalDensity / count
  }
  
  public func mostDenseWeekly(at: Date) -> Cluster? {
    /* calculates the most dense cluster given at a time, at */
    let interval = at.timeIntervalSince1970
    let calendar = Calendar.current
    let startOfWeek = calendar.date(from: calendar.dateComponents([.yearForWeekOfYear, .weekOfYear], from: at))?.timeIntervalSince1970
    let x = interval - startOfWeek!
    return self.mostDenseWeekly(x)
  }
  
  public func mostDenseWeekly(_ x: Double) -> Cluster? {
    /* calculates the most dense cluster given at a time, at */
    var x = x
    var g = 0.0
    var days = 0
    var densityMax = 0.0
    var result: Cluster = self.addc.clusters.first!
    while g == 0.0 && days < 7 {
      g = self.globalDensityWeekly(x)
      var tries = 0
      while g == 0.0 && tries < 24 { // shift up to 3 hour earlier if no data found
        g = self.globalDensityWeekly(x - 450*Double(tries))
        tries += 1
      }
      for cluster in self.addc.clusters {
        if let h = cluster.timeOfWeekHist {
          let density = h.gpdf(g: g, x: x)
          if density > densityMax {
            densityMax = density
            result = cluster
          }
        }
      }
      days += 1
      x -= (3600 * 24) // remove a day
      if x < 0 {
        x = x + 7 * 24 * 3600
      }
    }
    if densityMax == 0 {
      return nil
    }
    return result
  }
  
  public func homeScore(_ c: Cluster) -> Double {
    var score = 0.0
    for day in 0..<7 { // sun-sat
      for hour in 0..<5 { //12am - 4am
        var t = Double(day * 24 * 3600) + Double(hour * 3600)
        var g = 0.0
        for _ in 0...11 {
          g = self.globalDensityWeekly(t)
          if g != 0.0 {
            if let hist = c.timeOfWeekHist {
              score += hist.gpdf(g: g, x: t)
            }
          }
          t += 300
        }
      }
    }
    return score
  }
  
  public func homeScores() -> [Double] {
    var scores = [Double]()
    for c in self.addc.clusters {
      scores.append(self.homeScore(c))
    }
    return scores
  }
  
  public func workScore(_ c: Cluster) -> Double {
    var score = 0.0
    for day in 1..<6 { // mon-fri
      for hour in 10..<16 { // 10am - 3pm
        var t = Double(day * 24 * 3600) + Double(hour * 3600)
        var g = 0.0
        for _ in 0...11 {
          g = self.globalDensityWeekly(t)
          if g != 0.0 {
            if let hist = c.timeOfWeekHist {
              score += hist.gpdf(g: g, x: t)
            }
          }
          t += 300
        }
      }
    }
    return score
  }
  
  public func workScores() -> [Double] {
    var scores = [Double]()
    for c in self.addc.clusters {
      scores.append(self.workScore(c))
    }
    return scores
  }
  
  public func printLocationPrediction(_ iSec: Double = 300, range: Double = 3600 * 24 * 7.0) {
    /* prints the predicted future over 1 week across iSec interval (default 5 minutes) */
    let days = ["sun", "mon", "tue", "wed", "thu", "fri", "sat"]
    for i in 0..<Int(floor(range/iSec)) {
      let now = Double(i) * iSec
      let day = floor(now / (3600*24))
      let hour = floor((now - (day*3600*24)) / 3600)
      let minute = floor((now - (day*(3600*24)) - (hour * (3600))) / 60)
      if let c = self.mostDenseWeekly(now) {
        var label = ""
        var lastV = 0.0
        for tag in c.tags {
          if tag.score > lastV {
            lastV = tag.score
            label = tag.text
          }
        }
        print(days[Int(day)] + ", " + String(Int(hour)) + ":" + String(Int(minute)) + ", " + label + ", " + String(c.y) + ", " + String(c.x))
      }
      //      else {
      //        print(days[Int(day)] + "-" + String(Int(hour)) + ":" + String(Int(minute)), ",,,")
      //      }
    }
  }
  
  public func createPrediction(_ now: Double = 0) -> (Double, String, Double, Double, String) {
    if let c = self.mostDenseWeekly(now) {
      let labels = Array(c.tags).map({ $0.text })
      return (now, c.id, c.x, c.y, labels.joined(separator: ":"))
    } else {
      return (now, "", DBL_MAX, DBL_MAX, "")
    }
  }
  
  public func createPrediction(interval: Double = 600, start: Double = 0.0, end: Double = 3600 * 24 * 7.0) -> Array<(Double, String, Double, Double, String)> {
    self.labelClusters()
    var results = Array<(Double, String, Double, Double, String)>()
    for i in Int(floor(start/interval))..<Int(floor(end/interval)) {
      let now = Double(i) * interval
      results.append(createPrediction(now))
    }
    return results
  }
}
