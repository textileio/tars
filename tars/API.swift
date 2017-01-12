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
    func update(current: Date, next: Date, second: Double, threshold: Double = 0.49) -> Bool {
      var g = 0.0
      var total = 0
      var ids = Array<String>()
      var densities = Array<Double>()
      for cluster in self.addc.clusters {
        if let h = cluster.timeOfWeekHist {
          let d = h.density(second)
          ids.append(cluster.id)
          densities.append(d)
          g += d
          total += h.total
        }
      }
      let probabilityThreshold = threshold / Double(total)
      guard let maxDensityIndex = densities.enumerated().max(by: { $0.element < $1.element })?.offset else { return false }
      let cluster = addc.clusters[maxDensityIndex]
      if let h = cluster.timeOfWeekHist {
        let bayes = h.pdf(second) * (Double(h.total) / Double(total)) / g
        if bayes > probabilityThreshold {
          if (lastId() == cluster.id ) {
            if let last = results.last {
              if case .place(let segment) = last {
                /* the same place was predicted again, so update the endtime */
                segment.update(endDate: next, probability: bayes)
              }
            }
          } else {
            /* a new place has been predicted, so forget the old one and create a new one */
            let place: SegmentStreamable = .place(segment: PlaceSegment(cluster: cluster, startDate: current, endDate: next, probability: bayes))
            results.append(place)
          }
          return true
        }
      }
      return false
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
        p -= 7 * 24 * 3600.0
      }
      var best = update(current: current, next: next, second: p)
      if !best {
        /* no match, try one day before, with a slightly higher cutoff */
        var past = p - 24*3600
        if past < 0 {
          past += 7 * 24 * 3600.0
        }
        best = update(current: current, next: next, second: past, threshold: 0.51)
      }
      
      if !best {
        /* still no match, try one day after, with a slightly higher cutoff */
        var future = p + 24*3600
        if future > 7 * 24 * 3600.0 {
          future -= 7 * 24 * 3600.0
        }
        best = update(current: current, next: next, second: future, threshold: 0.51)
      }
    }
    return results
  }
  
  public func getClusterResults() -> Array<ClusterResult>{
    // update labels on clusters
    self.labelClusters()
    // upload our latest AddC cluster centroids
    let group_id = ISO8601DateFormatter().string(from: Date())
    var current: Array<ClusterResult> = []
    for (idx, rollup) in self.addc.clusters.enumerated() {
      if rollup.count > 0 {
        let result = ClusterResult(cluster: self.addc.clusters[idx], externalId: self.rollupHrId, group_id: group_id)
        current.append(result)
      }
    }
    return current
  }
  
  public func update(x: Double, y: Double, datetime: Date, motionType: Int) -> (Double, String) {
    let interval = datetime.timeIntervalSince1970
    
    self.lastRecord = datetime.timeIntervalSince1970
    
    var result: (Double, String) = (0.0, "")
    if motionType == 0 {
      result = self.addc.add(x: x, y: y, datetime: datetime)
      self.pointTally+=1
      self.lastX = x
      self.lastY = y
    } else if motionType == 1 {
      // only clusters points from walking if they are within 50m of the last Static point
      if Haversine(x1: x, y1: y, x2: self.lastX, y2: self.lastY) < 50 {
        result = self.addc.add(x: x, y: y, datetime: datetime)
        self.pointTally+=1
      }
    }
    
    if interval > self.updateFrequency + self.updateLast && self.pointTally >= 100  {
      // Score the locations for labeling
      self.updates = true
      self.pointTally = 0
      self.updateLast = interval
    }
    self.save()
    return result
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
  
  
  public func blend(x: Double, y: Double, datetime: Date) {
    // no longer called since the location manager should handle...
    /*
     * Check if the last point seen was in a reasonable time frame and
     * within a reasonable distance.
     * If true, assume the person was in that earlier location the entire
     * time difference. Add buffer points to the clustering for that location
     */
    let timeDiff = (datetime.timeIntervalSince1970 - self.lastRecord) / 60.0
    if self.lastX < DBL_MAX {
      let distance = Haversine(x1: self.lastX, y1: self.lastY, x2: x, y2: y)
      // are the points reasonably close...
      if distance < 20 {
        // did the points happen within 15 minutes and 4 hours (arb)
        if timeDiff < 120 && timeDiff > 5 {
          let count = Int(timeDiff) // one for every 30 seconds
          // adds a bunch more records of that last point where we dwelled
          _ = self.addc.add(x: self.lastX, y: self.lastY, datetime: datetime, count: count)
        }
      }
    }
  }
}
