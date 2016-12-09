//
//  Created by Andrew Hill on 11/22/16.
//  Copyright © 2016 Andrew Hill. All rights reserved.
//

import XCTest
import RealmSwift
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

class ClusterChainTests: XCTestCase {
  
  func testCreateChain() {
    let UserClusters = ClusterChain()
    UserClusters.setRealmForUser(userId: "TestUser")
    XCTAssert(UserClusters.StreamingClusters.clusters.count == 0)
    UserClusters.clearAll()
  }
  
  
  func testClusterSpeed() {
    let UserClusters = ClusterChain()
    UserClusters.setRealmForUser(userId: "TestUser")
    let rand = RAND()
    measure {
      _ = UserClusters.update(x: rand.double(), y: rand.double(), datetime: rand.increment_date(), motionType: 1)
    }
  }
  
  func testAddRecords() {
    let calendar = Calendar.current
    let UserClusters = ClusterChain()
    UserClusters.setRealmForUser(userId: "TestUser")
    let now = Date()
    var x = 0.0
    var y = 0.0
    var closest = UserClusters.update(x: x, y: y, datetime: now, motionType: 1)
    
    var points = 1
    for i in 0...(24*25-1) {
      points += 1
      let next = calendar.date(byAdding: .minute, value: 20 * i, to: now)!
      if (i < 300 || i > 500) {
        x += 0.01
        y -= 0.01
      } else {
        x += 0.00001*Double(Float(arc4random()) / Float(UINT32_MAX)) - 0.00001
        y -= 0.00001*Double(Float(arc4random()) / Float(UINT32_MAX)) - 0.00001
      }
      closest = UserClusters.update(x: x, y: y, datetime: next, motionType: 1)
//      print(closest)
    }
    print(UserClusters.StreamingClusters.kmax)
    
    print(UserClusters.StreamingClusters.npoints)
    print(UserClusters.StreamingClusters.clusters.count)
    print(UserClusters.StreamingClusters.trim(p: 0.5).count)
    XCTAssert(UserClusters.StreamingClusters.clusters.count == 30)
    XCTAssert(UserClusters.StreamingClusters.kmax == 30)
    XCTAssert(UserClusters.StreamingClusters.npoints == 600)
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
    
    
    UserClusters.save()
    
    let UserClusters2 = ClusterChain()
    UserClusters2.setRealmForUser(userId: "TestUser")
    UserClusters2.reload()
    
    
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
    }
    XCTAssert(daySyncs == 2)
    XCTAssert(hourSyncs == 25)
    
    UserClusters.clearAll()
  }

}

