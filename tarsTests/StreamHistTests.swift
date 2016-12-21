//
//  StreamHistTests.swift
//  tars
//
//  Created by Andrew Hill on 12/15/16.
//  Copyright © 2016 Andrew Hill. All rights reserved.
//

import XCTest
import RealmSwift

@testable import tars

class StreamHistTests: XCTestCase {
  var realm: Realm!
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
  }
  
  func testInit() {
    let sh = StreamHist(maxbins: 64, weighted: false, locationId: "test")
    XCTAssert(sh.bins.count == 0)
  }
  
  func testBinArray() {
    let sh = StreamHist(maxbins: 64, weighted: false, locationId: "test")
//    var bins: Array<Bin> = []
    for _ in 0...5 {
      sh.update(n: drand48(), count: 1)
    }
    XCTAssert(sh.bins.count == 6)
    XCTAssert(sh.bins[4].value > sh.bins[3].value) // all in order
    sh.bins[3].value = (sh.bins[4].value + sh.bins[5].value) / 2.0
    XCTAssert(sh.bins[4].value < sh.bins[3].value) // temporarily out of order
    sh.resort(at: 3)
    XCTAssert(sh.bins[4].value > sh.bins[3].value) // back in order
  }
  
  func testMaxBins() {
    let h1 = StreamHist(maxbins: 10, weighted: false, locationId: "test")
    XCTAssert(h1.bins.count == 0)
    let points = 10000
    let data = make_normal(points)
    h1.update(data) 
    XCTAssert(h1.bins.count == 10)
  }
  
  
  func testUpdateVsInsert() {
    let points = 10000
    let data = make_normal(points)
    let h1 = StreamHist(maxbins: 50, weighted: false, locationId: "test")
    h1.update(data)
    let h2 = StreamHist(maxbins: 50, weighted: false, locationId: "test2")
    for (_, p) in data.enumerated() {
      h2.insert(n: p, count: 1)
      h2.trim()
    }
    h2.trim()
    XCTAssert( h1.report() == h2.report() )
  }
  
  func test_cdf_pdf() {
    let points = 10000
    let h = StreamHist(maxbins: 64, weighted: false, locationId: "test")
    let data = make_normal(points)
    h.update(data)
    XCTAssert(about(h.sum(0), Double(points)/2.0, Double(points)/50.0))
  }
  
  func test_bounds() {
    let points = (0...14).map { Double($0) }
    var h = StreamHist(maxbins: 8, weighted: false, locationId: "test")
    h.update(points)
    var bounds = h.bounds()
    XCTAssert(bounds.0 == 0)
    XCTAssert(bounds.1 == 14)
    h = StreamHist(maxbins: 64, weighted: false, locationId: "test")
    bounds = h.bounds()
    XCTAssert(bounds.0 == nil)
    XCTAssert(bounds.1 == nil)
  }
  
  func testMedianMean() {
    let points = 10000
    let h = StreamHist(maxbins: 64, weighted: false, locationId: "test")
    for p in make_uniform(points) {
      h.update(n: p)
    }
    XCTAssert(about(h.median!, 0.5 , 0.05))
    XCTAssert(about(h.mean!, 0.5, 0.05))
    
    let h2 = StreamHist(maxbins: 64, weighted: false, locationId: "test2")
    for p in make_normal(points) {
      h2.update(n: p)
    }
    XCTAssert(about(h2.median!, 0.0 , 0.05))
    XCTAssert(about(h2.mean!, 0.0, 0.05))
  }

  func testExactMedian() {
    let points = (0..<15).map { Double($0) }
    let h = StreamHist(maxbins: 17, weighted: false, locationId: "test")
    h.update(points)
    XCTAssert(h.median == 7 )
    let points2 = (0..<16).map { Double($0) }
    let h2 = StreamHist(maxbins: 17, weighted: false, locationId: "test2")
    h2.update(points2)
    XCTAssert(h2.median == 7.5)
  }
  
  func testMean() {
    let points = 1001
    let h = StreamHist(maxbins: 64, weighted: false, locationId: "test")
    for p in (0..<points).map({ Double($0) }) {
      h.update(n: p)
    }
    XCTAssert(h.mean == (Double(points)-1)/2.0)
  }
  
  func testVariance() {
    let v = StreamHist(maxbins: 64, weighted: false, locationId: "test")
    v.update(n: 1)
    XCTAssert(v.variance == nil)
    let h = StreamHist(maxbins: 64, weighted: false, locationId: "test2")
    for p in [1, 1, 2, 3, 4, 5, 6, 6] {
      h.update(n: Double(p))
    }
    XCTAssert(h.variance == 3.75)
    let h2 = StreamHist(maxbins: 64, weighted: false, locationId: "test3")
    for p in make_normal(10000) {
      h2.update(n: p)
    }
    XCTAssert(about(h2.variance!, 1, 0.05))
  }
  
  func test_min_max() {
    let h = StreamHist(maxbins: 64, weighted: false, locationId: "test")
    XCTAssert(h._min == DBL_MAX)
    XCTAssert(h._max == DBL_MIN)
    for _ in (0..<1000).map({ Double($0) }) {
      h.update(n: Double(Int(arc4random_uniform(11))))
    }
    XCTAssert(h._min == 0)
    XCTAssert(h._max == 10)
    // haven't implemented hist merge yet...
//    let h1 = StreamHist()
//    let h2 = StreamHist()
//    for p in (0..<4).map { Double($0) } {
//      h1.update(n: p)
//      h2.update(n: p+2)
//    }
//    let merged = h1.merge(h2)
//    XCTAssert merged.min() == 0
//    XCTAssert merged.max() == 5
  }
  
  func testTrim() {
    let points = 1000
    let h = StreamHist(maxbins: 10, weighted: false, locationId: "test")
    for _ in (0..<points).map({ Double($0) }) {
      h.update(n: Double(Int(arc4random_uniform(11)))
      )
    }
    XCTAssert(h.bins.count == 10 && h.total == points)
    let h2 = StreamHist(maxbins:10, weighted: false, locationId: "test2")
    for _ in (0..<points).map({ Double($0) }) {
      h2.insert(n: Double(Int(arc4random_uniform(11))), count: 1)
      h2.trim()
    }
    XCTAssert(h2.bins.count == 10 && h2.total == points)
  }
  
  func testLen() {
    let h = StreamHist(maxbins:5, weighted: false, locationId: "test")
    XCTAssert(h.count == 0)
    h.update((0..<5).map { Double($0) })
    XCTAssert(h.count == h.bins.count)
    XCTAssert(h.bins.count == 5)
    h.update((0..<5).map { Double($0) })
    print(h.count, h.bins.count)
    XCTAssert(h.count == 10)
    XCTAssert(h.bins.count == 5)
  }
  
  func testUpdateTotal() {
    let h = StreamHist(maxbins: 5, weighted: false, locationId: "test")
    h.update((0..<5).map { Double($0) })
    XCTAssert(h.total == h.count)
    XCTAssert(h.count == 5)
    h.update((0..<5).map { Double($0) })
    XCTAssert(h.total == h.count)
    XCTAssert(h.count == 10)
  }
  
  func testComputeBreaks() {
    // incomplete, not sure how to replicate numpy histograms function
    let points = 10000
    let bins = 25
    
    let data = make_normal(points)
    let h1 = StreamHist(maxbins: 64, weighted: false, locationId: "test")
      h1.update(data)
    
    let h3 = h1.compute_breaks(n: bins)
    print(h3)
//    XCTAssert allclose(es2, es3)
//    XCTAssert allclose(h2, h3, rtol=1, atol=points/(bins**2))
  }
  
  func testSum() {
    let points = 10000
    let h = StreamHist(maxbins: 64, weighted: false, locationId: "test")
    let data = make_normal(points)
    h.update(data)
    XCTAssert(about(h.sum(0), Double(points)/2.0, Double(points)/50.0))
  }
  
  func testQuantiles() {
    let points = 10000
    let h = StreamHist(maxbins: 64, weighted: false, locationId: "test")
    for p in make_uniform(points) {
      h.update(n: p)
    }
    XCTAssert(about(h.quantiles(0.5), 0.5, 0.05))
    
    let h2 = StreamHist(maxbins: 64, weighted: false, locationId: "test2")
    for p in make_normal(points) {
      h2.update(n: p)
    }
    let a = h2.quantiles(0.25)
    let b = h2.quantiles(0.5)
    let c = h2.quantiles(0.75)
    
    print(a, b, c)
    XCTAssert(about(a, -0.66, 0.05))
    XCTAssert(about(b, 0.00, 0.05))
    XCTAssert(about(c, 0.66, 0.05))
  }
  
  func testDensity() {
    let h = StreamHist(maxbins: 64, weighted: false, locationId: "test")
    for p in [1.0, 2.0, 2.0, 3.0] {
      h.update(n: p)
    }
    XCTAssert(about(0.0, h.density(0.0), 1e-10))
    XCTAssert(about(0.0, h.density(0.5), 1e-10))
    XCTAssert(about(0.5, h.density(1.0), 1e-10))
    XCTAssert(about(1.5, h.density(1.5), 1e-10))
    XCTAssert(about(2.0, h.density(2.0), 1e-10))
    XCTAssert(about(1.5, h.density(2.5), 1e-10))
    XCTAssert(about(0.5, h.density(3.0), 1e-10))
    XCTAssert(about(0.0, h.density(3.5), 1e-10))
    XCTAssert(about(0.0, h.density(4.0), 1e-10))
  }

  func testWeightedGap() {
    /*
    Histograms using weighted gaps are less eager to merge bins with large
    counts. This test builds weighted and non-weighted histograms using samples
    from a normal distribution. The non-weighted histogram should spend more of
    its bins capturing the tails of the distribution. With that in mind this
    test makes sure the bins bracketing the weighted histogram have larger
    counts than the bins bracketing the non-weighted histogram.
    */
    let points = 10000
    let h1 = StreamHist(maxbins: 32, weighted: true, locationId: "test")
    h1.is_exponential = false
    let h2 = StreamHist(maxbins: 32, weighted: false, locationId: "test2")
    h2.is_exponential = false
    for p in make_normal(points) {
      h1.update(n: p)
      h2.update(n: p)
    }
    let wt = h1.bins
    let nm = h2.bins
    
    XCTAssert(wt[0].count + (wt.last?.count)! >  (nm.last?.count)! + nm[0].count)
  }
  
  func testWeighted() {
    let data = [1, 2, 2, 3, 4]
    let h = StreamHist(maxbins: 3, weighted: true, locationId: "test")
    for p in data {
      h.update(n: Double(p))
    }
    XCTAssert(h.total == data.count)
  }
  
  func testNegativeZero() {
    let h = StreamHist(maxbins: 64, weighted: false, locationId: "test")
    h.update(n: 0.0)
    h.update(n: -0.0)
    XCTAssert(h.bins.count == 1)
  }
  
  func testFreeze() {
    let points = 100000
    let h = StreamHist(maxbins: 64, weighted: false, locationId: "test")
    h.freeze = 500
    for p in make_normal(points) {
      h.update(n: p)
    }
    XCTAssert(about(h.sum(0), Double(points)/2.0, Double(points)/50.0))
    XCTAssert(about(h.median!, 0, 0.05))
    XCTAssert(about(h.mean!, 0, 0.05))
    XCTAssert(about(h.variance!, 1, 0.05))
  }

  func testPointDensityAtZero() {
    let h = StreamHist(maxbins: 64, weighted: false, locationId: "test")
    h.update(n: -1)
    h.update(n: 0)
    h.update(n: 1)
    XCTAssert(h.density(0) == 1)
    let h2 = StreamHist(maxbins: 64, weighted: false, locationId: "test2")
    h2.update(n: 0)
    XCTAssert(h2.density(0) == DBL_MAX)
  }
  
  func testSumEdges() {
    let h = StreamHist(maxbins: 64, weighted: false, locationId: "test")
    h.update(n: 0)
    h.update(n: 10)
    XCTAssert(h.sum(5) == 1)
    XCTAssert(h.sum(0) == 0.5)
    XCTAssert(h.sum(10) == 2)
  }
  
  func testMerge() {
    let m = StreamHist(maxbins: 32, weighted: true, locationId: "test0")
    m.merge(StreamHist(maxbins: 32, weighted: true, locationId: "test1"))
    XCTAssert(m.bins.count == 0)
    let h = StreamHist(maxbins: 32, weighted: true, locationId: "test2")
    h.merge(StreamHist(maxbins: 32, weighted: true, locationId: "test3"))
    h.update(n: 1)
    XCTAssert(h.bins.count == 1)
    let g = StreamHist(maxbins: 32, weighted: true, locationId: "test4")
    g.update(n: 1)
    g.merge(StreamHist(maxbins: 32, weighted: true, locationId: "test5"))
    XCTAssert(g.bins.count == 1)
    
    let points = 1000
    let count = 10
    var hists: Array<StreamHist> = []
    for _ in 0..<count {
      let h = StreamHist(maxbins: 32, weighted: true, locationId: "test6")
      for p in make_normal(points) {
        h.update(n: p)
      }
      hists.append(h)
    }
    let s = StreamHist(maxbins: 32, weighted: true, locationId: "test7")
    let merged = hists.reduce(s, { (result, latest) ->
      StreamHist in
      result.merge(latest)
      return result
    })
    XCTAssert(about(merged.sum(0), Double(points*count)/2.0, Double(points*count)/50.0))
  }

  func testMergeDeux() {
    let points = 10000
    let all = StreamHist(maxbins: 32, weighted: true, locationId: "test1")
    let evens = StreamHist(maxbins: 32, weighted: false, locationId: "test2")
    let odds = StreamHist(maxbins: 32, weighted: false, locationId: "test3")
    var bool = false
    for p in make_uniform(points) {
      all.update(n: p)
      if bool {
        evens.update(n: p)
        bool = false
      } else {
        odds.update(n: p)
        bool = true
      }
    }
    evens.merge(odds)
    XCTAssert(evens.total == all.total)
    XCTAssert(about(evens.variance!, all.variance!, 1e-4)) //seems low
    XCTAssert(evens._min == all._min)
    XCTAssert(about(evens.mean!, all.mean!, 1e-7))
    XCTAssert(about(evens.median!, all.median!, 1e-2)) //seems low
  }
  
  // BEING PERFORMANCE MEASUREMENTS
  
  func testLoadQuickly() {
    measure {
      _ = StreamHist(maxbins: 32, weighted: true, locationId: "test")
    }
  }
  
  func testAddQuickly() {
    let points = make_uniform(10000)
    measure {
      let h = StreamHist(maxbins: 32, weighted: true, locationId: "test")
      for p in points {
        h.update(n: p)
      }
    }
  }
  
}
