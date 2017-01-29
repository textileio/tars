# Deprecated

Swift based implementation of

* [FastPair](https://github.com/carsonfarmer/fastpair/tree/master/fastpair)
* [AddC](https://github.com/carsonfarmer/addc/tree/master/addc)

### Creating clusters with AddC

Create a new AddC with kmax clusters
```swift
let kmax=14
let ac = AddC(kmax: kmax)
```

Create a new centroids from x, y
```swift
let c = Centroid(x: whatever_x, y: whatever_y)
```

Add each centroid to your AddC
```swift
// single
ac = ac + c
// or for Array<Centroid>
ac.batch(points: arr)
```

Grab the most supported cluster centroids
```swift
let clusters = ac.trim(p: 0.2)
```

If for some reason you need all cluster centroids (equal to kmax)
```swift
let allClusters = ac.centroids()
```
