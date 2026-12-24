import Foundation
import Testing

@testable import PulseAnalysis

@Suite("DurationSummary")
struct DurationSummaryTests {
    @Test("vacío devuelve nil")
    func empty() {
        #expect(summarize([]) == nil)
    }

    @Test("un solo valor")
    func single() {
        #expect(
            summarize([5])
                == DurationSummary(count: 1, total: 5, median: 5, p90: 5, longest: 5))
    }

    @Test("cantidad par: la mediana es la media de los dos centrales")
    func even() {
        #expect(
            summarize([3, 1, 2, 4])
                == DurationSummary(count: 4, total: 10, median: 2.5, p90: 4, longest: 4))
    }

    @Test("1...10 desordenado")
    func oneToTen() {
        let input: [TimeInterval] = [7, 2, 10, 1, 5, 9, 3, 8, 6, 4]
        #expect(
            summarize(input)
                == DurationSummary(count: 10, total: 55, median: 5.5, p90: 9, longest: 10))
    }

    @Test("cantidad impar: la mediana es el elemento central del array ordenado")
    func odd() {
        #expect(summarize([9, 1, 5])?.median == 5)
    }
}
