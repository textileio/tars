//
//  Created by Andrew Hill on 11/22/16.
//  Copyright © 2016 Andrew Hill. All rights reserved.
//

import XCTest
import RealmSwift
@testable import tars


class ClusterChainTests: XCTestCase {
  
  func testCreateChain() {
    let UserClusters = ClusterChain()
    UserClusters.setRealmForUser(userId: "TestUser")
    XCTAssert(UserClusters.StreamingClusters.clusters.count == 0)
    XCTAssert(UserClusters.RollupHrClusters.clusters.count == 0)
    XCTAssert(UserClusters.RollupDayClusters.clusters.count == 0)
    UserClusters.clearAll()
  }
  
  func testAddRecords() {
    let calendar = Calendar.current
    let UserClusters = ClusterChain()
    UserClusters.setRealmForUser(userId: "TestUser")
    let now = Date()
    var x = 0.0
    var y = 0.0
    var updates = UserClusters.update(x: x, y: y, datetime: now, motionType: 1)
    
    var points = 1
    for i in 0...750 {
      points += 1
      let next = calendar.date(byAdding: .second, value: 120 * i, to: now)!
      if (i < 300 || i > 500) {
        x += 1
        y -= 1
      } else {
        x += 0.0001*Double(Float(arc4random()) / Float(UINT32_MAX)) - 0.005
        y -= 0.0001*Double(Float(arc4random()) / Float(UINT32_MAX)) - 0.005
      }
      updates = UserClusters.update(x: x, y: y, datetime: next, motionType: 1)
    }
    print(UserClusters.StreamingClusters.kmax)
    print(log2(Double(UserClusters.StreamingClusters.npoints)))
    var n = 1.9
    print("n", n)
    print(log(Double(UserClusters.StreamingClusters.npoints))/log(n))
    print(log(10)/log(n))
    print(log(100)/log(n))
    print(log(1000)/log(n))
    print(log(10000)/log(n))
    print(log(100000)/log(n))
    
    
    n = 1.75
    print("n", n)
    print(log(Double(UserClusters.StreamingClusters.npoints))/log(n))
    print(log(10)/log(n))
    print(log(100)/log(n))
    print(log(1000)/log(n))
    print(log(10000)/log(n))
    print(log(100000)/log(n))
    
    n = 1.5
    print("n", n)
    print(log(Double(UserClusters.StreamingClusters.npoints))/log(n))
    print(log(10)/log(n))
    print(log(100)/log(n))
    print(log(1000)/log(n))
    print(log(10000)/log(n))
    print(log(100000)/log(n))
    
    
    n = 1.5
    print("n", n)
    print(log(1000)/log(n))
    print(log(1000)/log(n+1))
    print(log(1000)/log(n+2))
    print(log(1000)/log(n+3))
    
    print(UserClusters.StreamingClusters.npoints)
    print(UserClusters.StreamingClusters.clusters.count)
    print(UserClusters.StreamingClusters.trim(p: 0.5).count)
    XCTAssert(UserClusters.StreamingClusters.clusters.count == 8)
//    XCTAssert(UserClusters.RollupHrClusters.clusters.count == 6)
//    XCTAssert(UserClusters.RollupDayClusters.clusters.count == 3)
    
    UserClusters.clearAll()
  }
  
  func testReloadClusters() {
    let calendar = Calendar.current
    
    let UserClusters = ClusterChain()
    UserClusters.setRealmForUser(userId: "TestUser")
    UserClusters.reload()
    
    let now = Date()
    var x = 0.0
    var y = 0.0
    let _ = UserClusters.update(x: x, y: y, datetime: now, motionType: 1)
    
    var points = 1
    for i in 0...750 {
      points += 1
      let next = calendar.date(byAdding: .second, value: 120 * i, to: now)!
      if (i < 300 || i > 500) {
        x += 1
        y += 1
      } else {
        x += 0.0001*Double(Float(arc4random()) / Float(UINT32_MAX)) - 0.005
        y += 0.0001*Double(Float(arc4random()) / Float(UINT32_MAX)) - 0.005
      }
      let _ = UserClusters.update(x: x, y: y, datetime: next, motionType: 1)
    }
    
    
    XCTAssert(UserClusters.StreamingClusters.clusters.count == 4)
    XCTAssert(UserClusters.RollupHrClusters.clusters.count == 6)
    XCTAssert(UserClusters.RollupDayClusters.clusters.count == 3)
    
    UserClusters.save()
    
    let UserClusters2 = ClusterChain()
    UserClusters2.setRealmForUser(userId: "TestUser")
    UserClusters2.reload()
    
    XCTAssert(UserClusters2.RollupHrClusters.clusters.count == 6)
    XCTAssert(UserClusters2.RollupDayClusters.clusters.count == 3)
    
    UserClusters.clearAll()
    UserClusters2.clearAll()
  }
  
  
  func testUpdateResults() {
    let calendar = Calendar.current
    let UserClusters = ClusterChain()
    UserClusters.setRealmForUser(userId: "TestUser")
    let now = Date()
    var x = 0.0
    var y = 0.0
    
    var points = 1
    var hourSyncs = 0
    var daySyncs = 0
    for i in 0...(25*60+30) {
      points += 1
      let next = calendar.date(byAdding: .minute, value: i, to: now)!
      if (i < 300 || i > 500) {
        x += 1
        y += 1
      } else {
        x += 0.0001*Double(Float(arc4random()) / Float(UINT32_MAX)) - 0.005
        y += 0.0001*Double(Float(arc4random()) / Float(UINT32_MAX)) - 0.005
      }
      let updates = UserClusters.update(x: x, y: y, datetime: next, motionType: 1)
      
      var hour = false
      var day = false
      for update in updates {
        if update.externalId == "3600" {
          hour = true
        } else if update.externalId == "86400" {
          day = true
        }
      }
      if day {
        daySyncs+=1
      }
      if hour {
        hourSyncs+=1
      }
    }
    XCTAssert(daySyncs == 2)
    XCTAssert(hourSyncs == 25)
    
    UserClusters.clearAll()
  }

}

