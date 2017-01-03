//
//  AddCTests.swift
//  tars
//
//  Created by Andrew Hill on 11/22/16.
//  AddC adapted from https://github.com/carsonfarmer/addc
//  FastPair adapted from https://github.com/carsonfarmer/fastpair
//  Licensed under the MIT Licence (http://opensource.org/licenses/MIT).
//

import XCTest
import RealmSwift

@testable import tars

class AddCTests: XCTestCase {
  var realm: Realm!
  var now: Date = Date()
  
  override func setUp() {
    super.setUp()
    // gives each test it's own Realm, keeps from write conflicts etc.
    // https://realm.io/docs/swift/latest/#configuring-the-default-realm
    Realm.Configuration.defaultConfiguration.inMemoryIdentifier = self.name
    self.realm = try! Realm()
    try! self.realm.write {
      self.realm.deleteAll()
    }
    self.now = Date()
  }
  
  func testInit() {
    let ac = AddC(realm: realm)
    XCTAssert(ac.count < 1)
  }
  
  func testAdd() {
    let kmax = 10
    let ps = FakeRandomPointArray()
    let ac = AddC(realm: realm, kmax: kmax)
    for p in ps {
      _ = ac.add(pt: p, datetime: self.now)
    }
    
    XCTAssert(ac.count == kmax)
  }
  
  func testBatch() {
    let kmax = 10
    let ps = FakeRandomPointArray()
    let clusters = ps.map{ c in Cluster(x: c.0, y: c.1, datetime: self.now) }
    let ac = AddC(realm: realm, kmax: kmax)
    
    XCTAssert(ac.count == 0)
    _ = ac.batch(points: clusters)
    XCTAssert(ac.count == kmax)
  }
  
  func testCompareBatchAdd() {
    let kmax = 10
    let pcount = 100
    let ps = FakeRandomPointArray(n:pcount)
    let ac1 = AddC(realm: realm, kmax: kmax)
    for p in ps {
      _ = ac1.add(pt: p, datetime: self.now)
    }
    var sumCount = 0
    for ab in ac1.clusters {
      sumCount += ab.count
    }
    print(pcount, sumCount)
    XCTAssert(sumCount == pcount)
  }
  
  func testCallAndClusters(){
    let kmax = 10
    let ps = FakeRandomPointArray()
    let clusters = ps.map{ c in Cluster(x: c.0, y: c.1, datetime: self.now) }
    let ac = AddC(realm: realm, kmax: kmax)
    XCTAssert(ac.count == ac.clusters.count)
    XCTAssert(ac.clusters.count == 0)
    _ = ac.batch(points: clusters)
    XCTAssert(ac.clusters.count == kmax)
  }
  
  func testCluster() {
    let means: Array<(Double, Double)> = [(0.6, -0.5), (-0.3, 0.8), (0.2, 0.4)]
    let sd: Double = 0.03
    let ps = FakeClusterPointArray(n: 200, means: means, sd: sd)
    
    let clusters = ps.map{ c in Cluster(x: c.0, y: c.1, datetime: self.now) }
    let kmax=6
    let ac = AddC(realm: realm, kmax: kmax)
    
    _ = ac.batch(points: clusters)
    let result = ac.trim(p: 0.2)
    // not coming out true all the time... need to dig deeper.
    // might be my random Gaussian method doesn't match python's close enough
    print(result.count, means.count)
    XCTAssert(result.count == means.count)
  }
  
  func testRepeatingPoint() {
    let kmax=4
    let ac = AddC(realm: realm, kmax: kmax)
    for _ in 0...100 {
      _ = ac.add(x: 0.3, y: 0.8001, datetime: self.now)
    }
    XCTAssert(ac.trim(p: 0.2).count == 1)
    _ = ac.add(x: 0.31, y: 7, datetime: self.now)
    _ = ac.add(x: 0.41, y: 7, datetime: self.now)
    _ = ac.add(x: 0.51, y: 7, datetime: self.now)
    _ = ac.add(x: 0.61, y: 7, datetime: self.now)
    XCTAssert(ac.clusters.count == 4)
  }
  
  func testRestartAddC() {
    let kmax = 6
    let ps = FakeRandomPointArray()
    let clusters = ps.map{ c in Cluster(x: c.0, y: c.1, datetime: self.now) }
    let ac1 = AddC(realm: realm, kmax: kmax)
    _ = ac1.batch(points: clusters)

    let ac2 = AddC(realm: realm, kmax: kmax)
    
    let id1 = ac1.clusters.map{ s in s.id }
    for id2 in ac2.clusters.map({ s in s.id }) {
      XCTAssert(id1.contains(id2))
    }
  }
  
  func testRestartUpdateKmax() {
    let kmax = 6
    let ps = FakeRandomPointArray()
    let clusters = ps.map{ c in Cluster(x: c.0, y: c.1, datetime: self.now) }
    let ac1 = AddC(realm: realm, kmax: kmax)
    _ = ac1.batch(points: clusters)
    
    let kmax2 = 8
    let ac2 = AddC(realm: realm, kmax: kmax2)
    
    let id1 = ac1.clusters.map{ s in s.id }
    for id2 in ac2.clusters.map({ s in s.id }) {
      XCTAssert(id1.contains(id2))
    }
    
    let ps2 = FakeRandomPointArray(n: 10)
    let clusters2 = ps2.map{ c in Cluster(x: c.0, y: c.1, datetime: self.now) }
    _ = ac2.batch(points: clusters2)
    XCTAssert(ac2.clusters.count == kmax2)
  }
  
  func testAddClusterWithCount() {
    let kmax = 10
    let ps = FakeRandomPointArray(n: 100)
    let ac = AddC(realm: realm, kmax: kmax)
    for p in ps {
      _ = ac.add(pt: p, datetime: self.now)
    }
    XCTAssert(ac.count == kmax)
    let cluster = Cluster(x: 0.5, y: 0.5, datetime: self.now)
    cluster.count = 9
    _ = ac.add(pt: cluster)
    XCTAssert(ac.count == kmax)
  }
  
  // BEING PERFORMANCE MEASUREMENTS 
  
  func testLoadQuickly() {
    measure {
      _ = AddC(realm: self.realm, kmax: 100)
    }
  }
  
  func testAddCSpeed() {
    let means: Array<(Double, Double)> = [(0.6, 0.5), (0.3, 0.8), (0.2, 0.4)]
    let sd: Double = 0.03
    var ps = FakeClusterPointArray(n: 400, means: means, sd: sd)
    let ac = AddC(realm: realm, kmax: 20)
    measure {
      _ = ac.add(pt: ps.removeLast(), datetime: self.now)
    }
  }
  
  func testClusterQuickly() {
    let kmax = 4
    let ps = FakeRandomPointArray(n: 10)
    let ac = AddC(realm: self.realm, kmax: kmax)
    measure {
      let clusters = ps.map{ c in Cluster(x: c.0, y: c.1, datetime: self.now) }
      _ = ac.batch(points: clusters)
    }
  }
  
  func testClusterBigQuickly() {
    let kmax = 14
    let ps = FakeRandomPointArray(n: 250)
    let ac = AddC(realm: realm, kmax: kmax)
    measure {
      let clusters = ps.map{ c in Cluster(x: c.0, y: c.1, datetime: self.now) }
      _ = ac.batch(points: clusters)
    }
  }
  
  func testClusterTrimQuickly() {
    let kmax = 10
    let ps = FakeRandomPointArray()
    let clusters = ps.map{ c in Cluster(x: c.0, y: c.1, datetime: self.now) }
    let ac = AddC(realm: realm, kmax: kmax)
    _ = ac.batch(points: clusters)
    measure {
      _ = ac.trim(p: 0.2)
    }
  }
  
//  func testClusterLocationModels() {
//    let kmax = 10
//    let ps = FakeRandomPointArray(n: 1000)
//    let ac = AddC(realm: realm, kmax: kmax)
//    
//    let calendar = Calendar.current
//    
//    var ct = 0
//    let start = calendar.date(byAdding: .day, value: ct * -30, to: self.now)!
//    for p in ps {
//      _ = ac.add(pt: p, datetime: calendar.date(byAdding: .minute, value: ct * 30, to: start)!)
//      ct += 1
//    }
//    for cluster in ac.clusters {
//      let score = cluster.homeScore()
//      if cluster.count > 0 {
//        XCTAssert(score > 0)
//      }
//    }
//  }
}
