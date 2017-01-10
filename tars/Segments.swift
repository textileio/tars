//
//  Cluster.swift
//  tars
//
//  Created by Andrew Hill on 12/18/16.
//  Copyright © 2016 Andrew Hill. All rights reserved.
//


import Foundation
import RealmSwift

public class PlaceSegment {
  public var type: String = ""
  public var startDate: Date = Date()
  public var endDate: Date = Date()
  public var id: String = ""
  public var primaryTag: String = ""
  public var secondaryTag: String = ""
  public var lon: Double = 0.0
  public var lat: Double = 0.0
  public var lastUpdate: Date = Date()
  public var probability: Double = 0.0
  public init(cluster: Cluster, startDate: Date, endDate: Date, probability: Double) {
    self.type = "place"
    self.startDate = startDate
    self.endDate = endDate
    self.id = cluster.id
    self.lat = cluster.y
    self.lon = cluster.x
    self.probability = probability
    
    // figure out what tags are available
    if let first = cluster.tags.first {
      var maxTag = first
      var secTag = first
      if cluster.tags.count > 1 {
        for tag in cluster.tags {
          if tag != maxTag {
            if tag.score > maxTag.score {
              maxTag = tag
            } else if tag.score > secTag.score {
              secTag = tag
            }
          }
        }
      }
      self.primaryTag = maxTag.text
      if maxTag != secTag {
        self.secondaryTag = secTag.text
      }
    }
  }
  public func update(endDate: Date, probability: Double) {
    self.endDate = endDate
    /* we could do better than just tracking max, but for now good */
    self.probability = max(probability, self.probability)
  }
}

public enum SegmentStreamable {
  case none
  case place(segment: PlaceSegment)
}
