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
  
  public func segments(duration: String, interval: Double = 300, start: Date = Date()) -> Array<SegmentStreamable> {
    
    var results = Array<SegmentStreamable>()
    let x = getSecondOfWeek(start)
    var end: Double = 3600.0
    switch duration {
      case "hour": end = 3600.0
      case "day": end = 3600 * 24.0
      case "week": end = 3600 * 24 * 7.0
      default: end = 3600.0
    }
    
    self.labelClusters()
    
    func lastId() -> String {
      if let last = results.last {
        if case .place(let segment) = last {
          return segment.id
        }
      }
      return ""
    }
    
    let calendar = Calendar.current
    var i = 0.0
    while i < end {
      i += interval
      
      let current = calendar.date(byAdding: .second, value: Int(i), to: start)!
      let next = calendar.date(byAdding: .second, value: Int(interval), to: current)!
      
      var p = x + Double(i)
      // wrap around at the end of the week
      if p > 7 * 24 * 3600.0 {
        p = p - 7 * 24 * 3600.0
      }
      var g = 0.0
      var total = 0
      var ids = Array<String>()
      var densities = Array<Double>()
      for cluster in self.addc.clusters {
        if let h = cluster.timeOfWeekHist {
          let d = h.density(p)
          ids.append(cluster.id)
          densities.append(d)
          g += d
          total += h.total
        }
      }
      let probabilityThreshold = 0.5 / Double(total)
      let maxDensity = densities.max()
      let indexOfMax = densities.index(of: maxDensity!)
      let cluster = self.addc.clusters[indexOfMax!]
      if let h = cluster.timeOfWeekHist {
        let prob = h.pdf(p) * (Double(h.total) / Double(total)) / g
        if prob >= probabilityThreshold {
          if (lastId() == cluster.id ) {
            if let last = results.last {
              if case .place(let segment) = last {
                segment.endDate = next
              }
            }
          } else {
            let place: SegmentStreamable = .place(segment: PlaceSegment(cluster: cluster, startDate: current, endDate: next))
            results.append(place)
          }
        }
      }
    }
    return results
  }
}

/* Deprecated API methods */

public extension Tars {
  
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
