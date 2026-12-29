# tars

A Swift library that learns the places a person goes from their phone's location points. We wrote it at Set in 2016 and 2017. It is archived and not maintained.

## What it does

- **Finds places.** Each new point pulls the nearest place toward it, then starts a place of its own. At the limit, the two closest places merge first. The limit starts at five and goes up when those two both have enough weight behind them. It saves the places, not a history of points.
- **Learns when you're there.** Each place keeps a small histogram of the hours of the week you spend in it.
- **Labels home and work.** It scores each place on those hours and tags the likely ones.
- **Guesses where you'll be.** `segments` returns the most likely places over the next hour, day or week, each with a score. It skips times when no place is likely enough.

All of it runs on the phone, and the places are saved in a Realm database there.

## Example

```swift
import tars
import RealmSwift

let tars = Tars(realm: try! Realm())

// motionType: 0 is still, 1 is walking. Other values are ignored.
_ = tars.update(x: longitude, y: latitude, datetime: Date(), motionType: 0)

// The likely places for the next day, checked every five minutes and joined into segments
let day = tars.segments(duration: "day")
```

## Building it

The code is Swift 3 for iOS 10, with RealmSwift from CocoaPods. We haven't built it with a current Xcode. We removed real location data from every commit, so tests in older versions may fail.

## Credits

The clustering is adapted from Carson Farmer's [AddC](https://github.com/carsonfarmer/addc), and early versions used his [FastPair](https://github.com/carsonfarmer/fastpair). The histogram is ported from his Python [streamhist](https://github.com/carsonfarmer/streamhist), which builds on [gohistogram](https://github.com/VividCortex/gohistogram) and [BigML's histogram](https://github.com/bigmlcom/histogram). Andrew Hill, Sander Pick and Aaron Sutula wrote this version.

MIT license.
