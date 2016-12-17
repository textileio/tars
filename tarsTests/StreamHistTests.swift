//
//  StreamHistTests.swift
//  tars
//
//  Created by Andrew Hill on 12/15/16.
//  Copyright © 2016 Andrew Hill. All rights reserved.
//

import XCTest

@testable import tars




//func randNormal() -> Double{
//  let random = GKRandomSource()
//  let linrand = GKLinearCongruentialRandomSource()
////  let roll = GKGaussianDistribution(lowestValue: -10, highestValue: 10)
//  let roll = GKGaussianDistribution(randomSource: linrand, mean: 0.0, deviation: 100.0)
//  let result = roll.nextUniform() / 100.0
//  return Double(result)
////  print(result)
////  return Double(random.nextUniform())
//}

public class Uniform {
  // a and b are endpoints, that is
  // values will be distributed uniformly between points a and b
  var a: Double
  var b: Double

  public init(_ a: Double, _ b: Double) {
    self.a = a
    self.b = b
  }

  public func Quantile(_ p: Double) -> Double {
    if p>=0 && p<=1{
      return p*(b-a)+a
    }
    return Double.nan
  }
  
  // single continuous Random value
  public func Random() -> Double {
    return self.Quantile(Double(drand48()))
  }
  
  // array of discrete Random values
  public func Random(_ n: Int) -> [Double] {
    var results: [Double] = []
    for _ in 0..<n {
      results.append(self.Random())
    }
    return results
  }
}


public class Normal {
  // mean and variance
  var m: Double
  var v: Double
  let pi = M_PI

  public init(_ m: Double, _ v: Double) {
    self.m = m
    self.v = v
  }

  public func Quantile(_ p: Double) -> Double {
    return self.m + pow(self.v*2,0.5)*self.erfinv(2*p - 1)
  }
  // single continuous Random value
  public func Random() -> Double {
    return self.Quantile(Double(drand48()))
  }
  // array of discrete Random values
  public func Random(_ n: Int) -> [Double] {
    var results: [Double] = []
    for _ in 0..<n {
      results.append(self.Random())
    }
    return results
  }
  
  public func erfinv(_ y: Double) -> Double {
		let center = 0.7
		let a = [ 0.886226899, -1.645349621,  0.914624893, -0.140543331]
		let b = [-2.118377725,  1.442710462, -0.329097515,  0.012229801]
		let c = [-1.970840454, -1.624906493,  3.429567803,  1.641345311]
		let d = [ 3.543889200,  1.637067800]
		if abs(y) <= center {
      let z = pow(y,2)
      let num = (((a[3]*z + a[2])*z + a[1])*z) + a[0]
      let den = ((((b[3]*z + b[2])*z + b[1])*z + b[0])*z + 1.0)
      var x = y*num/den
      x = x - (erf(x) - y)/(2.0/sqrt(M_PI)*exp(-x*x))
      x = x - (erf(x) - y)/(2.0/sqrt(M_PI)*exp(-x*x))
      return x
		} else if abs(y) > center && abs(y) < 1.0 {
      let z = pow(-log((1.0-abs(y))/2),0.5)
      let num = ((c[3]*z + c[2])*z + c[1])*z + c[0]
      let den = (d[1]*z + d[0])*z + 1
      // should use the sign public static function instead of pow(pow(y,2),0.5)
      var x = y/pow(pow(y,2),0.5)*num/den
      x = x - (erf(x) - y)/(2.0/sqrt(M_PI)*exp(-x*x))
      x = x - (erf(x) - y)/(2.0/sqrt(M_PI)*exp(-x*x))
      return x
		} else if abs(y) == 1 {
      return y*Double(Int.max)
		} else {
      // this should throw an error instead
      return Double.nan
		}
  }
}


func make_normal(_ size: Int) -> Array<Double> {
  let n = Normal(0, 1.0)
  return Array(0..<size).map{ t in n.Random() }
}

func make_uniform(_ size: Int) -> Array<Double> {
  let u = Uniform(0.0, 1.0)
  return Array(0..<size).map{ t in u.Random() }
//  return Array(0..<size).map{ t in Double(Float(arc4random()) / Float(UINT32_MAX)) * 2 - 1 }
}

func about(_ v1: Int, _ v2: Int, _ epsilon: Double) -> Bool{
  return about(Double(v1), Double(v2), epsilon)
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
    XCTAssert(about(h.sum(0), Double(points)/2.0, Double(points)/50.0))
  }
  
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
  
  func testMedianMean() {
    let points = 10000
    let h = StreamHist()
    for p in make_uniform(points) {
      h.update(n: p)
    }
    XCTAssert(about(h.median!, 0.5 , 0.05))
    XCTAssert(about(h.mean!, 0.5, 0.05))
    
    let h2 = StreamHist()
    for p in make_normal(points) {
      h2.update(n: p)
    }
    XCTAssert(about(h2.median!, 0.0 , 0.05))
    XCTAssert(about(h2.mean!, 0.0, 0.05))
  }

  func testExactMedian() {
    let points = (0..<15).map { Double($0) }
    let h = StreamHist(maxbins: 17)
    h.update(points)
    XCTAssert(h.median == 7 )
    let points2 = (0..<16).map { Double($0) }
    let h2 = StreamHist(maxbins:17)
    h2.update(points2)
    XCTAssert(h2.median == 7.5)
  }
  
  func testMean() {
    let points = 1001
    let h = StreamHist()
    for p in (0..<points).map({ Double($0) }) {
      h.update(n: p)
    }
    XCTAssert(h.mean == (Double(points)-1)/2.0)
  }
  
  func testVariance() {
    let v = StreamHist()
    v.update(n: 1)
    XCTAssert(v.variance == nil)
    let h = StreamHist()
    for p in [1, 1, 2, 3, 4, 5, 6, 6] {
      h.update(n: Double(p))
    }
    XCTAssert(h.variance == 3.75)
    let h2 = StreamHist()
    for p in make_normal(10000) {
      h2.update(n: p)
    }
    XCTAssert(about(h2.variance!, 1, 0.05))
  }
  
  func test_min_max() {
    let h = StreamHist()
    XCTAssert(h._min == nil)
    XCTAssert(h._max == nil)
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
    let h = StreamHist(maxbins: 10)
    for _ in (0..<points).map({ Double($0) }) {
      h.update(n: Double(Int(arc4random_uniform(11)))
      )
    }
    XCTAssert(h.bins.count == 10 && h.total == points)
    let h2 = StreamHist(maxbins:10)
    for _ in (0..<points).map({ Double($0) }) {
      h2.insert(n: Double(Int(arc4random_uniform(11))), count: 1)
      h2.trim()
    }
    XCTAssert(h2.bins.count == 10 && h2.total == points)
  }
  
  func testLen() {
    let h = StreamHist(maxbins:5)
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
    let h = StreamHist(maxbins: 5)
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
    let h1 = StreamHist()
      h1.update(data)
    
    let h3 = h1.compute_breaks(n: bins)
    print(h3)
//    XCTAssert allclose(es2, es3)
//    XCTAssert allclose(h2, h3, rtol=1, atol=points/(bins**2))
  }
  
  func testSum() {
    let points = 10000
    let h = StreamHist()
    let data = make_normal(points)
    h.update(data)
    XCTAssert(about(h.sum(0), Double(points)/2.0, Double(points)/50.0))
  }
  
  func testQuantiles() {
    let points = 10000
    let h = StreamHist()
    for p in make_uniform(points) {
      h.update(n: p)
    }
    XCTAssert(about(h.quantiles(0.5), 0.5, 0.05))
    
    let h2 = StreamHist()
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
    let h = StreamHist()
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
    let h = StreamHist()
    h.update(n: 0.0)
    h.update(n: -0.0)
    XCTAssert(h.bins.count == 1)
  }
  
  func testFreeze() {
    let points = 100000
    let h = StreamHist()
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
    let h = StreamHist()
    h.update(n: -1)
    h.update(n: 0)
    h.update(n: 1)
    XCTAssert(h.density(0) == 1)
    let h2 = StreamHist()
    h2.update(n: 0)
    XCTAssert(h2.density(0) == DBL_MAX)
  }
  
  func testSumEdges() {
    let h = StreamHist()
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
