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
import ObjectMapper
import RealmSwift

@testable import tars


class AddCTests: XCTestCase {
  override func setUp() {
    super.setUp()
    // Put setup code here. This method is called before the invocation of each test method in the class.
  }
  
  override func tearDown() {
    // Put teardown code here. This method is called after the invocation of each test method in the class.
    super.tearDown()
  }
  
  func testInit() {
    let ac = AddC()
    XCTAssert(ac.count < 1)
  }
  
  func testAdd() {
    let kmax = 10
    let ps = FakeRandomPointArray()
    let ac = AddC(kmax: kmax)
    for p in ps {
      ac.add(pt: p)
    }
    
    XCTAssert(ac.count == kmax)
  }
  
  func testBatch() {
    let kmax = 10
    let ps = FakeRandomPointArray()
    let ac = AddC(kmax: kmax)
    
    XCTAssert(ac.count == 0)
    ac.batch(points: ps)
    XCTAssert(ac.count == kmax)
  }
  
  func testCompareBatchAdd() {
    let kmax = 10
    let pcount = 100
    let ps = FakeRandomPointArray(n:pcount)
    let ac1 = AddC(kmax: kmax)
    let ac2 = AddC(kmax: kmax)
    for p in ps {
      ac1.add(pt: p)
    }
    ac2.batch(points: ps)
    var sumCount = 0
    for ab in zip(ac1.clusters, ac2.clusters) {
      if(ab.0.x > 0) {
        XCTAssert(abs(ab.0.x - ab.1.x) < 1e-8)
        XCTAssert(ab.0.count == ab.1.count)
      }
      sumCount += ab.0.count
    }
    XCTAssert(sumCount == pcount - 1)
  }
  
  func testCallAndClusters(){
    let kmax = 10
    let ps = FakeRandomPointArray()
    let ac = AddC(kmax: kmax)
    XCTAssert(ac.count == ac.clusters.count)
    XCTAssert(ac.clusters.count == 0)
    ac.batch(points: ps)
    XCTAssert(ac.clusters.count == kmax)
  }
  
  func testCluster() {
    let means: Array<(Double, Double)> = [(0.6, 0.5), (0.3, 0.8), (0.2, 0.4)]
    let sd: Double = 0.03
    let ps = FakeClusterPointArray(n: 400, means: means, sd: sd)
    
    let kmax=6
    let ac = AddC(kmax: kmax)
    ac.batch(points: ps)
    let clusters = ac.trim(p: 0.8)
    // not coming out true all the time... need to dig deeper. 
    // might be my random Gaussian method doesn't match python's close enough
    XCTAssert(clusters.count == means.count)
    
  }
  
  func testPointCluster() {
    let means: Array<(Double, Double)> = [(0.6, 0.5), (0.3, 0.8), (0.2, 0.4)]
    let sd: Double = 0.02
    let ps = FakeClusterPointArray(n: 400, means: means, sd: sd)
    
    let kmax=6
    let ac = AddC(kmax: kmax)
    ac.batch(points: ps)
    ac.add(pt: ps[0])
    let clusters = ac.trim(p: 0.2)
    XCTAssert(abs(clusters.count - means.count) < 2)
  }
  
  func testRepeatingPoint() {
    let kmax=4
    let ac = AddC(kmax: kmax)
    for _ in 0...100 {
      ac.add(x: 0.3, y: 0.8001)
    }
    XCTAssert(ac.trim(p: 0.2).count == 1)
    ac.add(x: 0.31, y: 7)
    ac.add(x: 0.41, y: 7)
    ac.add(x: 0.51, y: 7)
    ac.add(x: 0.61, y: 7)
    XCTAssert(ac.clusters.count == 4)
  }
  
  func testLoadQuickly() {
    measure {
      _ = AddC(kmax: 100)
    }
  }
  
  func testClusterQuickly() {
    let kmax = 4
    let ps = FakeRandomPointArray(n: 10)
    measure {
      let ac = AddC(kmax: kmax)
      ac.batch(points: ps)
    }
  }
  
  func testClusterBigQuickly() {
    let kmax = 14
    let ps = FakeRandomPointArray(n: 100)
    measure {
      let ac = AddC(kmax: kmax)
      ac.batch(points: ps)
    }
  }
  
  func testClusterRealBigQuickly() {
    let kmax = 14
    let ps = FakeRandomPointArray(n: 1000)
    measure {
      let ac = AddC(kmax: kmax)
      ac.batch(points: ps)
    }
  }
  
  func testClusterTrimQuickly() {
    let kmax = 10
    let ps = FakeRandomPointArray()
    let ac = AddC(kmax: kmax)
    ac.batch(points: ps)
    measure {
      _ = ac.trim(p: 0.2)
    }
  }
  
  
//  func testClusterJsonInOut() {
//    let kmax = 10
//    let ps = FakeRandomPointArray()
//    let ac = AddC(kmax: kmax)
//    ac.batch(points: ps)
//    
//    let c1 = ac.clusters[0]
//    let cj = c1.toJSON()
//    let c2 = Mapper<Cluster>().map(JSON: cj)
//    XCTAssert(c1.count == c2?.count)
//  }
  
  func testRestartAddC() {
    let kmax = 6
    let ps = FakeRandomPointArray()
    let ac1 = AddC(kmax: kmax)
    ac1.batch(points: ps)
    
    var clusters = [Cluster]()
    for c in ac1.clusters {
      clusters.insert(c, at: 0)
    }
    
    let ac2 = AddC(kmax: kmax)
    ac2.reload(cts: clusters)
    
    XCTAssert(ac1.npoints == ac2.npoints)
    let id1 = ac1.clusters.map{ s in s.id }
    for id2 in ac2.clusters.map({ s in s.id }) {
      XCTAssert(id1.contains(id2))
    }
  }
  
  func testRestartUpdateKmax() {
    let kmax = 6
    let ps = FakeRandomPointArray()
    let ac1 = AddC(kmax: kmax)
    ac1.batch(points: ps)
    
    var clusters = [Cluster]()
    for c in ac1.clusters {
      clusters.insert(c, at: 0)
    }
    let kmax2 = 8
    let ac2 = AddC(kmax: kmax2)
    ac2.reload(cts: clusters)
    XCTAssert(ac1.npoints == ac2.npoints)
    
    let id1 = ac1.clusters.map{ s in s.id }
    for id2 in ac2.clusters.map({ s in s.id }) {
      XCTAssert(id1.contains(id2))
    }
    
    let ps2 = FakeRandomPointArray(n: 10)
    ac2.batch(points: ps2)
    XCTAssert(ac2.npoints == ac1.npoints + 10)
    XCTAssert(ac2.clusters.count == kmax2)
  }
  
  func testAddClusterWithCount() {
    let kmax = 10
    let ps = FakeRandomPointArray(n: 100)
    let ac = AddC(kmax: kmax)
    for p in ps {
      ac.add(pt: p)
    }
    XCTAssert(ac.count == kmax)
    XCTAssert(ac.npoints == 100)
    let cluster = Cluster(x: 0.5, y: 0.5)
    cluster.count = 9
    ac.add(pt: cluster)
    XCTAssert(ac.count == kmax)
    XCTAssert(ac.npoints == 110)
  }
}
