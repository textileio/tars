//
//  Cluster.swift
//  tars
//
//  Created by Andrew Hill on 12/18/16.
//  Copyright © 2016 Andrew Hill. All rights reserved.
//


import Foundation
import RealmSwift

//extension Date {
//  struct Gregorian {
//    static let calendar = Calendar(calendarIdentifier: CalendarIdentifierGregorian)!
//  }
//  var startOfWeek: NSDate {
//    return Gregorian.calendar.dateFromComponents(Gregorian.calendar.components([.YearForWeekOfYear, .WeekOfYear ], fromDate: self))!
//  }
//}
open class Tag: Object {
  dynamic public var text: String = ""
  dynamic public var score: Double = 0.0
  convenience public init(text: String, score: Double) {
    self.init()
    self.text = text
    self.score = score
  }
}

open class Cluster: Object {
  
  dynamic public var id: String = ""
  dynamic public var count: Int = 0
  dynamic public var size: Double = 0.0
  dynamic public var x: Double = 0.0
  dynamic public var y: Double = 0.0
  dynamic public var lastUpdate: Double = 0.0
  dynamic public var valid: Bool = false
  dynamic public var neighId: String = ""
  dynamic public var neighDist: Double = DBL_MAX
  dynamic public var timeOfWeekHist: StreamHist? = nil
  dynamic public var avgBinWidth: Int = 60*30 // entire week broken into 15 minute segments
  public var tags = List<Tag>()
  
  convenience public init(x: Double, y: Double, datetime: Date) {
    self.init()
    self.x = x
    self.y = y
    self.valid = true
    self.neighId = self.id
    self.neighDist = DBL_MAX
    self.id = UUID().uuidString
    self.timeOfWeekHist = StreamHist(maxbins: 15, weighted: false, locationId: self.id)
    self.timeOfWeekHist?.avgBinWidth = self.avgBinWidth
    self.timeOfWeekHist?.update(n: self.getTow(datetime))
    self.lastUpdate = datetime.timeIntervalSince1970
  }
  
  override open static func primaryKey() -> String? {
    return "id"
  }
  
  open var histMin: Double {
    return self.timeOfWeekHist!._min
  }
  
  open func ready(_ d: Double) -> Bool {
    return self.lastUpdate + 30 > d
  }
  
  open var histMax: Double {
    return self.timeOfWeekHist!._max
  }
  
  override open var hashValue: Int {
    get {
      return self.id.hashValue
    }
  }
  
  func getTod(_ datetime: Date) -> Double {
    let interval = datetime.timeIntervalSince1970
    let calendar = Calendar.current
    let startOfToday = calendar.startOfDay(for: datetime).timeIntervalSince1970
    return interval - startOfToday
  }
  
  func getDow(_ datetime: Date) -> Int {
    let calendar = Calendar.current
    return calendar.component(.weekday, from: datetime)
  }
  
  func getTow(_ datetime: Date) -> Double {
    let interval = datetime.timeIntervalSince1970
    let calendar = Calendar.current
    let startOfWeek = calendar.date(from: calendar.dateComponents([.yearForWeekOfYear, .weekOfYear], from: datetime))?.timeIntervalSince1970
    return interval - startOfWeek!
  }
  
  public func update(x: Double, y: Double, d: Double) {
    self.x = x
    self.y = y
    self.timeOfWeekHist?.update(n: d)
    self.lastUpdate = d
    if !self.valid {self.valid = true}
  }
}

public func ==(lhs: Cluster, rhs: Cluster) -> Bool {
  return lhs.id == rhs.id }
public func !=(lhs: Cluster, rhs: Cluster) -> Bool {
  return !(lhs.id == rhs.id)
}

//func interact(u: Cluster, v: Cluster) -> Cluster {
//  return Cluster(
//    x: (u.x + v.x) / 2.0,
//    y: (u.y + v.y) / 2.0
//  )
//}

