//
//  StreamHist.swift
//  tars
//
//  Created by Andrew Hill on 12/15/16.
//  Copyright © 2016 Andrew Hill. All rights reserved.
//

import Foundation
import RealmSwift

/*
 Original text from Python library 
 
 A streaming approximate histogram based on the algorithms found in Ben-Haim &
 Tom-Tov's Streaming Parallel Decision Tree Algorithm [1]_. Histogram bins do
 not have a preset size. As values stream into the histogram, bins are
 dynamically added && merged.
 
 The accurate method of calculating quantiles (like percentiles) requires data
 to be sorted. Streaming histograms make it possible to approximate quantiles
 without sorting (or even individually storing) values.
 
 A maximum bin size is passed as an argument to the init methods. A larger bin
 size yields more accurate approximations at the cost of increased memory
 utilization && performance. There is no "optimal" bin count, but somewhere
 between 20 && 80 bins should be sufficient.
 
 The historgram class implented here is based on VividCortex's "Streaming
 approximate histograms in Go" [2]_, which is released under the MIT Open
 Source license. Additional algorithmic adjustments && methods were adapted from
 BigLM's "Streaming Histograms for Clojure/Java" [3]_, which is released under
 the Apache License, Version 2.0.
 
 References
 ----------
 .. [1] http://jmlr.org/papers/volume11/ben-haim10a/ben-haim10a.pdf
 .. [2] https://github.com/VividCortex/gohistogram
 .. [3] https://github.com/bigmlcom/histogram
 .. [4] https://vividcortex.com/blog/2013/07/08/streaming-approximate-histograms/
 
 
 # Copyright © 2015 Carson Farmer <carsonfarmer@gmail.com>
 # Copyright © 2013 VividCortex
 # All rights reserved. MIT Licensed.
 # Copyright © 2013, 2014, 2015 BigML
 # Licensed under the Apache License, Version 2.0
 
 */

public class StreamHist: Object {
  /* A StreamHist implementation. */
  
  dynamic public var locationId: String = ""
  public var bins = List<Bin>()
  
  // Bandaid. Lets the StreamHist object queue Bins for deletion by realm
  public var deletes = List<Bin>()
  
  dynamic public var avgBinWidth: Int = 60*300 // every 60 minutes for a hist that spans entire day
  dynamic public var maxbins: Int = 48 // every 30 minutes for a hist that spans entire day
  dynamic public var freeze: Int = -1
  dynamic public var weighted: Bool = false
  dynamic public var _min: Double = DBL_MAX
  dynamic public var _max: Double = DBL_MIN
  dynamic public var total: Int = 0
  dynamic public var missing_count: Int = 0
  
  /*Exponentially weighted streaming histogram.
   WeightedHist implements bin values as exponentially-weighted moving
   averages. This allows the histogram to be used for long periods of time
   with many values without worrying too much about overflows. Moving
   averages also give more recent values more weight (via the alpha
   parameter), which in turn means we can approximate quantiles with recency
   factored in.
   */
  dynamic public var is_exponential: Bool = true
  dynamic public var alpha: Double = 2/31
  
  convenience public init (maxbins: Int, weighted: Bool, locationId: String) {
    /*Create a Histogram with a max of n bins. */
    self.init()
    self.maxbins = maxbins
    self.weighted = weighted
    self.locationId = locationId
  }
  
  public func scale_down(exclude: Int) {
    // used if is_exponential
    // Not a very optimal way to implement this...
    for (i, b) in self.bins.enumerated() {
      if i != exclude {
        b.count = ewma(old: b.count, new: 0, alpha: self.alpha)
      }
    }
  }
  
  public func update(_ mm: Array<Double>, count: Int = 1) {
    for m in mm {
      self.update(n: m, count: count)
    }
  }
  
  public func update(n: Double, count: Int = 1) {
    /*Add a point to the histogram.*/
    self.insert(n: n, count: count)
    self.trim()
  }
  
  public func insert(n: Double, count: Int = 1) {
    /*Inserts a point to the histogram.
     
     This method implements Steps 1-4 from Algorithm 1 (Update) in ref [1].
     
     Notes
     -----
     It is better to use `update` when inserting data into the histogram,
     as `insert` does not automatically update the total point count, or
     call `trim` after the insertion. For large batches of inserts, insert
     may be more efficient, but you are responsible for updating counts
     && trimming the bins 'manually'.
     
     Examples
     --------
     >>> # Using insert
     >>> h = StreamHist().insert(1).insert(2).insert(3)
     >>> h.update_total(3)
     >>> h.trim()
     
     >>> # Using update
     >>> h = StreamHist().update([1, 2, 3])
     */
    
    if self.is_exponential {
      self.update_total(count)
    } else {
      self.update_total()
    }
    
    if self._min == DBL_MAX || self._min > n {
      self._min = n
    }
    
    if self._max == DBL_MIN || self._max < n {
      self._max = n
    }
    
    if let idx = self.bins.index(where: {$0.value == n}) {
      self.bins[idx].count += count
    } else {
      let b = Bin(value: n, count: count, histId: self.locationId)
      if self.freeze > -1 && self.total >= self.freeze {
        let idx = self.bisect(value: n)
        var next_dist = DBL_MAX
        var prev_dist = DBL_MAX
        if idx > 0 {
          prev_dist = n - self.bins[idx-1].value
        }
        if idx > 0 && idx < self.bins.count {
          next_dist = self.bins[idx].value - n
        }
        if prev_dist < next_dist {
          self.bins[idx-1].count += count
        }else{
          self.bins[idx].count += count
        }
      }else{
        self.sortedInsert(b)
      }
    }
  }
  
  func cdf(_ x: Double) -> Double {
    /*Return the value of the cumulative distribution function at x.*/
    return self.sum(x) / Double(self.total)
  }
  
  func pdf(_ x: Double) -> Double {
    /*Return the value of the probability density function at x.*/
    return self.density(x) / Double(self.total)
  }
  
  func gpdf(g: Double, x: Double) -> Double {
    /*Return a global probability density function at at: with global g.*/
    return self.density(x) * Double(self.total) / g
  }
  
  func bounds() -> (Double?, Double?) {
    /*Return the upper (max( && lower (min) bounds of the distribution.*/
    if self.count > 0 {
      return (self._min, self._max)
    }
    return (nil, nil)
  }
  
  public var count: Int {
    /*Return the number of bins in this histogram.*/
    return self.total
  }
  public var median: Double? {
    /*Return a median for the points inserted into the histogram.
     
     This will be the true median whenever the histogram has less than
     the maximum number of bins, otherwise it will be an approximation.
     */
    if self.total == 0 {
      return nil
    }
    if self.bins.count >= self.maxbins {
      // Return the approximate median
      return self.quantiles(0.5)
    } else{
      // Return the 'exact' median when possible
      let mid = (self.total)/2
      if self.total % 2 == 0 {
        return (self.bins[mid-1] + self.bins[mid]).value
      }
      return self.bins[mid].value
    }
  }
  
  public var mean: Double? {
    /*Return the sample mean of the distribution.*/
    if self.total == 0{
      return nil
    }
    var s = 0.0  // Sum
    for b in self.bins {
      s += b.value * Double(b.count)
    }
    return s / Double(self.total)
  }
  
  public var variance: Double? {
    /* Return the variance of the distribution. */
    if self.total < 2 {
      return nil
    }
    var s = 0.0
    for b in self.bins {
      s += Double(b.count) * pow((b.value - self.mean!), 2.0 )
    }
    return s / Double(self.total)
  }
  
  func trim(){
    /*Merge adjacent bins to decrease bin count to the maximum value.
     
     This method implements Steps 5-6 from Algorithm 1 (Update) in ref [1].
     */
    while self.bins.count > self.maxbins {
      let diffs = bin_diff(weighted: self.weighted)
      let min_d = diffs.min()
      let idx = diffs.index(where: {$0 == min_d})
      let value = self.bins[idx!].value
      let count = self.bins[idx!].count
      self.deletes.append(self.bins[idx!])
      self.bins.remove(at: idx!)
      self.bins[idx!].merge(value: value, count: count)
      self.resort(at: idx!)
      self.growMaxBins() // ensure we don't drop useful data
    }
  }
  
  public func growMaxBins() {
    /* 
     this funciton allows our # bins to grow as we receive more data 
     so histograms remain informative even with relatively no data, e.g. init maxbins
     but as we get more data, the bin count goes up
   */
    let newBins = Int((self._max - self._min) / Double(self.avgBinWidth))
    if self.maxbins < newBins {
      self.maxbins = newBins
    }
  }

  public func update_total(_ size: Int = 1){
    /*Update the internally-stored total number of points.*/
    self.total += size
  }
  
  public func update_total() {
    // Not a very optimal way to implement this...
    var total = 0
    for b in self.bins {
      total += b.count
    }
    self.total = total
  }
  
  func sum(_ x: Double) -> Double {
    /* Return the estimated number of points in the interval [−∞, b].*/
    var ss = 0.0
    if x >= self._max {
      ss = Double(self.total)
    } else if x == self.bins.last?.value {
      // Shortcut for when i == max bin (see Steps 3-6)
      let last = self.bins.last
      ss = Double(self.total) - (Double((last?.count)!) / 2.0)
      
    } else if x >= self._min {
      
      var bin_iC = 0
      var bin_iV = self._min
      if let bin_i = self.floor(x) {
        bin_iC = bin_i.count
        bin_iV = bin_i.value
      }
      
      var bin_i1C = 0
      var bin_i1V = self._max
      if let bin_i1 = self.higher(x) {
        bin_i1C = bin_i1.count
        bin_i1V = bin_i1.value
      }
      
      var prev_sum = Double(self.bins[0].count) / 2.0
      if bin_iV != self._min {
        let temp = bin_sums(less: x)
        if temp.count > 0 {
          prev_sum = temp.reduce(0, +)
          
        }else{
          prev_sum = 0.0
        }
      }
//      ss = _compute_sum(x: x, bin_i: bin_i!, bin_i1: bin_i1!, prev_sum: prev_sum)
      ss = _compute_sum(x: x, bin_iC: bin_iC, bin_iV: bin_iV, bin_i1C: bin_i1C, bin_i1V: bin_i1V, prev_sum: prev_sum)
    }
    return ss
  }
  
  func density(_ p: Double) -> Double {
    var dd = 0.0
    if p < self._min || p > self._max {
      dd = 0.0
    } else if p == self._min && p == self._max {
      dd = DBL_MAX
    } else if let _ = self.bins.index(where: {$0.value == p}) {
      let high = p.nextUp // next_after(p, DBL_MAX)
      let low = p.nextDown  //next_after(p, DBL_MIN)
      dd = (self.density(low) + self.density(high)) / 2.0
    } else {
      var bin_iC = 0
      var bin_iV = self._min
      if let bin_i = self.lower(p) {
        bin_iC = bin_i.count
        bin_iV = bin_i.value
      }
      var bin_i1C = 0
      var bin_i1V = self._max
      if let bin_i1 = self.higher(p) {
        bin_i1C = bin_i1.count
        bin_i1V = bin_i1.value
      }
      
      dd = _compute_density(p: p, bin_iC: bin_iC, bin_iV: bin_iV, bin_i1C: bin_i1C, bin_i1V: bin_i1V)
    }
    return dd
  }
  
  func quantiles(quants: Array<Double>) -> Array<Double> {
    var result: Array<Double> = []
    for x in quants {
        result.append(self.quantiles(x))
    }
    return result
  }
  
  func quantiles(_ q: Double) -> Double {
    // modified this to be the single quantile variant
    /*
     Return the estimated data value for the given quantile(s).
     
     The requested quantile(s) must be between 0 && 1. Note that even if a
     single quantile is input, a list is always returned.
     */
    let temp = bin_sums(less: nil)
//    var sums = list(accumulate(temp))
    var sum = 0.0
    let sums = temp.map { (sum += $0, sum).1 }
    
    let target_sum = q * Double(self.total)
    
    if q <= 0 {
      return self._min
    } else if q >= Double(self.total) {
      return self._max
    } else {
//      let idx = sums.bisect_left(target_sum)
      let idx = sums.index(where: {$0 >= target_sum})! 
      let bin_i = self.bins[idx]
      var idx2 = idx
      if idx < sums.count {
        idx2 += 1
      }
      let bin_i1 = self.bins[idx2]
      
      var prev_sum = 0.0
      if idx > 0 {
        prev_sum = sums[idx-1]
      }
      return _compute_quantile(x: target_sum, bin_iC: bin_i.count, bin_iV: bin_i.value, bin_i1C: bin_i1.count, bin_i1V: bin_i1.value, prev_sum: prev_sum+1)
    }
  }
  
  func floor(_ p: Double) -> Bin? {
    var idx = -1
    if let _ = self.bins.index(where: {$0.value == p}) {
      idx = self.bisect_left(value: p)
    } else {
      idx = self.bisect_left(value: p) - 1
    }
    
    if idx >= 0 {
      return self.bins[idx]
    }
    return nil
  }
  
  func ceiling(_ p: Double) -> Bin? {
    var idx = self.bisect_right(value: p)
    if let _ = self.bins.index(where: {$0.value == p}) {
      idx = idx - 1
    }
    if idx < self.bins.count {
      return self.bins[idx]
    }
    return nil
  }
  
  func lower(_ p: Double ) -> Bin? {
    let idx = self.bisect_left(value: p) - 1
    if idx >= 0 {
      return self.bins[idx]
    }
    return nil
  }
  func higher(_ p: Double ) -> Bin? {
    let idx = self.bisect_right(value: p)
    if idx < self.bins.count {
      return self.bins[idx]
    }
    return nil
  }
  
  func compute_breaks(n: Int = 50) -> Array<Double> {
    /*Return output like that of numpy.histogram.*/
    var last = 0.0
    var counts: Array<Double> = []
    let Lbounds = self.bounds()
    var bounds = linspace(start: Lbounds.0!, stop: Lbounds.1!, num: n)
    for e in bounds[1..<bounds.count] {
      let new = self.sum(e)
      counts.append(new-last)
      last = new
    }
    return counts
  }
  
  func merge(_ other: StreamHist, size: Int? = nil) {
    // Merge another StreamHist object into this one.
    // This method implements Algorithm 2 (Merge) in ref [1].
    
    if other.total == 0 {   // Probably using sum here...
      return
    }
    for b in other.bins {
      b.histId = self.locationId
      self.sortedInsert(b)
    }
    self.total += other.total
    
    if size != nil {
      self.maxbins = size!
    }
    
    if self._min == DBL_MAX && other._min != DBL_MAX {
      self._min = other._min
    } else if other._min != DBL_MAX {
      self._min = Double(min(self._min, other._min))
    }
    if self._max == DBL_MIN && other._max != DBL_MIN {
      self._max = other._max
    } else if other._max != DBL_MIN {
      self._max = Double(max(self._max, other._max))
    }
    self.trim()
  }
  
  
//  func _compute_density(p: Double, bin_i: Bin, bin_i1: Bin) -> Double {
  func _compute_density(p: Double, bin_iC: Int, bin_iV: Double, bin_i1C: Int, bin_i1V: Double) -> Double {
    /*Finding the density starting from the sum.
     
     s = p + (1/2 + r - r^2/2)*i + r^2/2*i1
     r = (x - m) / (m1 - m)
     s_dx = i - (i1 - i) * (x - m) / (m1 - m)
     */
    let b_diff = p - bin_iV
    let p_diff = bin_i1V - bin_iV
    //  if p_diff == 0 {
    //    return 0.0
    //  }
    let bp_ratio = b_diff / p_diff
    
    let inner = Double(bin_i1C - bin_iC) * bp_ratio
    return (Double(bin_iC) + inner) * (1.0 / p_diff)
  }
  
  //  func _compute_quantile(x: Double, bin_i: Bin, bin_i1: Bin, prev_sum: Double) -> Double {
  func _compute_quantile(x: Double, bin_iC: Int, bin_iV: Double, bin_i1C: Int, bin_i1V: Double, prev_sum: Double) -> Double {
    let d = x - prev_sum
    let a = bin_i1C - bin_iC
    var u = -1.0
    if a == 0 {
      let offset = d / (Double(bin_iC + bin_i1C) / 2.0)
      u = bin_iV + (offset * (bin_i1V - bin_iV))
    } else {
      let b = 2.0 * Double(bin_iC)
      let c = -2.0 * d
      let z = _find_z(a: Double(a), b: b, c: c)
      u = (bin_iV + (bin_i1V - bin_iV) * z!)
    }
    return u
  }
  
  //  func _compute_sum(x: Double, bin_i: Bin, bin_i1: Bin, prev_sum: Double) -> Double {
  func _compute_sum(x: Double, bin_iC: Int, bin_iV: Double, bin_i1C: Int, bin_i1V: Double, prev_sum: Double) -> Double {
    let b_diff = x - bin_iV
    let p_diff = bin_i1V - bin_iV
    let bp_ratio = b_diff / p_diff
    
    let i1Term = 0.5 * pow(bp_ratio, 2.0)
    let iTerm = bp_ratio - i1Term
    
    let first = prev_sum + Double(bin_iC) * iTerm
    let ss = first + Double(bin_i1C) * i1Term
    return ss
  }
  
  func bin_sums(less: Double?) -> Array<Double> {
    let max = self.bins.count
    var results: Array<Double> = []
    for i in 0..<max {
      let a = self.bins[i]
      if i + 1 < self.bins.count {
        let b = self.bins[i+1]
        if less == nil || b.value <= less! {
          results.append((Double(a.count) + Double(b.count))/2)
        }
      }
    }
    return results
  }
  
  func bin_diff(weighted: Bool = false) -> Array<Double> {
    let max = self.bins.count
    var results: Array<Double> = []
    for i in 0..<max {
      let a = self.bins[i]
      if i + 1 < self.bins.count {
        let b = self.bins[i+1]
        results.append(diff(a: a, b: b, weighted: weighted))
      }
    }
    return results
  }
  
  
  func diff(a: Bin, b: Bin, weighted: Bool) -> Double {
    let _E = 2.718281828459045 // should replace with swift builtin
    var diff = b.value - a.value
    if weighted {
      diff *= log(_E + min(Double(a.count), Double(b.count)))
    }
    return diff
  }
  
  
  public func bisect (value: Double) -> Int {
    if let result = self.bins.index(where: {$0.value >= value}) {
      return result
    } else {
      return self.bins.count
    }
  }
  
  public func bisect_left(value: Double) -> Int {
    if let result = self.bins.index(where: {$0.value >= value}) {
      return result
    }
    return self.bins.count
  }
  
  public func bisect_right(value: Double) -> Int {
    if let result = self.bins.index(where: {$0.value > value}) {
      return result
    }
    return self.bins.count
  }
  
  public func sortedInsert (_ new: Bin){
    if self.bins.count < 1 {
      self.bins.append(new)
    } else {
      var y = 0
      while y < self.bins.count && self.bins[y].value < new.value {
        y += 1
      }
      self.bins.insert(new, at: y)
    }
  }
  
  public func resort (at: Int){
    guard self.bins.count > 1 else { return } // nothing to sort
    guard at < self.bins.count - 1 else { return } // it's already max
    var y = at + 1
    var update = false
    while y < self.bins.count && self.bins[y].value < self.bins[at].value {
      y += 1
      update = true
    }
    if update {
      // the old binswitcheroo
      let element = self.bins.remove(at: at)
      self.bins.insert(element, at: y - 1)
    }
  }
  
  func report() -> String{
    /*Return a string reprentation of the histogram.*/
    let fingerprint = "\(self.bins.count)-\(self.missing_count)-\(self.total)-\(self.mean)-\(self.density)"
    if self.bins.count > 0 {
      print("Mean\tCount\n----\t-----\n")
      for b in self.bins{
        print("bin: ", b.value, b.count)
      }
      print("Missing values:",  self.missing_count)
      print("Total count:", self.total)
    }
    print( "Empty histogram")
    return fingerprint
  }
}


