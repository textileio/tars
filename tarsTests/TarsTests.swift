//
//  Created by Andrew Hill on 11/22/16.
//  Copyright © 2016 Andrew Hill. All rights reserved.
//

import XCTest
import RealmSwift
import SwiftyJSON
@testable import tars

class RAND {
  var now = Date()
  let calendar = Calendar.current
  
  func double() -> Double {
    return Double(arc4random()) / DBL_MAX
  }
  func increment_date() -> Date {
    self.now = calendar.date(byAdding: .second, value: 2, to: now)!
    return self.now
  }
}

class MainTarsTests: XCTestCase {
  var realm: Realm!
  var now: Date = Date()
  override func setUp() {
    super.setUp()
    // gives each test it's own Realm, keeps from write conflicts etc.
    // https://realm.io/docs/swift/latest/#configuring-the-default-realm
    Realm.Configuration.defaultConfiguration.deleteRealmIfMigrationNeeded = true
    Realm.Configuration.defaultConfiguration.inMemoryIdentifier = self.name
    self.realm = try! Realm()
    try! self.realm.write {
      self.realm.deleteAll()
    }
    self.now = Date()
  }
  
  func testCreateChain() {
    let UserClusters = Tars(realm: realm)
    XCTAssert(UserClusters.addc.clusters.count == 0)
    UserClusters.clearAll()
  }
  
  func testClusterSpeed() {
    let UserClusters = Tars(realm: realm)
    let rand = RAND()
    measure {
      _ = UserClusters.update(x: rand.double(), y: rand.double(), datetime: rand.increment_date(), motionType: 1)
    }
  }
  
  func testAddRecords() {
    let calendar = Calendar.current
    let UserClusters = Tars(realm: realm)
    let now = Date()
    var x = 0.0
    var y = 0.0
    _ = UserClusters.update(x: x, y: y, datetime: now, motionType: 1)
    var points = 1
    for i in 0...(24*12) {
      points += 1
      let next = calendar.date(byAdding: .second, value: 299 * i, to: now)!
      if (i % 2 == 0) {
        x += 0.01
        y -= 0.01
      } else {
        x += 0.00002*Double(Float(arc4random()) / Float(UINT32_MAX)) - 0.00001
        y -= 0.00002*Double(Float(arc4random()) / Float(UINT32_MAX)) - 0.00001
      }
      _ = UserClusters.update(x: x, y: y, datetime: next, motionType: 0)
    }
    // result dependant on the kmax scaling over time
    XCTAssert((UserClusters.addc.trim(p:0.02)[1].timeOfWeekHist?.bins.count)! < 30)
  }
  
  func testReloadClusters() {
    let calendar = Calendar.current
    
    var UserClusters: Tars? = Tars(realm: realm)
    
    let now = Date()
    var x = 0.0
    var y = 0.0
    let _ = UserClusters?.update(x: x, y: y, datetime: now, motionType: 1)
    
    var points = 0
    for i in 0...250 {
      points += 1
      let next = calendar.date(byAdding: .second, value: 120 * i, to: now)!
      if (i < 100 || i > 200) {
        x += 1
        y += 1
      } else {
        x += 100.0*Double(Float(arc4random()) / Float(UINT32_MAX)) - 50.0
        y += 100.0*Double(Float(arc4random()) / Float(UINT32_MAX)) - 50.0
      }
      let _ = UserClusters?.update(x: x, y: y, datetime: next, motionType: 0)
    }
    
    // result dependant on the kmax scaling through time
    XCTAssert(UserClusters?.addc.total == points)
    
    let count = UserClusters?.addc.count ?? 0
    UserClusters = nil
    
    let UserClusters2 = Tars(realm: realm)
    
    XCTAssert(count == UserClusters2.addc.clusters.count)
    
    UserClusters2.clearAll()
    
    XCTAssert(self.realm.objects(Cluster.self).count == 0)
    XCTAssert(self.realm.objects(ClusterResult.self).count == 0)
    XCTAssert(self.realm.objects(Tag.self).count == 0)
    XCTAssert(self.realm.objects(Bin.self).count == 0)
  }
  
  func testLocationModels() {
   //need to redo, location models need to be recreated though... too slow
    let calendar = Calendar.current
    let UserClusters = Tars(realm: realm)
    let now = Date()
    var x = 0.0
    var y = 0.0
    _ = UserClusters.update(x: x, y: y, datetime: now, motionType: 1)
    var points = 1
    for i in 0...(10*60) {
      points += 1
      let next = calendar.date(byAdding: .second, value: 300 * i, to: now)!
      if (i % 2 == 0) {
        x += 0.01
        y -= 0.01
      } else {
        x += 0.00002*Double(Float(arc4random()) / Float(UINT32_MAX)) - 0.00001
        y -= 0.00002*Double(Float(arc4random()) / Float(UINT32_MAX)) - 0.00001
      }
      _ = UserClusters.update(x: x, y: y, datetime: next, motionType: 0)
    }
    UserClusters.labelClusters()
    XCTAssert(UserClusters.homeScores().max()! > 0.0)
    XCTAssert(UserClusters.workScores().max()! > 0.0)
  }
  
  func testGPXData() {
    // not working...
    let UserClusters = Tars(realm: realm)
    let testBundle = Bundle(for: type(of: self))
    var geoJson: [JSON] = []
    
    if let path = testBundle.path(forResource: "points", ofType: "json") {
      do {
        let data = try Data(contentsOf: URL(fileURLWithPath: path), options: .alwaysMapped)
        let result = JSON(data: data)
        if result != JSON.null {
          var ct = 0
          for i in 0..<min(result.count, 1000) {
            print(i, self.realm.objects(Bin.self).count, UserClusters.addc.kmax)
            let row = result[i]
            let x: Double = row["location"]["coordinates"][0].double!
            let y: Double = row["location"]["coordinates"][1].double!
            let motionType: Int = row["motion_type"].int!
            let epoch: Int = Int(row["id"][1]["epoch_time"].double!)
            let date = Date(timeIntervalSince1970: TimeInterval(epoch))
            _ = UserClusters.update(x: x, y: y, datetime: date, motionType: motionType)
            ct += 1
          }
          UserClusters.labelClusters()
          for update in UserClusters.addc.clusters
          {
              var bin_values: Array<Double> = []
              var bin_counts: Array<Int> = []
              for bin in (update.timeOfWeekHist?.bins)! {
                bin_values.append(bin.value)
                bin_counts.append(bin.count)
              }
              var display = ""
              if !update.tags.isInvalidated {
                display = Array(update.tags).map({ $0.text }).joined(separator: ":")
              }
              let geoRow: JSON = [
                "type": "Feature",
                "properties": [
                  "label": display,
                  "mass": update.mass,
                  "count": update.count
//                  , "bin_values": bin_values
//                  , "bin_counts": bin_counts
                ],
                "geometry": [
                  "type": "Point",
                  "coordinates": [update.x, update.y]
                ]
              ]
              geoJson.append(geoRow)
          }
          
          let outJson: JSON = [
            "type": "FeatureCollection",
            "features": geoJson
          ]
          print("C/P The follwing into geojson.io")
          print("===============================")
          print(outJson)
          print("===============================")
          print(UserClusters.addc.kmax)
          print(UserClusters.addc.count)
          print("total", ct)
        } else {
          print("Could not get json from file, make sure that file contains valid json.")
        }
      } catch let error {
        print(error.localizedDescription)
      }
    } else {
      print("Invalid filename/path.")
    }
  }
  
  func testGlobalHistogramDensity() {
    // not working...
    let UserClusters = Tars(realm: realm)
    let testBundle = Bundle(for: type(of: self))
    
    if let path = testBundle.path(forResource: "points", ofType: "json") {
      do {
        let data = try Data(contentsOf: URL(fileURLWithPath: path), options: .alwaysMapped)
        let result = JSON(data: data)
        if result != JSON.null {
          for i in 0..<min(result.count, 2000) { 
            let row = result[i]
            let x: Double = row["location"]["coordinates"][0].double!
            let y: Double = row["location"]["coordinates"][1].double!
            let motionType: Int = row["motion_type"].int!
            let epoch: Int = Int(row["id"][1]["epoch_time"].double!)
            let date = Date(timeIntervalSince1970: TimeInterval(epoch))
            _ = UserClusters.update(x: x, y: y, datetime: date, motionType: motionType)
          }
          
          let x = 258565.0 // Tuesday 23:49:25
          if let mostLikelyLocation = UserClusters.mostDenseWeekly(x) { //tuned for 2000 point input
            XCTAssert(abs(mostLikelyLocation.x - 0.0) < 0.01)
            XCTAssert(abs(mostLikelyLocation.y - 0.0) < 0.01)
          } else {
            print("fail")
            XCTAssert(false == true)
          }
        } else {
          print("Could not get json from file, make sure that file contains valid json.")
        }
      } catch let error {
        print(error.localizedDescription)
      }
    } else {
      print("Invalid filename/path.")
    }
  }
  
  
  func testCreatePrediction() {
    let UserClusters = Tars(realm: realm)
    let testBundle = Bundle(for: type(of: self))
    if let path = testBundle.path(forResource: "points", ofType: "json") {
      do {
        let data = try Data(contentsOf: URL(fileURLWithPath: path), options: .alwaysMapped)
        let result = JSON(data: data)
        if result != JSON.null {
          for i in 0..<min(result.count, 800) {
            let row = result[i]
            let x: Double = row["location"]["coordinates"][0].double!
            let y: Double = row["location"]["coordinates"][1].double!
            let motionType: Int = row["motion_type"].int!
            let epoch: Int = Int(row["id"][1]["epoch_time"].double!)
            let date = Date(timeIntervalSince1970: TimeInterval(epoch))
            _ = UserClusters.update(x: x, y: y, datetime: date, motionType: motionType)
          }
          print(UserClusters.createPrediction(20000))
        } else {
          print("Could not get json from file, make sure that file contains valid json.")
        }
      } catch let error {
        print(error.localizedDescription)
      }
    } else {
      print("Invalid filename/path.")
    }
  }
  
  func testPlacesAPI() {
    let UserClusters = Tars(realm: realm)
    let testBundle = Bundle(for: type(of: self))
    
    if let path = testBundle.path(forResource: "points0", ofType: "json") {
      do {
        let data = try Data(contentsOf: URL(fileURLWithPath: path), options: .alwaysMapped)
        let result = JSON(data: data)
        if result != JSON.null {
          var ct = 0
          for i in 0..<min(result.count, 18000) {
            let row = result[i]
            let x: Double = row["location"]["coordinates"][0].double!
            let y: Double = row["location"]["coordinates"][1].double!
            let motionType: Int = row["motion_type"].int!
            let epoch: Int = Int(row["id"][1]["epoch_time"].double!)
            let date = Date(timeIntervalSince1970: TimeInterval(epoch))
            _ = UserClusters.update(x: x, y: y, datetime: date, motionType: motionType)
            ct += 1
          }
          print("calculating results", ct)
          print(Date())
          let results = UserClusters.segments(duration: "week")
          
          for r in results {
            if case .place(let segment) = r {
              print(
                segment.id,
                segment.startDate,
                segment.endDate
              )
            }
          }
          
          print(Date())
          
        } else {
          print("Could not get json from file, make sure that file contains valid json.")
        }
      } catch let error {
        print(error.localizedDescription)
      }
    } else {
      print("Invalid filename/path.")
    }
  }
}

