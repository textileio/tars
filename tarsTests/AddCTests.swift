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
import CoreGraphics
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
    print(ac1.Clusters.count)
    for ab in zip(ac1.Clusters, ac2.Clusters) {
      if(ab.0.x > 0) {
        XCTAssert(abs(ab.0.x - ab.1.x) < 1e-8)
        XCTAssert(ab.0.count == ab.1.count)
      }
      sumCount += ab.0.count
    }
    print(sumCount, pcount)
    XCTAssert(sumCount == pcount)
  }
  
  func testKernel() {
    //# For now, we're only testing the gaussian kernel
//    let ps = FakeRandomPointArray(n: 2)
    _ = Kernel()
//    print(k.gaussian(pt1: ps[0], pt2: ps[1]))
  }
  
  func testCallAndClusters(){
    let kmax = 10
    let ps = FakeRandomPointArray()
    let ac = AddC(kmax: kmax)
    XCTAssert(ac.count == ac.Clusters.count)
    XCTAssert(ac.Clusters.count == 0)
    ac.batch(points: ps)
    XCTAssert(ac.Clusters.count == kmax)
  }
  
  func testCluster() {
    let means: Array<(Double, Double)> = [(0.6, 0.5), (0.3, 0.8), (0.2, 0.4)]
    let sd: Double = 0.03
    let ps = FakeClusterPointArray(n: 400, means: means, sd: sd)
    
    let kmax=6
    let ac = AddC(kmax: kmax)
    ac.batch(points: ps)
    let Clusters = ac.trim(p: 0.8)
    // not coming out true all the time... need to dig deeper. 
    // might be my random Gaussian method doesn't match python's close enough
    print(Clusters.count , means.count)
    XCTAssert(Clusters.count == means.count)
    
  }
  
  func testPointCluster() {
    let means: Array<(Double, Double)> = [(0.6, 0.5), (0.3, 0.8), (0.2, 0.4)]
    let sd: Double = 0.02
    let ps = FakeClusterPointArray(n: 400, means: means, sd: sd)
    
    let kmax=6
    let ac = AddC(kmax: kmax)
    ac.batch(points: ps)
    ac.add(pt: ps[0])
    let Clusters = ac.trim(p: 0.2)
    XCTAssert(abs(Clusters.count - means.count) < 2)
  }
  
  func testRepeatingPoint() {
    let kmax=4
    let ac = AddC(kmax: kmax)
    for _ in 0...100 {
      ac.add(x: 0.3, y: 0.8001)
    }
    XCTAssert(ac.trim(p: 0.2).count == 0)
    ac.add(x: 0.31, y: 7)
    ac.add(x: 0.41, y: 7)
    ac.add(x: 0.51, y: 7)
    ac.add(x: 0.61, y: 7)
    XCTAssert(ac.Clusters.count == 4)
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
  
//  func testClusterStupidQuickly() {
//    let kmax = 14
//    let ps = ClusterSet(n: 10000) as Array<Cluster>
//    measure {
//      let ac = AddC(kmax: kmax)
//      ac.batch(points: ps)
//    }
//  }
  
  func testClusterTrimQuickly() {
    let kmax = 10
    let ps = FakeRandomPointArray()
    let ac = AddC(kmax: kmax)
    ac.batch(points: ps)
    measure {
      _ = ac.trim(p: 0.2)
    }
  }
}
