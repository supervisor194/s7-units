import Testing
@testable import S7Units


@Suite("String Resolution and Parsing Tests", .serialized)
struct UnitParsingTests {
    
    init() {
        ExpressionUnit.deleteUserUnits()
    }
    
    @Test("Fast Path: Direct alias matches work instantly")
    func testDirectMatches() {
        #expect(ExpressionUnit.resolve("N") == StandardUnits.newtons)
        #expect(ExpressionUnit.resolve("kg") == StandardUnits.kilograms)
        #expect(ExpressionUnit.resolve("mg") == StandardUnits.milligrams)
        #expect(ExpressionUnit.resolve("ms") == StandardUnits.milliseconds)
        #expect(ExpressionUnit.resolve("g-force") == StandardUnits.standardGravity2)
        #expect(ExpressionUnit.resolve("m/s²") == StandardUnits.metersPerSecondSquared)
        #expect(ExpressionUnit.resolve("m/sec^2") == StandardUnits.metersPerSecondSquared) // Works due to normalization
    }
    
    @Test("Milligrams and milliseconds resolve and convert accurately")
    func testMilligramsAndMillisecondsConversions() throws {
        let mg = ExpressionUnit.resolve("mg")
        #expect(mg == StandardUnits.milligrams)
        #expect(mg.category == .mass)
        let grams = try #require(ConversionEngine.convert(value: 1000.0, from: mg, to: StandardUnits.grams))
        #expect(abs(grams - 1.0) < 1e-9)
        
        let ms = ExpressionUnit.resolve("ms")
        #expect(ms == StandardUnits.milliseconds)
        #expect(ms.category == .time)
        let seconds = try #require(ConversionEngine.convert(value: 2500.0, from: ms, to: StandardUnits.seconds))
        #expect(abs(seconds - 2.5) < 1e-9)
    }
    
    @Test("Algebraic Path: Expressions parse and compute correctly")
    func testAlgebraicParsing() {
        // Parse a standard speed
        let speed = ExpressionUnit.resolve("m / sec")
        #expect(speed.category == .speed)
        
        // Parse volume (length * length * length)
        let volume = ExpressionUnit.resolve("m * m * m")
        #expect(volume.category == .volume)
        #expect(volume.symbol == "m³") // Because of algebraic canonical formatting!
    }
    
    @Test("Alias Resolution: Messy algebraic strings snap to clean canonical units")
    func testStringAliasResolution() {
        // 1. Force entered manually -> should snap to Newtons
        let stringForce1 = ExpressionUnit.resolve("kg·m/sec²")
        #expect(stringForce1 == StandardUnits.newtons)
        #expect(stringForce1.symbol == "N") // It returns the exact alias instance!
        
        // 2. Alternative syntax -> should also snap to Newtons
        let stringForce2 = ExpressionUnit.resolve("kg * m / sec^2")
        #expect(stringForce2 == StandardUnits.newtons)
        #expect(stringForce2.symbol == "N")
        
        // 3. Bizarre ordering -> should STILL snap to Newtons
        // "m / sec^2 * kg" algebraically equates to Newtons!
        let messyForce = ExpressionUnit.resolve("m / sec^2 * kg", keep: false)
        #expect(messyForce == StandardUnits.newtons)
        #expect(messyForce.symbol == "N")
    }
    
    @Test("Malformed Parentheses: Unbalanced or stray parentheses terminate cleanly and return none")
    func testUnbalancedParenthesesDoNotLoop() {
        let malformedExpressions = [
            "mL/kg * min)",
            ")",
            "((m/s)))",
            "mL / (kg * min",
            "(",
            ")(",
            "m / (s * kg))",
            "(m / s"
        ]
        
        for expression in malformedExpressions {
            #expect(!ExpressionUnit.hasBalancedParentheses(expression))
            let resolved = ExpressionUnit.resolve(expression, keep: true)
            #expect(resolved == StandardUnits.none, "Expected none for malformed expression '\(expression)'")
        }
        
        #expect(ExpressionUnit.hasBalancedParentheses("mL / (kg * min)"))
        #expect(ExpressionUnit.hasBalancedParentheses("()"))
        #expect(ExpressionUnit.resolve("()", keep: true) == StandardUnits.none)
        #expect(ExpressionUnit.userUnits.isEmpty)
    }
    
    @Test("Pathological Exponents: Oversized exponents terminate cleanly and return none")
    func testOversizedExponentsDoNotStall() {
        #expect(ExpressionUnit.resolve("m^999999999") == StandardUnits.none)
        #expect(ExpressionUnit.resolve("(m/s)^999999999") == StandardUnits.none)
    }
    
    @Test("Dimensionless conversion ratios resolve with terms and cancel in expressions")
    func testDimensionlessConversionRatioResolution() {
        let kgPerLb = ExpressionUnit.resolve("kg / lbs")
        #expect(!kgPerLb.isUnitless)
        #expect(kgPerLb.symbol == "kg/lbs")
        #expect(kgPerLb.terms == ["kg": 1, "lbs": -1])
        
        let resolvedKg = ExpressionUnit.resolve("lbs * (kg / lbs)")
        #expect(resolvedKg == StandardUnits.kilograms)
        #expect(resolvedKg.symbol == "kg")
        
        let vo2 = ExpressionUnit.resolve("ml/(kg*min)")
        #expect(vo2.symbol == "ml/(kg·min)")
        
        let ccf = ExpressionUnit.resolve("ml / kcal")
        #expect(ccf.symbol == "ml/kcal")
        
        let flow = StandardUnits.pounds * kgPerLb * vo2
        #expect(flow.symbol == "ml/min")
        
        let power = flow / ccf
        #expect(power.symbol == "kcal/min")
    }

    @Test("Vitals units (mmHg, %, mg/dL, dL) resolve directly and in compound expressions")
    func testVitalsUnitsResolution() {
        #expect(ExpressionUnit.resolve("mmHg", keep: true) == StandardUnits.millimetersOfMercury)
        #expect(ExpressionUnit.resolve("%", keep: true) == StandardUnits.percent)
        #expect(ExpressionUnit.resolve("mg/dL", keep: true) == StandardUnits.milligramsPerDeciliter)
        #expect(ExpressionUnit.resolve("dL", keep: true) == StandardUnits.deciliters)
        #expect(ExpressionUnit.userUnits.isEmpty)

        // Spaced algebraic forms snap to canonical core units
        #expect(ExpressionUnit.resolve("mg / dL") == StandardUnits.milligramsPerDeciliter)
        #expect(ExpressionUnit.resolve("(mg/dL) * dL") == StandardUnits.milligrams)

        // Compound expressions using new units
        let spo2Rate = ExpressionUnit.resolve("% / min")
        #expect(spo2Rate.symbol == "%/min")
        #expect(spo2Rate.category == .rate)

        let bpRate = ExpressionUnit.resolve("mmHg / min")
        #expect(bpRate.symbol == "mmHg/min")

        // Regression: percent (scaleToSI = 0.01) must NOT hijack unitless cancellation or other ratios
        #expect(ExpressionUnit.resolve("m / m") == StandardUnits.none)
        let kgPerLb = ExpressionUnit.resolve("kg / lbs")
        #expect(kgPerLb.symbol == "kg/lbs")
        #expect(kgPerLb.category == .ratio)
    }

    @Test("Cached all/userUnits/resolve stay consistent across registerUserUnit and deleteUserUnits")
    func testCachedUnitRegistryConsistency() {
        ExpressionUnit.deleteUserUnits()
        defer { ExpressionUnit.deleteUserUnits() }

        #expect(ExpressionUnit.userUnits.isEmpty)
        #expect(ExpressionUnit.all.count == StandardUnits.core.count)

        let custom = ExpressionUnit.resolve("g/hr", keep: true)
        #expect(ExpressionUnit.userUnits.contains(custom))
        #expect(ExpressionUnit.all.contains(custom))
        #expect(ExpressionUnit.fetch(key: custom.persistentKey) == custom)
        #expect(ExpressionUnit.resolve("g/hr") == custom)

        ExpressionUnit.deleteUserUnits()
        #expect(ExpressionUnit.userUnits.isEmpty)
        #expect(ExpressionUnit.all.count == StandardUnits.core.count)
    }
    
}
