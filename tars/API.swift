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
  
  func getTow(_ datetime: Date) -> Double {
    let interval = datetime.timeIntervalSince1970
    let calendar = Calendar.current
    let startOfWeek = calendar.date(from: calendar.dateComponents([.yearForWeekOfYear, .weekOfYear], from: datetime))?.timeIntervalSince1970
    return interval - startOfWeek!
  }
  
  public func segments(duration: String, interval: Double = 300, start: Date = Date()) -> Array<SegmentStreamable> {
    
    var results = Array<SegmentStreamable>()
    let x = self.getTow(start)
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
