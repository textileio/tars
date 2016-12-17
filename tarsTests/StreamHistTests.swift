//
//  StreamHistTests.swift
//  tars
//
//  Created by Andrew Hill on 12/15/16.
//  Copyright © 2016 Andrew Hill. All rights reserved.
//

import XCTest

@testable import tars

class StreamHistTests: XCTestCase {
  
  override func setUp() {
    super.setUp()
  }
  
  func testInit() {
    let sh = StreamHist(maxbins: 64, weighted: false)
    XCTAssert(sh.bins.count == 0)
  }
  
  func testBinArray() {
    var bins: Array<Bin> = []
    for _ in 0...5 {
      let bin = Bin(value: drand48(), count: 1)
      bins.sortedInsert(bin)
    }
    XCTAssert(bins.count == 6)
    XCTAssert(bins[4].value > bins[3].value) // all in order
    bins[3].value = (bins[4].value + bins[5].value) / 2.0
    XCTAssert(bins[4].value < bins[3].value) // temporarily out of order
    bins.resort(at: 3)
    XCTAssert(bins[4].value > bins[3].value) // back in order
  }
  
  func testMaxBins() {
    let h1 = StreamHist(maxbins: 10, weighted: false)
    XCTAssert(h1.bins.count == 0)
    let points = 10000
    let data = make_normal(points)
    h1.update(data) 
    XCTAssert(h1.bins.count == 10)
  }
  
  
  func testUpdateVsInsert() {
    let points = 10000
    let data = make_normal(points)
    let h1 = StreamHist(maxbins: 50, weighted: false)
    h1.update(data)
    let h2 = StreamHist(maxbins: 50, weighted: false)
    for (_, p) in data.enumerated() {
      h2.insert(n: p, count: 1)
      h2.trim()
    }
    h2.trim()
    XCTAssert( h1.report() == h2.report() )
  }
  
  func test_cdf_pdf() {
    let points = 10000
    let h = StreamHist(maxbins: 64, weighted: false)
    let data = make_normal(points)
    h.update(data)
    XCTAssert(about(h.sum(0), Double(points)/2.0, Double(points)/50.0))
  }
  
  func test_bounds() {
    let points = (0...14).map { Double($0) }
    var h = StreamHist(maxbins: 8, weighted: false)
    h.update(points)
    var bounds = h.bounds()
    XCTAssert(bounds.0 == 0)
    XCTAssert(bounds.1 == 14)
    h = StreamHist(maxbins: 64, weighted: false)
    bounds = h.bounds()
    XCTAssert(bounds.0 == nil)
    XCTAssert(bounds.1 == nil)
  }
  
  func testMedianMean() {
    let points = 10000
    let h = StreamHist(maxbins: 64, weighted: false)
    for p in make_uniform(points) {
      h.update(n: p)
    }
    XCTAssert(about(h.median!, 0.5 , 0.05))
    XCTAssert(about(h.mean!, 0.5, 0.05))
    
    let h2 = StreamHist(maxbins: 64, weighted: false)
    for p in make_normal(points) {
      h2.update(n: p)
    }
    XCTAssert(about(h2.median!, 0.0 , 0.05))
    XCTAssert(about(h2.mean!, 0.0, 0.05))
  }

  func testExactMedian() {
    let points = (0..<15).map { Double($0) }
    let h = StreamHist(maxbins: 17, weighted: false)
    h.update(points)
    XCTAssert(h.median == 7 )
    let points2 = (0..<16).map { Double($0) }
    let h2 = StreamHist(maxbins: 17, weighted: false)
    h2.update(points2)
    XCTAssert(h2.median == 7.5)
  }
  
  func testMean() {
    let points = 1001
    let h = StreamHist(maxbins: 64, weighted: false)
    for p in (0..<points).map({ Double($0) }) {
      h.update(n: p)
    }
    XCTAssert(h.mean == (Double(points)-1)/2.0)
  }
  
  func testVariance() {
    let v = StreamHist(maxbins: 64, weighted: false)
    v.update(n: 1)
    XCTAssert(v.variance == nil)
    let h = StreamHist(maxbins: 64, weighted: false)
    for p in [1, 1, 2, 3, 4, 5, 6, 6] {
      h.update(n: Double(p))
    }
    XCTAssert(h.variance == 3.75)
    let h2 = StreamHist(maxbins: 64, weighted: false)
    for p in make_normal(10000) {
      h2.update(n: p)
    }
    XCTAssert(about(h2.variance!, 1, 0.05))
  }
  
  func test_min_max() {
    let h = StreamHist(maxbins: 64, weighted: false)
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
    let h = StreamHist(maxbins: 10, weighted: false)
    for _ in (0..<points).map({ Double($0) }) {
      h.update(n: Double(Int(arc4random_uniform(11)))
      )
    }
    XCTAssert(h.bins.count == 10 && h.total == points)
    let h2 = StreamHist(maxbins:10, weighted: false)
    for _ in (0..<points).map({ Double($0) }) {
      h2.insert(n: Double(Int(arc4random_uniform(11))), count: 1)
      h2.trim()
    }
    XCTAssert(h2.bins.count == 10 && h2.total == points)
  }
  
  func testLen() {
    let h = StreamHist(maxbins:5, weighted: false)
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
    let h = StreamHist(maxbins: 5, weighted: false)
    h.update((0..<5).map { Double($0) })
    XCTAssert(h.total == h.count)
    XCTAssert(h.count == 5)
    h.update((0..<5).map { Double($0) })
    XCTAssert(h.total == h.count)
    XCTAssert(h.count == 10)
  }
  
//  func test_merge() {
//    XCTAssert len(StreamHist().merge(StreamHist()).bins) == 0
//    XCTAssert len(StreamHist().merge(StreamHist().update(1)).bins) == 1
//    XCTAssert len(StreamHist().update(1).merge(StreamHist()).bins) == 1
//    points = 1000
//    count = 10
//    hists = []
//    for c in range(count) {
//      h = StreamHist()
//      for p in make_normal(points) {
//        h.update(p)
//      }
//      hists.append(h)
//    }
//    merged = reduce(lambda a, b: a.merge(b), hists)
//    XCTAssert about(merged.sum(0), (points*count)/2.0, (points*count)/50.0)
//    h1 = StreamHist().update(1).update(None)
//    h2 = StreamHist().update(2).update(None)
//    merged = h1.merge(h2)
//    XCTAssert merged.total == 2
//  }
  
//  func testCopy() {
//    h1 = StreamHist()
//    h2 = h1.copy()
//    XCTAssert h1.bins == h2.bins
//    h1.update(make_normal(1000))
//    XCTAssert h1.bins != h2.bins
//    h2 = h1.copy()
//    XCTAssert h1.bins == h2.bins
//    h1 = StreamHist().update([p for p in range(4)])
//    h2 = h1.copy()
//    XCTAssert h1.to_dict() == h2.to_dict()
//  }
  

  
  func test_compute_breaks() {
    // incomplete, not sure how to replicate numpy histograms function
    let points = 10000
    let bins = 25
    
    let data = make_normal(points)
    let h1 = StreamHist(maxbins: 64, weighted: false)
      h1.update(data)
    
    let h3 = h1.compute_breaks(n: bins)
    print(h3)
//    XCTAssert allclose(es2, es3)
//    XCTAssert allclose(h2, h3, rtol=1, atol=points/(bins**2))
  }
  
  func testSum() {
    let points = 10000
    let h = StreamHist(maxbins: 64, weighted: false)
    let data = make_normal(points)
    h.update(data)
    XCTAssert(about(h.sum(0), Double(points)/2.0, Double(points)/50.0))
  }
  
  func testQuantiles() {
    let points = 10000
    let h = StreamHist(maxbins: 64, weighted: false)
    for p in make_uniform(points) {
      h.update(n: p)
    }
    XCTAssert(about(h.quantiles(0.5), 0.5, 0.05))
    
    let h2 = StreamHist(maxbins: 64, weighted: false)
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
    let h = StreamHist(maxbins: 64, weighted: false)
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
    let h1 = StreamHist(maxbins: 32, weighted: true)
    let h2 = StreamHist(maxbins: 32, weighted: false)
    for p in make_normal(points) {
      h1.update(n: p)
      h2.update(n: p)
    }
    let wt = h1.bins
    let nm = h2.bins
    XCTAssert(wt[0].count + (wt.last?.count)! > nm[0].count + (nm.last?.count)!)
  }
  
  func testWeighted() {
    let data = [1, 2, 2, 3, 4]
    let h = StreamHist(maxbins: 3, weighted: true)
    for p in data {
      h.update(n: Double(p))
    }
    XCTAssert(h.total == data.count)
  }
  
  func testNegativeZero() {
    let h = StreamHist(maxbins: 64, weighted: false)
    h.update(n: 0.0)
    h.update(n: -0.0)
    XCTAssert(h.bins.count == 1)
  }
  
  func testFreeze() {
    let points = 100000
    let h = StreamHist(maxbins: 64, weighted: false)
    h.freeze = 500
    for p in make_normal(points) {
      h.update(n: p)
    }
    XCTAssert(about(h.sum(0), Double(points)/2.0, Double(points)/50.0))
    XCTAssert(about(h.median!, 0, 0.05))
    XCTAssert(about(h.mean!, 0, 0.05))
    XCTAssert(about(h.variance!, 1, 0.05))
  }
  
  func testCounts() {
    let data = [605, 760, 610, 615, 605, 780, 605, 905]
    let h = StreamHist(maxbins: 4, weighted: false)
    for p in data {
      h.update(n: Double(p))
    }
    // coming back
//    counts = [b[1] for b in h.bins]
//    XCTAssert len(data) == reduce(operator.add, counts) == h.total
  }
  

  func testPointDensityAtZero() {
    let h = StreamHist(maxbins: 64, weighted: false)
    h.update(n: -1)
    h.update(n: 0)
    h.update(n: 1)
    XCTAssert(h.density(0) == 1)
    let h2 = StreamHist(maxbins: 64, weighted: false)
    h2.update(n: 0)
    XCTAssert(h2.density(0) == DBL_MAX)
  }
  
  func testSumEdges() {
    let h = StreamHist(maxbins: 64, weighted: false)
    h.update(n: 0)
    h.update(n: 10)
    XCTAssert(h.sum(5) == 1)
    XCTAssert(h.sum(0) == 0.5)
    XCTAssert(h.sum(10) == 2)
  }
  
  func testMerge() {
    let points = 10000
    let all = StreamHist(maxbins: 32, weighted: true)
    let evens = StreamHist(maxbins: 32, weighted: false)
    let odds = StreamHist(maxbins: 32, weighted: false)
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
    evens.merge(other: odds)
    XCTAssert(evens.total == all.total)
    XCTAssert(about(evens.variance!, all.variance!, 1e-4)) //seems low
    XCTAssert(evens._min == all._min)
    XCTAssert(about(evens.mean!, all.mean!, 1e-7))
    XCTAssert(about(evens.median!, all.median!, 1e-2)) //seems low
  }
}
