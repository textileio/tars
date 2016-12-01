//
//  tarsTests.swift
//  tarsTests
//
//  Created by Andrew Hill on 11/22/16.
//  Copyright © 2016 Andrew Hill. All rights reserved.
//

import XCTest
@testable import tars


class FastPairTests: XCTestCase {
  
  override func setUp() {
    super.setUp()
    // Put setup code here. This method is called before the invocation of each test method in the class.
  }
  
  override func tearDown() {
    // Put teardown code here. This method is called after the invocation of each test method in the class.
    super.tearDown()
  }
  
  func testPointSet() {
    let points = FakeRandomPointArray(n: 10)
    print(points.count)
    XCTAssert(points.count == 10)
  }
  
  func testDistance() {
    let point1 = Cluster(x: Double(10.0), y: Double(10.0))
    let point2 = Cluster(x: Double(11.0), y: Double(11.0))
    let distance = Euclidean(p1: point1, p2: point2)
    print(String(format: "%.8f", distance))
    XCTAssert(String(format: "%.8f", distance) == "1.41421356")
  }
  
  func testInit() {
    let fp = FastPair()
    XCTAssert(fp.min_points == 10)
    XCTAssert(fp.initialized == false)
    XCTAssert(fp.points.count == fp.count)
    XCTAssert(fp.neighbors.count == 0)
  }
  
  func testBuild() {
    let ps = FakeRandomPointArray()
    let fp = FastPair()
    fp.build(pts: ps)
    XCTAssert(fp.count == ps.count)
    XCTAssert(fp.neighbors.count == ps.count)
    XCTAssert(fp.initialized == true)
  }
  
  func testAdd() {
    let fp = FastPair(min_points: 3)
    let point1 = Cluster(x: Double(10.0), y: Double(10.0))
    let point2 = Cluster(x: Double(11.0), y: Double(11.0))

    fp.add(rhs: point1)
    XCTAssert(fp.count == 1)

    fp.add(rhs: point2)
    XCTAssert(fp.count == 2)
  }
  
  func testSubtract() {
    let fp = FastPair(min_points: 3)
    let ps = FakeRandomPointArray()
    fp.build(pts: ps)
    
    fp.subtract(rhs: fp.points[0])
    
    print(fp.points.count)
    print(ps.count)
    XCTAssert(fp.points.count == ps.count - 1)
  }
  
  func testClosestPair() {
    let fp = FastPair(min_points: 3)
    fp.add(rhs: Cluster(x: Double(0.0), y: Double(0.0)))
    fp.add(rhs: Cluster(x: Double(0.9), y: Double(0.8)))
    fp.add(rhs: Cluster(x: Double(0.5), y: Double(0.5)))
    fp.add(rhs: Cluster(x: Double(0.45), y: Double(0.5)))
    fp.add(rhs: Cluster(x: Double(0.1), y: Double(0.9)))
    fp.add(rhs: Cluster(x: Double(0.9), y: Double(0.1)))
    let cp = fp.closest_pair()
    let bf = fp.closest_pair_brute_force()
    XCTAssert(bf[0] == cp[1])
    XCTAssert(bf[1] == cp[0])
    XCTAssert(bf[1].x == 0.45)
    XCTAssert(bf[0].x == 0.5)
  }
  
  func testCallAndClosestPair() {
    let ps = FakeRandomPointArray()
    let fp = FastPair()
    fp.build(pts: ps)
    let cp = fp.closest_pair()
    let bf = fp.closest_pair_brute_force()
    XCTAssert(bf[0] == cp[0])
    XCTAssert(bf[1] == cp[1])
  }
  
  func testAllClosestPair() {
    let ps = FakeRandomPointArray()
    let fp = FastPair()
    fp.build(pts: ps)
    let cp = fp.closest_pair()
    let bf = fp.closest_pair_brute_force()
    XCTAssert(bf[0] == cp[0])
    XCTAssert(bf[1] == cp[1])
  }
  
  func testFindNeighborAndSdist() {
    let ps = FakeRandomPointArray()
    let fp = FastPair()
    fp.build(pts: ps)
    let set = FakeRandomPointArray()
    let rando = Cluster(x: set[0].0, y: set[0].1)
    let neigh = fp.find_neighbor(p: rando)  // Abusing find_neighbor!
    let dist = Euclidean(p1: rando, p2: neigh.neigh)
    XCTAssert(abs(dist - neigh.dist) < 1e-8)
    XCTAssert(fp.count == ps.count)  // Make sure we didn't add a point...
    
    let sd = fp.sdist(p: rando).sorted { ($0.0 ) < ($1.0 ) }
    XCTAssert(sd[0].1 == neigh.neigh)
  }
  
//  func test_cluster() {
//    var ps = FakeRandomPointArray()
//    let fp = FastPair()
//    fp.build(pts: ps)
//    
//    for _ in 0...fp.count-2 {
//      let ab = fp.closest_pair()
//      let abDist = Euclidean(p1: ab[0], p2: ab[1])
//      
//      let c = interact(u: ab[0], v: ab[1])
//      fp.subtract(rhs: ab[1])
//      fp.subtract(rhs: ab[0])
//      fp.add(rhs: c)
//      
//      let ef = fp.combinations(array: fp.points, k: 2).sorted { (Euclidean(p1: $0[0], p2: $0[1]) ) < ( Euclidean(p1: $1[0], p2: $1[1]) ) }[0]
//      let efDist = Euclidean(p1: ef[0], p2: ef[1])
//      
//      XCTAssert(abs(abDist - efDist) < 1e-8)
//      
//      XCTAssert( (ab[0].x == ef[0].x || ab[1].x == ef[0].x) && (ab[0].x == ef[1].x || ab[1].x == ef[1].x) )
//    }
//  }
  
  func test_update_point() {
    // Still failing sometimes...
    let ps = FakeRandomPointArray()
    let fp = FastPair()
    fp.build(pts: ps)
    
    let old = fp.points[1]
//    let new = PointSet(n:1)[0]
    let set = FakeRandomPointArray()
    let new = Cluster(x: set[0].0, y: set[0].1)
    
    fp.update_point(old: old, new: new)
    
    var oldInFp = false
    for (_, objectToCompare) in fp.points.enumerated() {
      if old == objectToCompare {
        oldInFp = true
      }
    }
    XCTAssert(!oldInFp)
    
    var newInFp = false
    for (_, objectToCompare) in fp.points.enumerated() {
      if new == objectToCompare {
        newInFp = true
      }
    }
    XCTAssert(newInFp)
    XCTAssert(fp.count == ps.count)
    
    let sd = fp.sdist(p: new).sorted { ($0.0 ) < ($1.0 ) }
    if let neigh = fp.neighbors[new.id] {
      XCTAssert(sd[0].1 == neigh.neigh)
    } else {
      XCTAssert(false)
    }
  }
  func test_merge_closest() {
    // This needs to be 'fleshed' out more... lots of things to test here
    let ps = FakeRandomPointArray()
    let fp = FastPair()
    fp.build(pts: ps)
    
    var n = ps.count
    while n >= 2 {
      let ab = fp.closest_pair()
      let new = interact(u: ab[0], v: ab[1])
      fp.subtract(rhs: ab[1])
      fp.update_point(old: ab[0], new: new)
      n = n - 1
    }
    XCTAssert(fp.count == 1)
    XCTAssert(fp.count == n)
  }
  
}

