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
    let ps = CentroidSet() as Array<Centroid>
    let ac = AddC(kmax: kmax)
    for p in ps {
      ac.add(pt: p)
    }
    
    XCTAssert(ac.count == kmax)
  }
  
  func testBatch() {
    let kmax = 10
    let ps = CentroidSet() as Array<Centroid>
    let ac = AddC(kmax: kmax)
    
    XCTAssert(ac.count == 0)
    ac.batch(points: ps)
    XCTAssert(ac.count == kmax)
  }
  
  func testCompareBatchAdd() {
    let kmax = 10
    let pcount = 100
    let ps = CentroidSet(n:pcount) as Array<Centroid>
    let ac1 = AddC(kmax: kmax)
    let ac2 = AddC(kmax: kmax)
    for p in ps {
      ac1.add(pt: p)
    }
    ac2.batch(points: ps)
    var sumCount = 0
    print(ac1.centroids.count)
    for ab in zip(ac1.centroids, ac2.centroids) {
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
    let ps = CentroidSet(n: 2) as Array<Centroid>
    let k = Kernel()
    print(k.gaussian(pt1: ps[0], pt2: ps[1]))
  }
  
  func testCallAndCentroids(){
    let kmax = 10
    let ps = CentroidSet() as Array<Centroid>
    let ac = AddC(kmax: kmax)
    XCTAssert(ac.count == ac.centroids.count)
    XCTAssert(ac.centroids.count == 0)
    ac.batch(points: ps)
    XCTAssert(ac.centroids.count == kmax)
  }
  
  func testCluster() {
    let means: Array<(Float, Float)> = [(0.6, 0.5), (0.3, 0.8), (0.2, 0.4)]
    let sd: Float = 0.03
    let ps = ClusterSet(n: 400, means: means, sd: sd)  as Array<Centroid>
    
    let kmax=6
    let ac = AddC(kmax: kmax)
    ac.batch(points: ps)
    let centroids = ac.trim(p: 0.8)
    // not coming out true all the time... need to dig deeper. 
    // might be my random Gaussian method doesn't match python's close enough
    print(centroids.count , means.count)
    XCTAssert(centroids.count == means.count)
    
  }
  
  func testPointCluster() {
    let means: Array<(Float, Float)> = [(0.6, 0.5), (0.3, 0.8), (0.2, 0.4)]
    let sd: Float = 0.02
    let ps = PointClusterSet(n: 400, means: means, sd: sd)  as Array<(Double, Double)>
    
    let kmax=6
    let ac = AddC(kmax: kmax)
    ac.batch(points: ps)
    ac.add(pt: ps[0])
    let centroids = ac.trim(p: 0.2)
    XCTAssert(abs(centroids.count - means.count) < 2)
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
    XCTAssert(ac.centroids.count == 4)
  }
  
  func testLoadQuickly() {
    measure {
      _ = AddC(kmax: 100)
    }
  }
  
  func testClusterQuickly() {
    let kmax = 4
    let ps = CentroidSet(n: 10) as Array<Centroid>
    measure {
      let ac = AddC(kmax: kmax)
      ac.batch(points: ps)
    }
  }
  
  func testClusterBigQuickly() {
    let kmax = 14
    let ps = CentroidSet(n: 100) as Array<Centroid>
    measure {
      let ac = AddC(kmax: kmax)
      ac.batch(points: ps)
    }
  }
  
  func testClusterRealBigQuickly() {
    let kmax = 14
    let ps = CentroidSet(n: 1000) as Array<Centroid>
    measure {
      let ac = AddC(kmax: kmax)
      ac.batch(points: ps)
    }
  }
  
//  func testClusterStupidQuickly() {
//    let kmax = 14
//    let ps = CentroidSet(n: 10000) as Array<Centroid>
//    measure {
//      let ac = AddC(kmax: kmax)
//      ac.batch(points: ps)
//    }
//  }
  
  func testClusterTrimQuickly() {
    let kmax = 10
    let ps = CentroidSet() as Array<Centroid>
    let ac = AddC(kmax: kmax)
    ac.batch(points: ps)
    measure {
      _ = ac.trim(p: 0.2)
    }
  }
}
