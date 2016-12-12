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
  var realm: Realm!
  override func setUp() {
    super.setUp()
    // gives each test it's own Realm, keeps from write conflicts etc.
    // https://realm.io/docs/swift/latest/#configuring-the-default-realm
    Realm.Configuration.defaultConfiguration.inMemoryIdentifier = self.name
    self.realm = try! Realm()
    try! self.realm.write {
      self.realm.deleteAll()
    }
  }
  
  func testCreateChain() {
    let UserClusters = ClusterChain(realm: realm)
    UserClusters.setRealmForUser(userId: "TestUser")
    XCTAssert(UserClusters.StreamingClusters.clusters.count == 0)
    UserClusters.clearAll()
  }
  
  
  func testClusterSpeed() {
    let UserClusters = ClusterChain(realm: realm)
    UserClusters.setRealmForUser(userId: "TestUser")
    let rand = RAND()
    measure {
      _ = UserClusters.update(x: rand.double(), y: rand.double(), datetime: rand.increment_date(), motionType: 1)
    }
  }
  
  func testAddRecords() {
    let calendar = Calendar.current
    let UserClusters = ClusterChain(realm: realm)
    UserClusters.setRealmForUser(userId: "TestUser")
    let now = Date()
    var x = 0.0
    var y = 0.0
    _ = UserClusters.update(x: x, y: y, datetime: now, motionType: 1)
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
      _ = UserClusters.update(x: x, y: y, datetime: next, motionType: 1)
    }
    
    XCTAssert(UserClusters.StreamingClusters.clusters.count == 59)
    XCTAssert(UserClusters.StreamingClusters.kmax == 59)
    
    UserClusters.clearAll()
  }
  
  func testReloadClusters() {
    let calendar = Calendar.current
    
    let UserClusters = ClusterChain(realm: realm)
    UserClusters.setRealmForUser(userId: "TestUser")
    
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
    
    XCTAssert(UserClusters.StreamingClusters.clusters.count == 17)
    
    let UserClusters2 = ClusterChain(realm: realm)
    UserClusters2.setRealmForUser(userId: "TestUser")
    
    XCTAssert(UserClusters.StreamingClusters.clusters.count == UserClusters2.StreamingClusters.clusters.count)
    
    UserClusters.clearAll()
    UserClusters2.clearAll()
  }
}

