//
//  StreamHistTests.swift
//  tars
//
//  Created by Andrew Hill on 12/15/16.
//  Copyright © 2016 Andrew Hill. All rights reserved.
//

import XCTest
import GameplayKit

@testable import tars




func randNormal() -> Double{
  let random = GKRandomSource()
  let linrand = GKLinearCongruentialRandomSource()
//  let roll = GKGaussianDistribution(lowestValue: -10, highestValue: 10)
  let roll = GKGaussianDistribution(randomSource: linrand, mean: 0.0, deviation: 1000.0)
  let result = roll.nextUniform() / 1000.0
  return Double(result)
//  print(result)
//  return Double(random.nextUniform())
}

func make_normal(_ size: Int) -> Array<Double> {
  return Array(0..<size).map{ t in randNormal() }
}

func make_uniform(_ size: Int) -> Array<Double> {
  return Array(0..<size).map{ t in Double(Float(arc4random()) / Float(UINT32_MAX)) }
}

func about(_ v1: Double, _ v2: Double, _ epsilon: Double) -> Bool{
  return abs(v1 - v2) <= epsilon
}

class StreamHistTests: XCTestCase {
  
  override func setUp() {
    super.setUp()
  }
  
  func testInit() {
    let sh = StreamHist()
    XCTAssert(sh.bins.count == 0)
  }
  
  func testBinArray() {
    var bins: Array<Bin> = []
    for _ in 0...5 {
      let bin = Bin(value: drand48())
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
    let h1 = StreamHist(maxbins: 10 )
    XCTAssert(h1.bins.count == 0)
    let points = 10000
    let data = make_normal(points)
    h1.update(data) 
    XCTAssert(h1.bins.count == 10)
  }
  
  
  func testUpdateVsInsert() {
    let points = 10000
    let data = make_normal(points)
    print(data)
    let h1 = StreamHist(maxbins:50)
    h1.update(data)
    let h2 = StreamHist(maxbins:50)
    for (_, p) in data.enumerated() {
      h2.insert(n: p, count: 1)
      h2.trim()
    }
    h2.trim()
    XCTAssert( h1.report() == h2.report() )
  }
  
  func test_cdf_pdf() {
    let points = 10000
    let h = StreamHist()
    let data = make_normal(points)
    h.update(data)
    print(h.sum(0), Double(points)/2.0, Double(points)/50.0)
    XCTAssert(about(h.sum(0), Double(points)/2.0, Double(points)/50.0))
  }
  
  
  //  func testUpdateVsInsert() {
  //    let points = 10000
  //    let data = make_normal(points)
  //    let h1 = StreamHist(maxbins:50)
  //    h1.update(data)
  //  }
//  
  func test_bounds() {
    let points = (0...14).map { Double($0) }
    var h = StreamHist(maxbins:8)
    h.update(points)
    var bounds = h.bounds()
    XCTAssert(bounds.0 == 0)
    XCTAssert(bounds.1 == 14)
    h = StreamHist()
    bounds = h.bounds()
    XCTAssert(bounds.0 == nil)
    XCTAssert(bounds.1 == nil)
  }

  func test_Sometest() {
    
    var sum = 0.0
    var temp = [1.0,2.0,3.0,4.0,5.0]
    let sums = temp.map { (sum += $0, sum).1 }
    print(sums)
    var target_sum = 10.0
    print(sums.index(where: {$0 > target_sum})!) //right
    print(sums.index(where: {$0 >= target_sum})!) //left
    target_sum = 9
    print(sums.index(where: {$0 > target_sum})!) //right
    print(sums.index(where: {$0 >= target_sum})!) //left
    XCTAssert(true )
    
  }
  
  func test_median_mean() {
    let points = 10000
    var h = StreamHist()
    for p in make_uniform(points) {
      h.update(n: p)
    }
    print(h.median)
    print(h.mean)
    XCTAssert(about(h.median!, 0, 0.05))
    XCTAssert(about(h.mean!, 0, 0.05))
  }
//
//  func test_exact_median() {
//    points = range(15)  # Odd number of points
//    h = StreamHist(maxbins=17)
//    h.update(points)
//    XCTAssert h.median() == 7
//    points = range(16)  # Even number of points
//    h = StreamHist(maxbins=17)
//    h.update(points)
//    XCTAssert h.median() == 7.5
//  }
//  
//  func test_mean() {
//    points = 1001
//    h = StreamHist()
//    for p in range(points) {
//      h.update(p)
//    }
//    XCTAssert h.mean() == (points-1)/2.0
//  }
//  
//  func test_var() {
//    XCTAssert StreamHist().update(1).var() is None
//    h = StreamHist()
//    for p in [1, 1, 2, 3, 4, 5, 6, 6] {
//      h.update(p)
//    }
//    XCTAssert h.var() == 3.75
//    h = StreamHist()
//    for p in make_normal(10000) {
//      h.update(p)
//    }
//    XCTAssert about(h.var(), 1, 0.05)
//  }
//  
//  func test_min_max() {
//    h = StreamHist()
//    XCTAssert h.min() is None
//    XCTAssert h.max() is None
//    for _ in range(1000) {
//      h.update(rand_int(10))
//    }
//    XCTAssert h.min() == 0
//    XCTAssert h.max() == 10
//    h1 = StreamHist()
//    h2 = StreamHist()
//    for p in range(4) {
//      h1.update(p)
//      h2.update(p+2)
//    }
//    merged = h1.merge(h2)
//    XCTAssert merged.min() == 0
//    XCTAssert merged.max() == 5
//  }
//  
//  func test_trim() {
//    points = 1000
//    h = StreamHist(maxbins=10)
//    for _ in range(points) {
//      h.update(rand_int(10))
//    }
//    XCTAssert len(h.bins) == 10 and h.total == points
//    h = StreamHist(maxbins=10)
//    for _ in range(points) {
//      h.insert(rand_int(10), 1)
//      h.trim()
//    }
//    XCTAssert len(h.bins) == 10 and h.total == points
//  }
//  
//  func test_string() {
//    h = StreamHist(maxbins=5)
//    XCTAssert str(h) == "Empty histogram"
//    h.update(range(5))
//    string = "Mean\tCount\n----\t-----\n"
//    string += "0\t1\n1\t1\n2\t1\n3\t1\n4\t1"
//    string += "\n----\t-----\nMissing values: 0\nTotal count: 5"
//    XCTAssert str(h) == string
//  }
//  
//  func test_round_trip() {
//    // Tests to_dict and from_dict
//    h = StreamHist().update([1, 1, 4])
//    XCTAssert h.to_dict() == h.from_dict(h.to_dict()).to_dict()
//  }
//  
//  func test_len() {
//    h = StreamHist(maxbins=5)
//    XCTAssert len(h) == 0
//    h.update(range(5))
//    XCTAssert len(h) == len(h.bins) == 5
//    h.update(range(5))
//    XCTAssert len(h) == len(h.bins) == 5
//  }
//  
//  func test_update_total() {
//    h = StreamHist(maxbins=5)
//    h.update(range(5))
//    XCTAssert h.total == h.count() == 5
//    h.update(range(5))
//    XCTAssert h.total == h.count() == 10
//  }
//  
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
//  
//  func test_copy() {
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
//  
//  func test_describe() {
//    points = 10000
//    data = make_uniform(points)
//    h = StreamHist().update(data)
//    d = h.describe(quantiles=[0.5])
//    print(d)
//    XCTAssert about(d["50%"], 0.5, 0.05)
//    XCTAssert about(d["min"], 0.0, 0.05)
//    XCTAssert about(d["max"], 1.0, 0.05)
//    XCTAssert about(d["mean"], 0.5, 0.05)
//    XCTAssert about(d["var"], 0.08, 0.05)
//    XCTAssert d["count"] == points
//  }
//  
//  func test_compute_breaks() {
//    points = 10000
//    bins = 25
//    from numpy import histogram, allclose
//    data = make_normal(points)
//    h1 = StreamHist().update(data)
//    h2, es2 = histogram(data, bins=bins)
//    h3, es3 = h1.compute_breaks(bins)
//    XCTAssert allclose(es2, es3)
//    XCTAssert allclose(h2, h3, rtol=1, atol=points/(bins**2))
//  }
//  
//  func test_sum() {
//    points = 10000
//    h = StreamHist()
//    data = make_normal(points)
//    h.update(data)
//    XCTAssert about(h.sum(0), points/2.0, points/50.0)
//  }
//  
//  func test_quantiles() {
//    points = 10000
//    h = StreamHist()
//    for p in make_uniform(points) {
//      h.update(p)
//    }
//    XCTAssert about(h.quantiles(0.5)[0], 0.5, 0.05)
//    h = StreamHist()
//    for p in make_normal(points) {
//      h.update(p)
//    }
//    a, b, c = h.quantiles(0.25, 0.5, 0.75)
//    XCTAssert about(a, -0.66, 0.05)
//    XCTAssert about(b, 0.00, 0.05)
//    XCTAssert about(c, 0.66, 0.05)
//  }
//  
//  func test_density() {
//    h = StreamHist()
//    for p in [1., 2., 2., 3.] {
//      h.update(p)
//    }
//    XCTAssert about(0.0, h.density(0.0), 1e-10)
//    XCTAssert about(0.0, h.density(0.5), 1e-10)
//    XCTAssert about(0.5, h.density(1.0), 1e-10)
//    XCTAssert about(1.5, h.density(1.5), 1e-10)
//    XCTAssert about(2.0, h.density(2.0), 1e-10)
//    XCTAssert about(1.5, h.density(2.5), 1e-10)
//    XCTAssert about(0.5, h.density(3.0), 1e-10)
//    XCTAssert about(0.0, h.density(3.5), 1e-10)
//    XCTAssert about(0.0, h.density(4.0), 1e-10)
//  }
//  
//  func test_weighted_gap() {
//    *
//    Histograms using weighted gaps are less eager to merge bins with large
//    counts. This test builds weighted and non-weighted histograms using samples
//    from a normal distribution. The non-weighted histogram should spend more of
//    its bins capturing the tails of the distribution. With that in mind this
//    test makes sure the bins bracketing the weighted histogram have larger
//    counts than the bins bracketing the non-weighted histogram.
//    */
//    points = 10000
//    h1 = StreamHist(maxbins=32, weighted=True)
//    h2 = StreamHist(maxbins=32, weighted=False)
//    for p in make_normal(points) {
//      h1.update(p)
//      h2.update(p)
//    }
//    wt = h1.bins
//    nm = h2.bins
//    XCTAssert wt[0].count + wt[-1].count > nm[0].count + nm[-1].count
//  }
//  
//  func test_hist() {
//    XCTAssert StreamHist() is not None
//  }
//  
//  func test_negative_densities() {
//    points = 10000
//    h = StreamHist()
//    data = make_normal(points)
//    h.update(data)
//    from numpy import linspace
//    x = linspace(h.min(), h.max(), 100)
//    XCTAssert all([h.pdf(t) >= 0. for t in x])
//  }
//  
//  func test_weighted() {
//    data = [1, 2, 2, 3, 4]
//    h = StreamHist(maxbins=3, weighted=True)
//    for p in data{
//      h.update(p)
//    }
//    XCTAssert h.total == len(data)
//  }
//  
//  func test_missing() {
//    data = [1, None, 1, 4, 6]
//    h = StreamHist(maxbins=2)
//    for p in data {
//      h.update(p)
//    }
//    XCTAssert h.missing_count == 1
//    XCTAssert len(h.bins) == 2
//    XCTAssert h.bins[0][0] == 1 and h.bins[1][0] == 5
//  }
//  
//  func test_missing_merge() {
//    h1 = StreamHist(maxbins=8).update(None)
//    h2 = StreamHist(maxbins=8)
//    XCTAssert h1.merge(h2) is not None
//    h1 = StreamHist().update(None)
//    h2 = StreamHist().update(None)
//    merged = StreamHist().merge(h1.merge(h2))
//    XCTAssert merged.missing_count == 2
//  }
//  
//  func test_negative_zero() {
//    XCTAssert len(StreamHist().update(0.0).update(-0.0).bins) == 1
//  }
//  
//  func test_freeze() {
//    points = 100000
//    h = StreamHist(freeze=500)
//    for p in make_normal(points) {
//      h.update(p)
//    }
//    XCTAssert about(h.sum(0), points/2.0, points/50.0)
//    XCTAssert about(h.median(), 0, 0.05)
//    XCTAssert about(h.mean(), 0, 0.05)
//    XCTAssert about(h.var(), 1, 0.05)
//  }
//  
//  func test_counts() {
//    data = [605, 760, 610, 615, 605, 780, 605, 905]
//    h = StreamHist(maxbins=4, weighted=False)
//    for p in data{
//      h.update(p)
//    }
//    counts = [b[1] for b in h.bins]
//    XCTAssert len(data) == reduce(operator.add, counts) == h.total
//  }
//  
//  func test_multi_merge() {
//    points = 100000
//    data = make_uniform(points)
//    samples = [data[x:x+100] for x in xrange(0, len(data), 100)]
//    hists = [StreamHist().update(s) for s in samples]
//    h1 = sum(hists)
//    h2 = StreamHist().update(data)
//    q1 = h1.quantiles(.1, .2, .3, .4, .5, .6, .7, .8, .9)
//    q2 = h2.quantiles(.1, .2, .3, .4, .5, .6, .7, .8, .9)
//    from numpy import allclose
//    XCTAssert allclose(q1, q2, rtol=1, atol=0.025)
//  }
//  
//  func test_exception() {
//    with pytest.raises(TypeError) {
//      StreamHist().sum(5)
//      StreamHist().update(4).sum(None)
//    }
//  }
//  
//  func test_point_density_at_zero() {
//    h = StreamHist().update(-1).update(0).update(1)
//    XCTAssert h.density(0) == 1
//    h = StreamHist().update(0)
//    XCTAssert h.density(0) == Double("inf")
//  }
//  
//  func test_sum_edges() {
//    h = StreamHist().update(0).update(10)
//    XCTAssert h.sum(5) == 1
//    XCTAssert h.sum(0) == 0.5
//    XCTAssert h.sum(10) == 2
//  }
//  
//  func test_iterable() {
//    h = StreamHist().update([p for p in range(4)])
//    XCTAssert h.total == 4
//    nested = [[1, 2, 3], 4, [5, 6], 7, 8, [9], [10, 11, 12], 13, 14, 15]
//    h = StreamHist().update(nested)
//    XCTAssert h.total == 15
//    XCTAssert h.mean() == 8
//  }
  
  
  
  
}
